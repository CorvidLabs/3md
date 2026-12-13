//! A faithful Rust implementation of the 3md format.
//!
//! 3md is Markdown extended along a single free Z axis: a document is a required
//! frontmatter block, an optional Markdown preamble, and zero or more planes
//! introduced by `@plane` directives. This crate mirrors the canonical Swift
//! implementation in `Sources/ThreeMD` and the TypeScript port in `js/src`,
//! including their error behavior. The cross-language conformance vectors in
//! `conformance/` pin that behavior down.
//!
//! # Example
//!
//! ```
//! let source = "---\n3md: 0.1\naxis: time\n---\n@plane z=0 label=\"Monday\"\n# Monday\n";
//! let document = threemd::parse(source).expect("valid document");
//! assert_eq!(document.version, "0.1");
//! assert_eq!(document.axis, "time");
//! assert_eq!(document.planes.len(), 1);
//! assert_eq!(document.planes[0].z, 0.0);
//! assert_eq!(document.planes[0].label.as_deref(), Some("Monday"));
//! ```

// Safety policy (Leif, 2026-12-13, typed at a gate in pi chat): the blanket forbid
// became a deny so the two scoped hot paths below may carry `#[allow(unsafe_code)]`
// functions with proven safety arguments — the AArch64 CRC32 instruction path in
// `checksum::update`'s AArch64 CRC32 instruction path. Any other `unsafe` in this crate
// remains a compile error.
#![deny(unsafe_code)]

use std::collections::{BTreeMap, HashSet};
use unicode_normalization::UnicodeNormalization;

/// The `&str` gateway for untrusted bytes, shared by the storage entry and the structured
/// reader (Leif's scoped unsafe lift, 2026-12-13 — see the crate policy note above).
///
/// `[u8]::is_ascii()` is a vectorized std scan; bytes in `0x00..=0x7F` are exactly one
/// UTF-8 scalar each with the same value, so the `from_utf8_unchecked` below is proven
/// by the scan that just ran. Anything non-ASCII falls through to std's validator, the
/// only sanctioned producer of `&str` for non-ASCII bytes under this crate's
/// `deny(unsafe_code)` discipline.
#[inline]
#[allow(unsafe_code)]
pub(crate) fn validated(bytes: &[u8]) -> Result<&str, ()> {
    if bytes.is_ascii() {
        // SAFETY: `is_ascii()` returned true, so every byte is 0x00..=0x7F; each is a
        // complete, valid one-byte UTF-8 scalar and the slice is contiguous and well-
        // formed. No lifetime aliasing: the input slice outlives the returned reference.
        return Ok(unsafe { std::str::from_utf8_unchecked(bytes) });
    }
    std::str::from_utf8(bytes).map_err(|_| ())
}


mod checksum;
pub mod composition;
pub mod diagnostics;
pub mod editing;
pub mod file_composition;
pub mod storage;
mod structured;

pub use composition::{
    DocumentComposition, DocumentCompositionError, DocumentCompositionLimits, DocumentEntry,
    DocumentReference,
};
pub use diagnostics::{
    DiagnosticCode, DiagnosticSeverity, DocumentDiagnostic, DocumentDiagnosticReport,
    DocumentEditError,
};
pub use editing::{
    CompositionEdit, CompositionPatch, DocumentCompositionSnapshot, DocumentEdit,
    DocumentEditLimits, DocumentHeader, DocumentPatch, DocumentRevision, DocumentSnapshot,
};
pub use file_composition::{
    DocumentFileCompositionError, DocumentFileCompositionResult, DocumentFileReference,
    DocumentFileSource,
};
pub use storage::{
    CancellationToken, DocumentCompression, DocumentContainerInfo, DocumentDecodeLimits,
    DocumentStorageError, DocumentStorageFormat, OperationOptions, PAYLOAD_KIND_CANONICAL_TEXT,
    PAYLOAD_KIND_STRUCTURED_DOCUMENT, SUPPORTED_PAYLOAD_KINDS,
};

// MARK: - Types

/// Normalizes a raw axis identifier the way the Swift `Axis` type does: leading
/// and trailing whitespace is trimmed and the value is lowercased.
///
/// The axis label is metadata only; any string is permitted. Common values are
/// `time`, `depth`, `layer`, `frame`, and `space`.
///
/// # Example
///
/// ```
/// assert_eq!(threemd::axis("  Frame  "), "frame");
/// ```
#[must_use]
pub fn axis(raw: &str) -> String {
    trim_whitespace(raw).to_lowercase()
}

/// A single slice of a 3md document positioned along the Z axis.
///
/// `z` is required and orders planes along the document's axis. `x` and `y` are
/// optional in-plane offsets for spatial viewers. Any directive attributes other
/// than `z`, `x`, `y`, and `label` are preserved in [`attributes`](Plane::attributes).
#[derive(Debug, Clone, PartialEq)]
pub struct Plane {
    /// Position along the document's Z axis.
    pub z: f64,
    /// Optional human-readable label, or `None` when absent.
    pub label: Option<String>,
    /// Optional horizontal offset within the plane, or `None` when absent.
    pub x: Option<f64>,
    /// Optional vertical offset within the plane, or `None` when absent.
    pub y: Option<f64>,
    /// Extra directive attributes that are not `z`, `x`, `y`, or `label`.
    pub attributes: BTreeMap<String, String>,
    /// The Markdown content of this plane, with surrounding blank lines trimmed.
    pub body: String,
}

/// A parsed 3md document: Markdown extended along one free Z axis.
///
/// A document begins with a required frontmatter block declaring the format
/// version and what the Z axis means, followed by an optional Markdown preamble
/// and zero or more planes. A plain Markdown file with a 3md frontmatter header
/// and no `@plane` directives parses as a single plane at `z = 0`.
#[derive(Debug, Clone, PartialEq)]
pub struct Document {
    /// The declared 3md format version, for example `"0.1"`.
    pub version: String,
    /// What the Z axis represents in this document (trimmed, lowercased).
    pub axis: String,
    /// Optional document title from the frontmatter, or `None`.
    pub title: Option<String>,
    /// Any frontmatter keys other than `3md`, `axis`, and `title`.
    pub metadata: BTreeMap<String, String>,
    /// Markdown content after the frontmatter but before the first plane, or `None`.
    pub preamble: Option<String>,
    /// The document's planes, in source order.
    pub planes: Vec<Plane>,
}

