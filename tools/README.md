# Prism tools

- `measure-data-viewer.ps1` compares low and high selection counts under fixed runner fuel budgets. See [performance guidance](../DEVELOPMENT.md).

- `test-stocktake.ps1` checks, compiles and runs the inventory example on Windows with PowerShell 7.
- `export-data-viewer.ps1` and `export-gallery-v2.ps1` generate 4 and 11 deterministic frames. Set `-OutDir` to a scratch directory for review.
- `run-app.ps1` builds and runs data-viewer, gallery-v2, gallery or converter with fresh sibling binaries. It records binary SHA-256 and sibling HEAD, propagates the runner exit code, and grants converter only picker, its codec package, and the app-directory filesystem roots.
- `test-run-app.ps1` uses real temporary console executables to verify exit-code propagation, converter arguments, and stale-runner rejection.
- `test-converter.ps1` compiles the real converter and verifies PNG re-encoding, byte-stable repeat, typed bad-signature refusal, and bounded Chinese UI smoke.
- `verify-converter.ps1` runs the nine fail-closed acceptance cases with real source, runner, codec package, cancellation, and filesystem boundaries; success is `VERIFY_CONVERTER_OK cases=9`.
- `show-capture.ps1` captures a real window client area twice, checks declared dimensions and repeat equality, and records DPI and SHA-256 without leaving the window topmost.
- `export-baseline.ps1` clears stale BGRA outputs, verifies cross-process and per-file frame digests, preserves build errors, supports an explicit Rust toolchain, and exports fresh PNGs.
- `test-capture-tools.ps1` drives a real WinForms window and a stale-BGRA fixture through both capture/export paths.
- `export-converter.ps1` builds the real converter and exports eight named real-window states with dimensions, DPI, hashes, and binary identity; its README keeps the six pure offline exports as a separate residual.
- `check-contrast.ps1` verifies 16 text/decorative/boundary pairs, including 3:1 strong interactive borders.
- `check-token-parity.ps1` compares 16 shared DESIGN/Rust colors and the `prism-v1.1` token identity.
