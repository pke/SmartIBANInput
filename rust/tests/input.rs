use smart_iban_input::{analyze, Keyboard, Status};
#[test]
fn guides_and_validates() {
    assert_eq!(analyze("d").allowed, "EJKO");
    assert_eq!(analyze("GB82").keyboard, Keyboard::Alpha);
    assert_eq!(analyze("GB82 west").keyboard, Keyboard::Numeric);
    assert_eq!(analyze("DE89 37").formatted, "DE89 37");
    assert_eq!(analyze("DE89370400440532013000").status, Status::Valid);
    assert_eq!(analyze("DE89370400440532013001").status, Status::Checksum);
    assert_eq!(analyze("DE\0").status, Status::Format);
}

#[test]
fn caret_preserves_validation() {
    let s = smart_iban_input::analyze_at("GB82 WEST 1234 5698 7654 32", 6);
    assert_eq!(s.keyboard, Keyboard::Alpha);
    assert_eq!(s.status, Status::Valid);
}