/// A reference from one plane's Markdown body to another plane by its `z`
/// position, written `[[z=N]]` or `[[z=N|text]]`.
///
/// Cross-plane links live verbatim inside plane bodies; [`links`] extracts them
/// in document order. This mirrors the cross-language contract pinned by the
/// `links-*.json` conformance vectors.
#[derive(Debug, Clone, PartialEq)]
pub struct CrossPlaneLink {
    /// The `z` position of the plane whose body contains this link.
    pub source_z: f64,
    /// The `z` position the link points at, parsed as a finite decimal.
    pub target_z: f64,
    /// The optional link text: `None` when absent, `Some("")` when present but empty.
    pub text: Option<String>,
    /// Whether a plane with `z == target_z` exists in the document.
    pub target_exists: bool,
}

// MARK: - Errors

/// An error returned while parsing a 3md document.
///
/// Each variant maps one to one onto the canonical Swift `ParseError` case.
/// Use [`ParseError::code`] to obtain the canonical lower camel case name used
/// by the shared conformance vectors.
#[derive(Debug, Clone, PartialEq)]
pub enum ParseError {
    /// The document has no `---` frontmatter block.
    MissingFrontmatter,
    /// The frontmatter block is malformed or never closed.
    InvalidFrontmatter(String),
    /// The frontmatter is missing the required `3md` version key.
    MissingVersion,
    /// A `@plane` directive has no `z` position.
    MissingPlanePosition {
        /// The 1-based line number of the offending directive.
        line: usize,
    },
    /// A `@plane` directive is malformed (bad number, missing `=`, empty key,
    /// or unterminated quote).
    InvalidPlaneDirective {
        /// The 1-based line number of the offending directive.
        line: usize,
        /// A human-readable detail string.
        detail: String,
    },
    /// Two planes share the same `z` position.
    DuplicatePlane {
        /// The shared `z` position.
        z: f64,
    },
}

impl ParseError {
    /// Returns the canonical lower camel case name for this error, matching the
    /// case names used by the Swift and TypeScript implementations and the
    /// shared conformance vectors.
    ///
    /// # Example
    ///
    /// ```
    /// assert_eq!(threemd::ParseError::MissingVersion.code(), "missingVersion");
    /// ```
    #[must_use]
    pub fn code(&self) -> &'static str {
        match self {
            ParseError::MissingFrontmatter => "missingFrontmatter",
            ParseError::InvalidFrontmatter(_) => "invalidFrontmatter",
            ParseError::MissingVersion => "missingVersion",
            ParseError::MissingPlanePosition { .. } => "missingPlanePosition",
            ParseError::InvalidPlaneDirective { .. } => "invalidPlaneDirective",
            ParseError::DuplicatePlane { .. } => "duplicatePlane",
        }
    }
}

impl std::fmt::Display for ParseError {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            ParseError::MissingFrontmatter => {
                write!(
                    formatter,
                    "3md documents must begin with a '---' frontmatter block."
                )
            }
            ParseError::InvalidFrontmatter(detail) => {
                write!(formatter, "Invalid frontmatter: {detail}")
            }
            ParseError::MissingVersion => {
                write!(
                    formatter,
                    "Frontmatter is missing the required '3md' version key."
                )
            }
            ParseError::MissingPlanePosition { line } => {
                write!(
                    formatter,
                    "The @plane directive on line {line} is missing a 'z' position."
                )
            }
            ParseError::InvalidPlaneDirective { line, detail } => {
                write!(
                    formatter,
                    "Invalid @plane directive on line {line}: {detail}"
                )
            }
            ParseError::DuplicatePlane { z } => {
                write!(formatter, "Two planes share the same z position: {z}")
            }
        }
    }
}

impl std::error::Error for ParseError {}

// MARK: - Lexing helpers

/// Foundation's horizontal whitespace set, including U+200B and excluding
/// newlines and U+FEFF. Rust's `char::is_whitespace` differs from this set.
fn is_foundation_whitespace(character: char) -> bool {
    matches!(
        character,
        '\t' | ' ' | '\u{00a0}' | '\u{1680}' | '\u{2000}'
            ..='\u{200b}' | '\u{202f}' | '\u{205f}' | '\u{3000}'
    )
}

/// Mirrors Swift `trimmingCharacters(in: .whitespaces)`.
fn trim_whitespace(value: &str) -> &str {
    // Fast path: `\t` and space are the only ASCII members of the foundation
    // whitespace set, so an ordinary-ASCII first and last byte mean there is
    // nothing to trim; the multi-byte members cannot hide behind an ASCII byte.
    let bytes = value.as_bytes();
    if bytes.len() >= 2 {
        let first = bytes[0];
        let last = bytes[bytes.len() - 1];
        if first.is_ascii()
            && last.is_ascii()
            && !matches!(first, b' ' | b'\t')
            && !matches!(last, b' ' | b'\t')
        {
            return value;
        }
    }
    value.trim_matches(is_foundation_whitespace)
}

enum ParseFailure {
    Invalid(ParseError),
    Cancelled,
}

impl From<ParseError> for ParseFailure {
    fn from(error: ParseError) -> Self {
        Self::Invalid(error)
    }
}

struct ParseContext<'a> {
    cancellation: Option<&'a CancellationToken>,
}

impl ParseContext<'_> {
    fn check(&self) -> Result<(), ParseFailure> {
        if self
            .cancellation
            .is_some_and(CancellationToken::is_cancelled)
        {
            Err(ParseFailure::Cancelled)
        } else {
            Ok(())
        }
    }

    fn insert_source_value(
        &self,
        values: &mut BTreeMap<String, String>,
        keys: &mut BTreeMap<String, String>,
        key: String,
        value: String,
    ) -> Result<(), ParseFailure> {
        if key.is_ascii() {
            // NFC is the identity on pure-ASCII keys, so the normalized order
            // equals the key order and the normalization map is redundant:
            // BTreeMap uniqueness already gives the same last-wins overwrite.
            values.insert(key, value);
            return Ok(());
        }
        let mut normalized = String::new();
        for (index, character) in key.nfc().enumerate() {
            if index.is_multiple_of(4096) {
                self.check()?;
            }
            normalized.push(character);
        }
        let original = keys.entry(normalized).or_insert(key);
        values.insert(original.clone(), value);
        Ok(())
    }
}

