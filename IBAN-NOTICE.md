# IBAN format metadata

The bundled `swift/iban-registry.json`
contains technical facts extracted from the official SWIFT ISO 13616 IBAN Registry:
the registered country prefix, IBAN length, BBAN character structure, and a public
electronic-format example for each of its 89 registered national formats.

- Registry release: **103, September 2026**.
- Official resource publication date: **17 September 2026**.
- Retrieved and verified: **6 November 2026**.
- [Official registry page](https://www.swift.com/standards/data-standards/iban-international-bank-account-number).
- [Official resource listing with release and publication date](https://www.swift.com/standards/standards-resources?category%5B0%5D=169031).
- [Official TXT download](https://www.swift.com/swift-resource/11971/download).
- [Official PDF download](https://www.swift.com/resource/iban-registry-pdf).
- TXT source `Last-Modified`: `2026-09-17T16:03:17Z`.
- SHA-256 of the original, decompressed TXT response bytes:
  `ad13d9595a991790ad1a5a1363d574a43357c710e3bce2170f95c9bef8932df0`.

All registered prefixes in this release are included, including XK. Countries and
territories that use another country's registered prefix use that prefix's format.
Unregistered or experimental IBAN-like formats are not included. Release 103
changes Brazil's bank-identifier field to `8!c`; the bundled BR format and example
include this update.

The source publication's legal notice states **SWIFT © 2022. All rights reserved.**
It describes the publication as informational and asks readers to consult the
latest available version. Its copyright, marks, and other rights remain with their
respective owners. This factual extraction does not claim a permissive license for,
or redistribute, the full source publication. No source prose, contact details,
names, addresses, telephone numbers, or email addresses are bundled.

The notation is interpreted as follows: `n` is ASCII digits 0–9, `a` is uppercase
ASCII letters A–Z, and `c` is ASCII letters or digits. `!` marks a fixed count.
Lowercase user input is normalized to uppercase. Validation checks the registered
length and character positions, canonical IBAN check digits 02–98, and ISO/IEC 7064
MOD97-10. It does not check domestic checksum rules, bank allocation, ownership,
account existence, or whether an account can receive payments.

The keyboard loads the bundled JSON locally; it performs no registry download at
runtime. Public examples are test fixtures, not payment destinations or user data.

## Rebuilding the resource

Download the current TXT from the official registry page, verify its release and
publication date against the PDF and resource listing, then run:

```sh
python3 scripts/build_iban_registry.py /path/to/iban-registry.txt
```

The importer allowlists only the four technical rows listed above. It verifies the
source SHA-256, all row widths, unique country prefixes, every BBAN/IBAN length,
every example's national structure, and every example's MOD97 checksum before
writing the JSON. For Release 103 its defaults reproduce the bundled resource.
It can also read a privacy-filtered technical snapshot JSON containing
`technicalRows`, `sourceSHA256`, and `sourceLastModified` from a verified in-memory
fetch, so source contact rows do not need to be saved locally.

When a future release is published, explicitly update the import metadata with
`--release`, `--published`, `--retrieved`, `--source-last-modified`,
`--expected-sha256`, and `--expected-country-count` after verifying the official
source. Review the resulting data changes and update this notice and the complete
registry-coverage test. The default hash check intentionally rejects an unnoticed
new or stale source file.
