#[derive(Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum Keyboard {
    None,
    Alpha,
    Numeric,
    Alphanumeric,
}
#[derive(Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum Status {
    Format,
    Incomplete,
    Checksum,
    Valid,
}
pub struct State {
    pub status: Status,
    pub keyboard: Keyboard,
    pub expected_length: u8,
    pub value: String,
    pub formatted: String,
    pub allowed: String,
}

mod masks;
const DIGITS: &str = "0123456789";
const LETTERS: &str = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";

pub fn analyze(text: &str) -> State {
    analyze_at(text, text.len())
}

/// The caret is a UTF-8 byte offset in the supplied, possibly grouped text.
pub fn analyze_at(text: &str, caret: usize) -> State {
    let invalid = State {
        status: Status::Format,
        keyboard: Keyboard::None,
        expected_length: 0,
        value: String::new(),
        formatted: String::new(),
        allowed: String::new(),
    };
    let mut value = String::new();
    let mut position = 0;
    for (offset, ch) in text.char_indices() {
        if matches!(ch, ' ' | '\u{a0}') {
            continue;
        }
        if !ch.is_ascii_alphanumeric() || value.len() == 34 {
            return invalid;
        }
        value.push(ch.to_ascii_uppercase());
        if offset < caret {
            position += 1;
        }
    }

    let mut status = Status::Incomplete;
    let mut mask = "";
    if value.len() >= 2 {
        let Some((_, pattern)) = masks::MASKS.iter().find(|(code, _)| *code == &value[..2]) else {
            return invalid;
        };
        mask = pattern;
        if value.len() > mask.len() {
            return invalid;
        }
        for (c, kind) in value.bytes().zip(mask.bytes()) {
            if (kind == b'n' && !c.is_ascii_digit()) || (kind == b'a' && !c.is_ascii_uppercase()) {
                return invalid;
            }
        }
        if value.len() == mask.len() {
            status = if checksum(&value) {
                Status::Valid
            } else {
                Status::Checksum
            };
        }
    }

    let (keyboard, allowed) = if position < 2 {
        let mut next = String::new();
        for (code, _) in masks::MASKS {
            if code.starts_with(&value[..position]) {
                let letter = code.as_bytes()[position] as char;
                if !next.contains(letter) {
                    next.push(letter);
                }
            }
        }
        if next.is_empty() {
            return invalid;
        }
        (Keyboard::Alpha, next)
    } else {
        match mask.as_bytes().get(position) {
            Some(b'a') => (Keyboard::Alpha, LETTERS.to_owned()),
            Some(b'n') => (Keyboard::Numeric, DIGITS.to_owned()),
            Some(b'c') => (Keyboard::Alphanumeric, format!("{DIGITS}{LETTERS}")),
            _ => (Keyboard::None, String::new()),
        }
    };
    if value.len() == 1
        && !masks::MASKS
            .iter()
            .any(|(code, _)| code.starts_with(&value))
    {
        return invalid;
    }
    let mut formatted = String::new();
    for (i, c) in value.chars().enumerate() {
        if i > 0 && i % 4 == 0 {
            formatted.push(' ');
        }
        formatted.push(c);
    }
    State {
        status,
        keyboard,
        expected_length: mask.len() as u8,
        value,
        formatted,
        allowed,
    }
}

fn checksum(value: &str) -> bool {
    if !("02"..="98").contains(&&value[2..4]) {
        return false;
    }
    value[4..]
        .chars()
        .chain(value[..4].chars())
        .fold(0, |acc, c| {
            let digit = c.to_digit(36).expect("validated ASCII");
            (acc * if digit < 10 { 10 } else { 100 } + digit) % 97
        })
        == 1
}
