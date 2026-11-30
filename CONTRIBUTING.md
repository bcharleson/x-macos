# Contributing

Issues and pull requests are welcome.

- Keep changes small enough to review in one pass.
- Match the Swift style already in `X/Sources`.
- Add a test in `X/Tests` when you change destination URLs, link policy, the upgrade welcome, or Money URL detection.
- Do not change `PRODUCT_BUNDLE_IDENTIFIER`, `SUFeedURL`, or `SUPublicEDKey` unless you are deliberately cutting this app off from installed copies. See [docs/SPARKLE.md](docs/SPARKLE.md).
- Do not commit signing keys, Sparkle private seeds, or notarization credentials.

This is an unofficial client. It is not affiliated with X Corp. or xAI.