/// True when the line's first space/tab-delimited token is exactly `@plane`,
/// without allocating the split iterator's scan over the whole rest of line.
/// The '@' byte gate keeps ordinary body lines to one byte comparison instead
/// of a prefix memcmp call.
fn starts_plane_directive(line: &str) -> bool {
    const DIRECTIVE: &str = "@plane";
    line.as_bytes().first() == Some(&b'@')
        && line.starts_with(DIRECTIVE)
        && line
            .as_bytes()
            .get(DIRECTIVE.len())
            .is_none_or(|byte| *byte == b' ' || *byte == b'\t')
}

/// Splits a directive remainder into tokens, keeping single- or double-quoted
/// spans intact, appending into the caller's reused buffer. A backslash inside a quoted
/// span escapes the next character, so `\"` does not close a double-quoted value.
/// Returns an error on an unterminated quote. Tokens borrow from the input: quoting only
/// decides where tokens end, so no token is copied.
fn tokenize<'a>(
    input: &'a str,
    line: usize,
    context: &ParseContext<'_>,
    tokens: &mut Vec<&'a str>,
) -> Result<(), ParseFailure> {
    let bytes = input.as_bytes();
    tokens.clear();
    let mut start = 0;
    let mut in_token = false;
    let mut active_quote: Option<u8> = None;
    let mut escaped = false;

    for (index, &byte) in bytes.iter().enumerate() {
        if index.is_multiple_of(4096) {
            context.check()?;
        }
        if let Some(quote) = active_quote {
            if escaped {
                escaped = false;
            } else if byte == b'\\' {
                escaped = true;
            } else if byte == quote {
                active_quote = None;
            }
        } else if byte == b'"' || byte == b'\'' {
            if !in_token {
                start = index;
                in_token = true;
            }
            active_quote = Some(byte);
        } else if byte == b' ' || byte == b'\t' {
            if in_token {
                tokens.push(&input[start..index]);
                in_token = false;
            }
        } else {
            if !in_token {
                start = index;
                in_token = true;
            }
        }
    }

    if active_quote.is_some() {
        return Err(ParseError::InvalidPlaneDirective {
            line,
            detail: format!("unterminated quote in '{input}'"),
        }
        .into());
    }
    if in_token {
        tokens.push(&input[start..]);
    }
    Ok(())
}

/// Strips a single pair of matching surrounding quotes and reverses backslash
/// escaping (`\\` and `\"`). Mirrors the Swift `unquote(_:)` helper.
fn unquote(value: &str) -> String {
    let mut characters = value.chars();
    let first = characters.next();
    let last = characters.next_back();
    if let (Some(head), Some(tail)) = (first, last) {
        // Both quote forms are one byte, so the byte slice is UTF-8 safe.
        if value.len() >= 2 && ((head == '"' && tail == '"') || (head == '\'' && tail == '\'')) {
            let inner = &value[1..value.len() - 1];
            return unescape(inner);
        }
    }
    value.to_string()
}

/// Reverses the serializer's backslash escaping, so `\\` becomes `\` and `\"`
/// becomes `"`. Any other escaped character yields the character itself.
/// True when `value` contains a backslash. Directive values are short (labels
/// and attributes), where `str::contains` pays a `memchr_aligned` call whose
/// dispatch costs more than the scan; an inlined byte loop vectorizes instead.
fn contains_backslash(value: &str) -> bool {
    value.as_bytes().contains(&b'\\')
}

fn unescape(value: &str) -> String {
    if !contains_backslash(value) {
        return value.to_string();
    }
    // Unescaping never grows a value, so the input length is an exact upper
    // bound: one allocation instead of a doubling chain per escaped label.
    let mut result = String::with_capacity(value.len());
    let mut escaping = false;
    for character in value.chars() {
        if escaping {
            result.push(character);
            escaping = false;
        } else if character == '\\' {
            escaping = true;
        } else {
            result.push(character);
        }
    }
    if escaping {
        result.push('\\');
    }
    result
}

/// Returns the fence character if a trimmed line opens a fenced code block
/// (three or more backticks or tildes), otherwise `None`. The first-byte gate
/// keeps ordinary body lines to one byte comparison instead of prefix memcmp
/// calls; a line that does not start with the fence character cannot open one.
fn fence_character(trimmed: &str) -> Option<char> {
    let bytes = trimmed.as_bytes();
    if bytes.first() == Some(&b'`') && bytes.starts_with(b"```") {
        Some('`')
    } else if bytes.first() == Some(&b'~') && bytes.starts_with(b"~~~") {
        Some('~')
    } else {
        None
    }
}

/// Joins body lines, dropping leading and trailing blank lines. Returns `None`
/// when nothing but whitespace remains.
///
/// `source` is the string the lines were split from, and `lines` a consecutive
/// run of that one `split('\n')`. Consecutive split spans plus their single
/// '\n' separators are one contiguous span of `source`, so the selected run
/// copies in one piece instead of a join's per-line copies.
fn collapse(source: &str, lines: &[&str]) -> Option<String> {
    let mut start = 0;
    let mut end = lines.len();
    while start < end && trim_whitespace(lines[start]).is_empty() {
        start += 1;
    }
    while end > start && trim_whitespace(lines[end - 1]).is_empty() {
        end -= 1;
    }
    if start >= end {
        return None;
    }
    let selected = &lines[start..end];
    let base = source.as_ptr() as usize;
    let first = selected[0].as_ptr() as usize;
    let last = selected[selected.len() - 1];
    let last_end = last.as_ptr() as usize + last.len();
    debug_assert!(first >= base && last_end <= base + source.len());
    debug_assert!(selected
        .windows(2)
        .all(|pair| pair[1].as_ptr() as usize == pair[0].as_ptr() as usize + pair[0].len() + 1));
    Some(String::from(&source[first - base..last_end - base]))
}

