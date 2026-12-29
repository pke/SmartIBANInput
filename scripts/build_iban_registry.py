#!/usr/bin/env python3
"""Extract only public technical IBAN fields from the official SWIFT TXT registry.

Download the current TXT using the link on SWIFT's IBAN page, then pass its
local path. A privacy-filtered JSON snapshot with technicalRows, sourceSHA256,
and sourceLastModified is also accepted. No contact rows enter the output.
"""

import argparse
import hashlib
import json
import re
from pathlib import Path


SOURCE_URL = "https://www.swift.com/swift-resource/11971/download"
SOURCE_PAGE = "https://www.swift.com/standards/data-standards/iban-international-bank-account-number"
CURRENT_SHA256 = "ad13d9595a991790ad1a5a1363d574a43357c710e3bce2170f95c9bef8932df0"
FIELDS = (
    "IBAN prefix country code (ISO 3166)",
    "BBAN structure",
    "IBAN length",
    "IBAN electronic format example",
)


def technical_rows(raw):
    """Select allowlisted rows without retaining any contact or address fields."""
    if raw.lstrip().startswith(b"{"):
        snapshot = json.loads(raw)
        rows = {key: snapshot["technicalRows"][key] for key in FIELDS}
        return rows, snapshot["sourceSHA256"], snapshot["sourceLastModified"]

    if raw.startswith((b"\xff\xfe", b"\xfe\xff")):
        text = raw.decode("utf-16")
    else:
        try:
            text = raw.decode("utf-8-sig")
        except UnicodeDecodeError:
            text = raw.decode("cp1252")
    rows = {}
    for line in text.splitlines():
        columns = line.split("\t")
        if columns[0] in FIELDS:
            if columns[0] in rows:
                raise ValueError(f"Duplicate technical row: {columns[0]}")
            rows[columns[0]] = columns[1:]
    return rows, hashlib.sha256(raw).hexdigest(), None


def extract_countries(rows, expected_count):
    if set(rows) != set(FIELDS):
        raise ValueError("Missing one or more required technical rows")
    if any(len(rows[field]) != expected_count for field in FIELDS):
        raise ValueError("Technical row widths do not match the expected country count")

    countries = []
    seen = set()
    characters = {"n": "[0-9]", "a": "[A-Z]", "c": "[A-Za-z0-9]"}
    for code, structure, length_text, example in zip(*(rows[field] for field in FIELDS)):
        if re.fullmatch(r"[A-Z]{2}", code) is None or code in seen:
            raise ValueError(f"Invalid or duplicate country prefix: {code!r}")
        seen.add(code)
        segments = re.findall(r"([1-9][0-9]*)!([nac])", structure)
        if "".join(f"{count}!{kind}" for count, kind in segments) != structure:
            raise ValueError(f"Unsupported BBAN structure for {code}: {structure}")
        length = int(length_text)
        if sum(int(count) for count, _ in segments) != length - 4:
            raise ValueError(f"BBAN and IBAN lengths disagree for {code}")
        pattern = code + r"[0-9]{2}" + "".join(
            characters[kind] + "{" + count + "}" for count, kind in segments
        )
        if len(example) != length or re.fullmatch(pattern, example) is None:
            raise ValueError(f"Official example does not match national format for {code}")
        if not 2 <= int(example[2:4]) <= 98:
            raise ValueError(f"Noncanonical example check digits for {code}")
        rearranged = example[4:] + example[:4]
        numeric = "".join(str(ord(char) - 55) if "A" <= char <= "Z" else char for char in rearranged)
        if int(numeric) % 97 != 1:
            raise ValueError(f"Official example has invalid MOD97 checksum for {code}")
        countries.append({
            "countryCode": code,
            "ibanLength": length,
            "bbanStructure": structure,
            "example": example,
        })
    return sorted(countries, key=lambda country: country["countryCode"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="Official TXT or filtered technical snapshot JSON")
    parser.add_argument("--output", type=Path, default=Path(__file__).resolve().parents[1]
                        / "swift/iban-registry.json")
    parser.add_argument("--release", type=int, default=103)
    parser.add_argument("--published", default="2026-09-17")
    parser.add_argument("--retrieved", default="2026-11-06")
    parser.add_argument("--source-last-modified", default="2026-09-17T16:03:17Z")
    parser.add_argument("--expected-sha256", default=CURRENT_SHA256)
    parser.add_argument("--expected-country-count", type=int, default=89)
    args = parser.parse_args()
    rows, source_hash, source_modified = technical_rows(args.input.read_bytes())
    if source_hash != args.expected_sha256:
        raise ValueError("Source SHA256 differs: verify the latest release before updating import metadata")
    countries = extract_countries(rows, args.expected_country_count)
    output = {
        "registry": {
            "authority": "SWIFT",
            "release": args.release,
            "published": args.published,
            "retrieved": args.retrieved,
            "sourceURL": SOURCE_URL,
            "registryPageURL": SOURCE_PAGE,
            "sourceLastModified": source_modified or args.source_last_modified,
            "sourceSHA256": source_hash,
            "countryCount": len(countries),
        },
        "countries": countries,
    }
    args.output.write_text(json.dumps(output, indent=2, ensure_ascii=True) + "\n", encoding="utf-8")
    print(f"Wrote {len(countries)} official IBAN formats from SWIFT Registry Release {args.release}")


if __name__ == "__main__":
    main()
