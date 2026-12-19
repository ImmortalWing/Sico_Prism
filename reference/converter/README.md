# Converter reference frames

> Generated from real Sico source (`apps/converter/converter.sico`), the real `.sapp` codec package, and the real Windows Direct2D runner (`sico-runner.exe`).
> - core HEAD: `a41987233629f2145323d0d3cf5e2402b7d13691` (plus uncommitted `sico` `--dump-frame` / `ui@1.1` fixes)
> - token set: `prism-v1.1` (`BORDER_STRONG=#858B91`)
> - host: `SUNPC`
> - toolchain: `1.100.0-x86_64-pc-windows-msvc`
> - `sico.exe` SHA-256 (offline export): `e4e63705dad951940afc583632f486add40c930e4953869f140e4c1d1ca98a91`
> - `sico-runner.exe` SHA-256 (offline export): `7d4a2c1329db84c71126608201d41fd9853b43f704691028555c3cfe39509c3d`
> - `sico-runner.exe` SHA-256 (interactive capture): `5e52589e5cbc24545ee3ca594ec1ab78a5d3f748aac22060c430abd644fe383e`

## Generation commands

- Six offline deterministic frames (`empty`, `ready`, `progress`, `success`, `error`, `narrow-long-path`):
  `powershell -NoProfile -ExecutionPolicy Bypass -File tools/export-converter-offline.ps1`
  (two independent headless `sico-runner --json --grant-ui --picker --dump-frame <path> ... -- --dump <state>` processes, byte-identical raw BGRA8 verified)
- Two interactive real-window frames (`focus`, `dropdown`):
  `powershell -NoProfile -ExecutionPolicy Bypass -File tools/export-converter.ps1`
  (real window via `--show-window`, fixed DPI 96, animations off, repeated `PrintWindow` capture verified)

## Frame manifest

| State | Size | Evidence class | DPI | Two-run match | BGRA8 SHA-256 | PNG SHA-256 |
|---|---:|---|---:|---|---|---|
| empty | 880x560 | offline-deterministic (headless) | N/A (96 logical) | true (2 processes) | `882b1c600b7d449a227ae706bf4fe4457869b998f05b317b303de759bd72a348` | `7d93e1fb9710b024d0371b747dad0bfd8205b5f710f6b12da1a93fc7b7098574` |
| ready | 880x560 | offline-deterministic (headless) | N/A (96 logical) | true (2 processes) | `fff6a827f0aafa9901cfb6d62895a434d8779ac779b911117bd272ccb383c29a` | `6976a627d0734e08fb43fff42d9e16c5bba258e32933399fcb0987c1fd141448` |
| progress | 880x560 | offline-deterministic (headless) | N/A (96 logical) | true (2 processes) | `b4ecf178a949aea5a7569eb0a4f7fbe5b45594905d68037281913054d171ec6c` | `eeaf86f7604b04bbe305ce008dbfb91466ce8889b132dab87eccca7f22e3ad32` |
| success | 880x560 | offline-deterministic (headless) | N/A (96 logical) | true (2 processes) | `0cfdfb70fd26f9bed6e54a72f8bf35d0cb7ef3585e0de98df4d74697b3c17f31` | `56db4a8c8426e35e2bbaba61f5434b5c47c728d688a40b4e4226b54f2217e412` |
| error | 880x560 | offline-deterministic (headless) | N/A (96 logical) | true (2 processes) | `4d6dc444d571198d6e9bef0e129f60471dd87be78aff76e20c52dbf444b0080c` | `de7bc93fef67a096c4260cb74e3923f234ecebecd4667e283fdf11a51a37750f` |
| narrow-long-path | 880x560 | offline-deterministic (headless) | N/A (96 logical) | true (2 processes) | `5eeccbc0f83c132cdb9179a410e99a4f9f27e9f58e2a3feafddf7c0cd22b35bf` | `05c50804dbf021c447d7e1be2e62267f5f0d25eb843c3e6603489d55a6f2db18` |
| focus | 880x560 | interactive (real window) | 96 | true (2 captures) | N/A | `5b919a72dd70dad9d018bc4662c7c9211a30d712967db3f62b3eb0bdb0ff5711` |
| dropdown | 880x560 | interactive (real window) | 96 | true (2 captures) | N/A | `ff491a8f04ccdb04b522892ca2447522d456c79b1badeebf1ac9ef62760e2165` |

All six offline headless PNG SHA-256 values also match the prior real-window `PrintWindow` captures byte-for-byte.

## Visual audit

All eight PNGs were read back and visually inspected at 880x560:
- Legible CJK/Latin typography, correct premultiplied BGRA channel order, no overlap, no accidental clipping.
- `empty` shows disabled button and empty progress track; `ready` enables the primary teal button; `progress` shows 50% fill; `success` shows 100% fill; `error` shows clear failure text; `narrow-long-path` shows both the full path line and ellipsized status.
- `focus` shows a clear 2px focus ring around the primary button.
- `dropdown` shows the open option row (`PNG`); minor polish note: popup row text sits flush against the left border (tracked for M28 U3/layout polish, non-blocking).