/// Parses a finite decimal number for `z`/`x`/`y`: optional sign, digits with an
/// optional fraction, and an optional exponent. Hex, `inf`, `nan`, and values
/// that overflow to infinity are rejected, so all implementations agree on the
/// numeric grammar.
///
/// This hand-rolls the grammar `^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$`, then
/// parses to `f64` and requires the result to be finite.
fn parse_finite_decimal(text: &str) -> Option<f64> {
    if !matches_decimal_grammar(text) {
        return None;
    }
    match text.parse::<f64>() {
        Ok(value) if value.is_finite() => Some(value),
        _ => None,
    }
}

/// Matches the regular expression `^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$`
/// without any regex dependency.
fn matches_decimal_grammar(text: &str) -> bool {
    let bytes = text.as_bytes();
    let length = bytes.len();
    let mut index = 0;

    // Optional sign.
    if index < length && (bytes[index] == b'+' || bytes[index] == b'-') {
        index += 1;
    }

    // Mantissa: either `digits[.digits?]` or `.digits`.
    if index < length && bytes[index] == b'.' {
        // `.\d+`
        index += 1;
        let fraction_start = index;
        while index < length && bytes[index].is_ascii_digit() {
            index += 1;
        }
        if index == fraction_start {
            return false;
        }
    } else {
        // `\d+\.?\d*`
        let integer_start = index;
        while index < length && bytes[index].is_ascii_digit() {
            index += 1;
        }
        if index == integer_start {
            return false;
        }
        if index < length && bytes[index] == b'.' {
            index += 1;
            while index < length && bytes[index].is_ascii_digit() {
                index += 1;
            }
        }
    }

    // Optional exponent: `[eE][+-]?\d+`.
    if index < length && (bytes[index] == b'e' || bytes[index] == b'E') {
        index += 1;
        if index < length && (bytes[index] == b'+' || bytes[index] == b'-') {
            index += 1;
        }
        let exponent_start = index;
        while index < length && bytes[index].is_ascii_digit() {
            index += 1;
        }
        if index == exponent_start {
            return false;
        }
    }

    index == length
}

// MARK: - Parser internals

struct ExtractedFrontmatter {
    fields: Vec<(String, String)>,
    /// 1-based line number of the first body line, after the closing `---`.
    body_start_line: usize,
}

struct PendingPlane<'a> {
    line_number: usize,
    reserved: ReservedAttrs<'a>,
    extras: BTreeMap<String, String>,
}

fn extract_frontmatter(
    lines: &[&str],
    context: &ParseContext<'_>,
) -> Result<ExtractedFrontmatter, ParseFailure> {
    let mut index = 0;
    while index < lines.len() && trim_whitespace(lines[index]).is_empty() {
        context.check()?;
        index += 1;
    }
    if index >= lines.len() || trim_whitespace(lines[index]) != "---" {
        return Err(ParseError::MissingFrontmatter.into());
    }

    index += 1;
    let mut fields: Vec<(String, String)> = Vec::new();

    while index < lines.len() {
        context.check()?;
        let trimmed = trim_whitespace(lines[index]);
        if trimmed == "---" {
            return Ok(ExtractedFrontmatter {
                fields,
                body_start_line: index + 2,
            });
        }
        if !trimmed.is_empty() && !trimmed.starts_with('#') {
            match trimmed.find(':') {
                None => {
                    return Err(ParseError::InvalidFrontmatter(format!(
                        "expected 'key: value', found '{trimmed}'"
                    ))
                    .into());
                }
                Some(separator) => {
                    let key = trim_whitespace(&trimmed[..separator]).to_string();
                    let raw = trim_whitespace(&trimmed[separator + 1..]);
                    fields.push((key, unquote(raw)));
                }
            }
        }
        index += 1;
    }

    Err(
        ParseError::InvalidFrontmatter("frontmatter block was not closed with '---'".to_string())
            .into(),
    )
}

struct InterpretedFrontmatter {
    version: String,
    axis: String,
    title: Option<String>,
    metadata: BTreeMap<String, String>,
}

fn interpret_frontmatter(
    fields: Vec<(String, String)>,
    context: &ParseContext<'_>,
) -> Result<InterpretedFrontmatter, ParseFailure> {
    let mut version: Option<String> = None;
    let mut axis_value = String::from("layer");
    let mut title: Option<String> = None;
    let mut metadata: BTreeMap<String, String> = BTreeMap::new();
    let mut metadata_keys = BTreeMap::new();

    // The fields vector is local to one parse: the reserved keys consume the
    // value and metadata takes key and value by move, so nothing here clones.
    // The lowercase match key is only allocated when the field key actually
    // holds an uppercase or non-ASCII byte.
    for (key, value) in fields {
        context.check()?;
        let kind = {
            let lowered = if key.is_ascii() {
                if key.bytes().any(|byte| byte.is_ascii_uppercase()) {
                    std::borrow::Cow::Owned(key.to_ascii_lowercase())
                } else {
                    std::borrow::Cow::Borrowed(&key[..])
                }
            } else {
                std::borrow::Cow::Owned(key.to_lowercase())
            };
            match &lowered[..] {
                "3md" => 0,
                "axis" => 1,
                "title" => 2,
                _ => 3,
            }
        };
        match kind {
            0 => version = Some(value),
            1 => axis_value = axis(&value),
            2 => title = Some(value),
            _ => {
                context.insert_source_value(&mut metadata, &mut metadata_keys, key, value)?;
            }
        }
    }

    match version {
        Some(resolved) if !resolved.is_empty() => Ok(InterpretedFrontmatter {
            version: resolved,
            axis: axis_value,
            title,
            metadata,
        }),
        _ => Err(ParseError::MissingVersion.into()),
    }
}

