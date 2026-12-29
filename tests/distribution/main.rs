mod smartiban;
fn main() {
    for row in include_str!("vectors.tsv").lines() {
        let v: Vec<_> = row.split('\t').collect();
        let s = smartiban::analyze_at(v[0], v[2].parse().unwrap());
        assert_eq!([ (s.status as u8).to_string(), (s.keyboard as u8).to_string(),
            s.expected_length.to_string(), s.value, s.formatted, s.allowed ], v[3..], "{row}");
    }
    assert_eq!(smartiban::analyze("D").allowed, "EJKO");
}