/// The four reserved plane attributes, kept out of the extras map so
/// `make_plane` never rebuilds a BTreeMap it is about to destructure.
/// Plain (unquoted, unescaped) values borrow from the source line; only
/// quoted or escaped values allocate.
#[derive(Default)]
struct ReservedAttrs<'a> {
    z: Option<std::borrow::Cow<'a, str>>,
    x: Option<std::borrow::Cow<'a, str>>,
    y: Option<std::borrow::Cow<'a, str>>,
    label: Option<std::borrow::Cow<'a, str>>,
}

/// [`unquote`] without allocating when the value is provably unchanged: no
/// surrounding quote pair and no backslash to reverse.
fn unquote_borrowed(value: &str) -> std::borrow::Cow<'_, str> {
    if value.starts_with('"') || value.starts_with('\'') || contains_backslash(value) {
        std::borrow::Cow::Owned(unquote(value))
    } else {
        std::borrow::Cow::Borrowed(value)
    }
}

fn parse_directive<'a>(
    trimmed: &'a str,
    line: usize,
    context: &ParseContext<'_>,
    tokens: &mut Vec<&'a str>,
) -> Result<(ReservedAttrs<'a>, BTreeMap<String, String>), ParseFailure> {
    let remainder = trim_whitespace(&trimmed["@plane".len()..]);
    let mut reserved = ReservedAttrs::default();
    let mut extras: BTreeMap<String, String> = BTreeMap::new();
    let mut keys = BTreeMap::new();

    tokens.clear();
    tokenize(remainder, line, context, tokens)?;
    for token in tokens.iter().copied() {
        context.check()?;
        match token.find('=') {
            None => {
                return Err(ParseError::InvalidPlaneDirective {
                    line,
                    detail: format!("expected key=value, found '{token}'"),
                }
                .into());
            }
            Some(separator) => {
                let key = trim_whitespace(&token[..separator]);
                let key = if key.is_ascii() && !key.bytes().any(|byte| byte.is_ascii_uppercase()) {
                    std::borrow::Cow::Borrowed(key)
                } else {
                    std::borrow::Cow::Owned(key.to_lowercase())
                };
                let value = unquote_borrowed(trim_whitespace(&token[separator + 1..]));
                if key.is_empty() {
                    return Err(ParseError::InvalidPlaneDirective {
                        line,
                        detail: format!("empty attribute key in '{token}'"),
                    }
                    .into());
                }
                // Reserved keys are ASCII, so the lowercase Cow already holds
                // the exact key; a repeated reserved key overwrites, matching
                // the map's last-wins overwrite.
                match key.as_ref() {
                    "z" => reserved.z = Some(value),
                    "x" => reserved.x = Some(value),
                    "y" => reserved.y = Some(value),
                    "label" => reserved.label = Some(value),
                    _ => context.insert_source_value(
                        &mut extras,
                        &mut keys,
                        key.into_owned(),
                        value.into_owned(),
                    )?,
                }
            }
        }
    }

    Ok((reserved, extras))
}
fn optional_double(value: Option<&str>, key: &str, line: usize) -> Result<Option<f64>, ParseError> {
    match value {
        None => Ok(None),
        Some(raw) => match parse_finite_decimal(raw) {
            Some(number) => Ok(Some(number)),
            None => Err(ParseError::InvalidPlaneDirective {
                line,
                detail: format!("{key} must be a finite decimal number, found '{raw}'"),
            }),
        },
    }
}

fn make_plane<'a>(pending: PendingPlane<'a>, body: String) -> Result<Plane, ParseError> {
    let PendingPlane {
        line_number: line,
        reserved,
        extras,
    } = pending;

    let z_raw = reserved
        .z
        .as_deref()
        .ok_or(ParseError::MissingPlanePosition { line })?;
    let z = parse_finite_decimal(z_raw).ok_or_else(|| ParseError::InvalidPlaneDirective {
        line,
        detail: format!("z must be a finite decimal number, found '{z_raw}'"),
    })?;

    let x = optional_double(reserved.x.as_deref(), "x", line)?;
    let y = optional_double(reserved.y.as_deref(), "y", line)?;

    Ok(Plane {
        z,
        label: reserved.label.map(std::borrow::Cow::into_owned),
        x,
        y,
        attributes: extras,
        body,
    })
}

struct ParsedBody {
    preamble: Option<String>,
    planes: Vec<Plane>,
}

fn parse_body<'a>(
    source: &str,
    lines: &[&'a str],
    body_start_line: usize,
    context: &ParseContext<'_>,
) -> Result<ParsedBody, ParseFailure> {
    let mut seen_z = HashSet::new();
    let mut planes: Vec<Plane> = Vec::new();
    let mut pending: Option<PendingPlane> = None;
    // One line buffer, reused for the preamble and every plane body: the
    // collapse at each boundary copies into the plane's owned String anyway.
    let mut buffer: Vec<&str> = Vec::new();
    // One token buffer, reused across every directive: quoting only moves the
    // spans, so nothing here needs to outlive one directive.
    let mut tokens: Vec<&'a str> = Vec::new();
    let mut preamble: Option<String> = None;
    let mut fence: Option<char> = None;

    for (offset, &raw) in lines.iter().enumerate() {
        context.check()?;
        let line_number = body_start_line + offset;

        // A directive must begin at column 0 and sit outside a fenced code
        // block, so a `@plane` line inside ``` or ~~~ (or indented as a code
        // block) is body text, not a new plane.
        //
        // Every test below is a prefix test on the leading-trimmed line, and
        // a line whose first byte is an ASCII non-whitespace byte has an
        // unchanged leading trim (the only ASCII foundation whitespace
        // members are space and tab; multibyte members cannot hide behind an
        // ASCII byte). Ordinary body lines therefore dispatch on one byte and
        // never pay for a trim; the full trim is computed only where a test
        // can actually succeed.
        let mut is_directive = false;
        match raw.as_bytes().first() {
            None => {} // An empty line fails every test and is body text.
            Some(&b) if b.is_ascii() && b != b' ' && b != b'\t' => match (fence, b) {
                (Some(open), b'`') | (Some(open), b'~') => {
                    // A char array would match any one of its characters (the
                    // &[char] Pattern semantics), so compare against the
                    // literal marker.
                    let closing: &str = if open == '`' { "```" } else { "~~~" };
                    if raw.starts_with(closing) {
                        fence = None;
                    }
                }
                (None, b'`') | (None, b'~') => fence = fence_character(raw),
                (None, b'@') => {
                    // The directive test requires a leading '@', so the old
                    // space/tab guards could never reject a line this test
                    // accepts.
                    is_directive = starts_plane_directive(raw);
                }
                _ => {}
            },
            Some(_) => {
                // The first byte could be leading foundation whitespace
                // (or hide it as a multibyte member), so trim before testing.
                let trimmed = trim_whitespace(raw);
                if let Some(open) = fence {
                    let closing: &str = if open == '`' { "```" } else { "~~~" };
                    if trimmed.starts_with(closing) {
                        fence = None;
                    }
                } else if let Some(opened) = fence_character(trimmed) {
                    fence = Some(opened);
                }
                // starts_plane_directive cannot hold: the line does not begin
                // with '@'.
            }
        }

        if !is_directive {
            buffer.push(raw);
            continue;
        }
        let trimmed = trim_whitespace(raw);

        if let Some(flushed) = pending.take() {
            let body = collapse(source, &buffer).unwrap_or_default();
            buffer.clear();
            flush_pending(flushed, body, &mut seen_z, &mut planes)?;
        } else if preamble.is_none() {
            // Lines before the first directive are the preamble.
            preamble = collapse(source, &buffer);
            buffer.clear();
        }

        let (reserved, extras) = parse_directive(trimmed, line_number, context, &mut tokens)?;
        pending = Some(PendingPlane {
            line_number,
            reserved,
            extras,
        });
    }

    if let Some(flushed) = pending.take() {
        let body = collapse(source, &buffer).unwrap_or_default();
        buffer.clear();
        flush_pending(flushed, body, &mut seen_z, &mut planes)?;
    } else if planes.is_empty() && preamble.is_none() {
        preamble = collapse(source, &buffer);
    }

    if planes.is_empty() {
        return match preamble {
            None => Ok(ParsedBody {
                preamble: None,
                planes: Vec::new(),
            }),
            Some(content) => Ok(ParsedBody {
                preamble: None,
                planes: vec![Plane {
                    z: 0.0,
                    label: None,
                    x: None,
                    y: None,
                    attributes: BTreeMap::new(),
                    body: content,
                }],
            }),
        };
    }

    Ok(ParsedBody { preamble, planes })
}

fn flush_pending<'a>(
    pending: PendingPlane<'a>,
    body: String,
    seen_z: &mut HashSet<u64>,
    planes: &mut Vec<Plane>,
) -> Result<(), ParseError> {
    let plane = make_plane(pending, body)?;
    if !seen_z.insert(storage::position_key(plane.z)) {
        return Err(ParseError::DuplicatePlane { z: plane.z });
    }
    planes.push(plane);
    Ok(())
}

// MARK: - Public API

/// Parses 3md source text into a [`Document`].
///
/// Frontmatter is required and must declare a `3md` version key (the format's
/// magic marker). Planes are introduced by `@plane` directives carrying
/// `key=value` attributes; the text between directives is plain Markdown. A
/// document with no directives parses as a single plane at `z = 0`.
///
/// A leading UTF-8 byte order mark is stripped and CRLF line endings are
/// normalized to LF before parsing.
///
/// # Errors
///
/// Returns a [`ParseError`] when the source is malformed. Use
/// [`ParseError::code`] to get the canonical case name (`missingFrontmatter`,
/// `invalidFrontmatter`, `missingVersion`, `missingPlanePosition`,
/// `invalidPlaneDirective`, or `duplicatePlane`).
/// Splits `source` at every `'\n'`, producing the same spans as
/// `source.split('\n')`: consecutive slices of the source, with a final (possibly
/// empty) span after the last newline. A word-at-a-time scan finds the newline
/// bytes without one `memchr` call per line, which for short lines is dominated
/// by per-call setup.
fn split_lines(source: &str) -> Vec<&str> {
    const NEWLINE_WORD: usize = 0x0A0A_0A0A_0A0A_0A0A;
    const LOW_BIT: usize = 0x0101_0101_0101_0101;
    const HIGH_BIT: usize = 0x8080_8080_8080_8080;

    let bytes = source.as_bytes();
    // Capacity hint from the source length: bench corpora average 33-55 bytes
    // per line, so len/32 lands near the line count without a counting pass.
    // Under-estimates just resume doubling; over-estimates cost one larger
    // allocation. Counting passes (runs 8, 9) cost more than they saved; this
    // hint costs nothing.
    let mut lines: Vec<&str> = Vec::with_capacity(bytes.len() / 32 + 16);
    let mut start = 0;
    let mut i = 0;
    while i + size_of::<usize>() <= bytes.len() {
        let word = usize::from_ne_bytes(
            bytes[i..i + size_of::<usize>()]
                .try_into()
                .expect("slice of usize width"),
        );
        let zeros = word ^ NEWLINE_WORD;
        // Classic zero-byte detection: a newline byte makes one 0x80 bit set in
        // (zeros - LOW_BIT) & !zeros & HIGH_BIT, at the byte's own lane.
        let hits = zeros.wrapping_sub(LOW_BIT) & !zeros & HIGH_BIT;
        if hits != 0 {
            let lane = hits.trailing_zeros() as usize / 8;
            #[cfg(target_endian = "big")]
            let lane = size_of::<usize>() - 1 - lane;
            let at = i + lane;
            // '\n' is ASCII, so `at` is a char boundary; slicing is checked.
            lines.push(&source[start..at]);
            start = at + 1;
            i = start;
        } else {
            i += size_of::<usize>();
        }
    }
    while i < bytes.len() {
        if bytes[i] == b'\n' {
            lines.push(&source[start..i]);
            start = i + 1;
        }
        i += 1;
    }
    lines.push(&source[start..]);
    lines
}

/// Like [`split_lines`], but refuses any source whose CRLF normalization would
/// not be the identity, so the caller can skip the separate
/// `contains("\r\n")` pre-scan. Only a `'\r'` immediately before a `'\n'`
/// changes the split (normalization replaces exactly those pairs), so the
/// carriage check runs only at newline hits instead of a second SWAR chain
/// over every word; a lone `'\r'` passes through inside its line, exactly as
/// `split('\n')` keeps it. Returns `None` when the source holds a `"\r\n"`
/// pair; the caller then takes the normalization path.
fn split_lines_carriage_free(source: &str) -> Option<Vec<&str>> {
    const NEWLINE_WORD: usize = 0x0A0A_0A0A_0A0A_0A0A;
    const LOW_BIT: usize = 0x0101_0101_0101_0101;
    const HIGH_BIT: usize = 0x8080_8080_8080_8080;

    let bytes = source.as_bytes();
    // Capacity hint from the source length: bench corpora average 33-55 bytes
    // per line, so len/32 lands near the line count without a counting pass.
    // Under-estimates just resume doubling; over-estimates cost one larger
    // allocation. Counting passes (runs 8, 9) cost more than they saved; this
    // hint costs nothing.
    let mut lines: Vec<&str> = Vec::with_capacity(bytes.len() / 32 + 16);
    let mut start = 0;
    let mut i = 0;
    while i + size_of::<usize>() <= bytes.len() {
        let word = usize::from_ne_bytes(
            bytes[i..i + size_of::<usize>()]
                .try_into()
                .expect("slice of usize width"),
        );
        let zeros = word ^ NEWLINE_WORD;
        let hits = zeros.wrapping_sub(LOW_BIT) & !zeros & HIGH_BIT;
        if hits != 0 {
            let lane = hits.trailing_zeros() as usize / 8;
            #[cfg(target_endian = "big")]
            let lane = size_of::<usize>() - 1 - lane;
            let at = i + lane;
            if at > 0 && bytes[at - 1] == b'\r' {
                return None;
            }
            lines.push(&source[start..at]);
            start = at + 1;
            i = start;
        } else {
            i += size_of::<usize>();
        }
    }
    while i < bytes.len() {
        if bytes[i] == b'\n' {
            if i > 0 && bytes[i - 1] == b'\r' {
                return None;
            }
            lines.push(&source[start..i]);
            start = i + 1;
        }
        i += 1;
    }
    lines.push(&source[start..]);
    Some(lines)
}

pub fn parse(source: &str) -> Result<Document, ParseError> {
    match parse_internal(source, &ParseContext { cancellation: None }) {
        Ok(document) => Ok(document),
        Err(ParseFailure::Invalid(error)) => Err(error),
        Err(ParseFailure::Cancelled) => unreachable!("raw parsing has no cancellation token"),
    }
}

fn parse_internal(source: &str, context: &ParseContext<'_>) -> Result<Document, ParseFailure> {
    context.check()?;
    // Fused fast path: the line splitter also watches for '\r'. When the source
    // has no carriage return at all, CRLF normalization is the identity and the
    // separate contains("\r\n") pre-scan of the whole input is skipped.
    if !source.starts_with('\u{FEFF}') {
        if let Some(lines) = split_lines_carriage_free(source) {
            return finish_parse(source, lines, context);
        }
    }
    // Only copy when the source actually contains CRLF; otherwise borrow.
    let normalized: std::borrow::Cow<'_, str> = if source.contains("\r\n") {
        std::borrow::Cow::Owned(source.replace("\r\n", "\n"))
    } else {
        std::borrow::Cow::Borrowed(source)
    };
    let normalized = match normalized.strip_prefix('\u{FEFF}') {
        Some(stripped) => std::borrow::Cow::Owned(stripped.to_string()),
        None => normalized,
    };
    let lines = split_lines(&normalized);
    finish_parse(&normalized, lines, context)
}

fn finish_parse(
    normalized: &str,
    lines: Vec<&str>,
    context: &ParseContext<'_>,
) -> Result<Document, ParseFailure> {
    let frontmatter = extract_frontmatter(&lines, context)?;
    let interpreted = interpret_frontmatter(frontmatter.fields, context)?;
    let parsed_body = parse_body(
        normalized,
        &lines[frontmatter.body_start_line - 1..],
        frontmatter.body_start_line,
        context,
    )?;
    context.check()?;

    Ok(Document {
        version: interpreted.version,
        axis: interpreted.axis,
        title: interpreted.title,
        metadata: interpreted.metadata,
        preamble: parsed_body.preamble,
        planes: parsed_body.planes,
    })
}

pub(crate) fn parse_with_options(
    source: &str,
    options: &OperationOptions,
) -> Result<Document, DocumentStorageError> {
    parse_internal(
        source,
        &ParseContext {
            cancellation: options.cancellation.as_ref(),
        },
    )
    .map_err(|error| match error {
        ParseFailure::Invalid(error) => DocumentStorageError::InvalidText(error),
        ParseFailure::Cancelled => DocumentStorageError::Cancelled,
    })
}

/// Extracts every cross-plane link from a [`Document`]'s plane bodies.
///
/// A cross-plane link matches the regular expression
/// `\[\[z=([^\]|]+)(?:\|([^\]]*))?\]\]`. The captured target is validated as a
/// finite decimal with the same grammar as the `z` attribute; if it is not a
/// finite decimal, the sequence is not a link and is ignored. The optional
/// second group is the link text: `None` when absent, `Some(value)` (which may
/// be `Some("")`) when present.
///
/// Links are returned in document order: planes in source order, then links
/// left to right within each body. [`CrossPlaneLink::target_exists`] reports
/// whether any plane in the document has a `z` equal to the link's target,
/// using the same numeric equality as duplicate detection.
#[must_use]
pub fn links(document: &Document) -> Vec<CrossPlaneLink> {
    let known_z: Vec<f64> = document.planes.iter().map(|plane| plane.z).collect();
    let mut result: Vec<CrossPlaneLink> = Vec::new();

    for plane in &document.planes {
        extract_links(&plane.body, plane.z, &known_z, &mut result);
    }

    result
}

impl Document {
    /// Extracts every cross-plane link from this document's plane bodies, in
    /// document order. See the free function [`links`] for the full contract.
    #[must_use]
    pub fn links(&self) -> Vec<CrossPlaneLink> {
        links(self)
    }
}

/// Scans a single body string for `[[z=...]]` patterns, equivalent to the regex
/// `\[\[z=([^\]|]+)(?:\|([^\]]*))?\]\]`, and appends one record per valid link.
fn extract_links(body: &str, source_z: f64, known_z: &[f64], result: &mut Vec<CrossPlaneLink>) {
    if body.is_empty() {
        return;
    }

    let characters: Vec<char> = body.chars().collect();
    let length = characters.len();
    let mut index = 0;

    while index < length {
        // Look for the literal opener `[[z=`.
        if index + 4 <= length
            && characters[index] == '['
            && characters[index + 1] == '['
            && characters[index + 2] == 'z'
            && characters[index + 3] == '='
        {
            if let Some((link, next)) = scan_link(&characters, index + 4, source_z, known_z) {
                if let Some(found) = link {
                    result.push(found);
                }
                index = next;
                continue;
            }
        }
        index += 1;
    }
}

/// Scans a candidate link starting just after `[[z=`. Returns the parsed link
/// (or `None` when the target is not a finite decimal but the `]]` closer was
/// still found) together with the index just past the closing `]]`, or `None`
/// when no closing `]]` is present, mirroring the regex semantics.
fn scan_link(
    characters: &[char],
    start: usize,
    source_z: f64,
    known_z: &[f64],
) -> Option<(Option<CrossPlaneLink>, usize)> {
    let length = characters.len();

    // Target group: `[^\]|]+` (one or more characters that are not `]` or `|`).
    let mut index = start;
    let target_start = index;
    while index < length && characters[index] != ']' && characters[index] != '|' {
        index += 1;
    }
    if index == target_start {
        // Empty target: `[^\]|]+` requires at least one character.
        return None;
    }
    let target: String = characters[target_start..index].iter().collect();

    // Optional text group: `(?:\|([^\]]*))?`.
    let mut text: Option<String> = None;
    if index < length && characters[index] == '|' {
        index += 1;
        let text_start = index;
        while index < length && characters[index] != ']' {
            index += 1;
        }
        text = Some(characters[text_start..index].iter().collect());
    }

    // Closer: `]]`.
    if index + 2 > length || characters[index] != ']' || characters[index + 1] != ']' {
        return None;
    }
    let after = index + 2;

    match parse_finite_decimal(&target) {
        Some(target_z) => {
            let target_exists = known_z.contains(&target_z);
            Some((
                Some(CrossPlaneLink {
                    source_z,
                    target_z,
                    text,
                    target_exists,
                }),
                after,
            ))
        }
        None => Some((None, after)),
    }
}

// MARK: - Serializer

/// Formats a number as an integer string when it is whole and within a safe
/// range, falling back to the default decimal representation otherwise. Mirrors
/// the Swift `formatted3MD()` helper and the TypeScript `formatNumber`.
fn format_number(value: f64) -> String {
    if value == value.round() && value.abs() < 1e15 {
        format!("{}", value as i64)
    } else {
        let mut text = format!("{value}");
        if !text.contains('.') && !text.contains('e') && !text.contains('E') && value.is_finite() {
            text.push_str(".0");
        }
        text
    }
}

/// Wraps a value in double quotes when it contains whitespace, a quote, a
/// backslash, or is empty (or when `force_quote` is `true`). Backslashes and
/// double-quotes are escaped so the value round-trips through [`parse`].
fn quote_if_needed(value: &str, force_quote: bool) -> String {
    let needs_quote = force_quote
        || value.contains(' ')
        || value.contains('\t')
        || value.contains('"')
        || value.contains('\\')
        || (value.starts_with('\'') && value.ends_with('\'') && value.len() >= 2)
        || value.starts_with(is_foundation_whitespace)
        || value.ends_with(is_foundation_whitespace)
        || value.is_empty();
    if !needs_quote {
        return value.to_string();
    }
    let escaped = value.replace('\\', "\\\\").replace('"', "\\\"");
    format!("\"{escaped}\"")
}

fn frontmatter_lines(document: &Document) -> Vec<String> {
    let mut lines = vec![
        "---".to_string(),
        format!("3md: {}", quote_if_needed(&document.version, false)),
        format!("axis: {}", quote_if_needed(&document.axis, false)),
    ];

    if let Some(title) = &document.title {
        lines.push(format!("title: {}", quote_if_needed(title, false)));
    }

    // BTreeMap iterates in sorted key order, matching the Swift/TS sort.
    for (key, value) in &document.metadata {
        lines.push(format!("{key}: {}", quote_if_needed(value, false)));
    }
    lines.push("---".to_string());

    lines
}

fn directive_line(plane: &Plane) -> String {
    let mut parts = vec![
        "@plane".to_string(),
        format!("z={}", format_number(plane.z)),
    ];

    if let Some(label) = &plane.label {
        parts.push(format!("label={}", quote_if_needed(label, true)));
    }
    if let Some(x) = plane.x {
        parts.push(format!("x={}", format_number(x)));
    }
    if let Some(y) = plane.y {
        parts.push(format!("y={}", format_number(y)));
    }

    for (key, value) in &plane.attributes {
        parts.push(format!("{key}={}", quote_if_needed(value, true)));
    }

    parts.join(" ")
}

/// Renders a [`Document`] back into 3md source text.
///
/// The output round-trips through [`parse`]: parsing serialized text yields an
/// equivalent document. Quoted values are escaped on the way out and unescaped
/// on the way in, so values containing spaces, quotes, or backslashes
/// round-trip exactly. Mirrors the Swift `Serializer`.
#[must_use]
pub fn serialize(document: &Document) -> String {
    let mut lines = frontmatter_lines(document);

    if let Some(preamble) = &document.preamble {
        lines.push(String::new());
        lines.push(preamble.clone());
    }

    for plane in &document.planes {
        lines.push(String::new());
        lines.push(directive_line(plane));
        if !plane.body.is_empty() {
            lines.push(plane.body.clone());
        }
    }

    let mut output = lines.join("\n");
    output.push('\n');
    output
}

impl Document {
    /// Renders this document back into 3md source text. See the free function
    /// [`serialize`] for the full contract.
    #[must_use]
    pub fn serialize(&self) -> String {
        serialize(self)
    }
}
