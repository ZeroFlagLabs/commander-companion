# Commander Companion v1.1.1

Usage compatibility update for Windows and Apple Silicon macOS.

- Recognises the current Pro account response when Desktop Commander supplies an unlimited plan but no exact call count. Displays Unlimited and Call count not provided instead of Usage unavailable.
- Supports percentage-only Free responses, using the published 10,000-call allowance if the response does not include a limit. No exact count is inferred from percentage.
- Retains support for legacy exact Free and Pro counts. Missing or invalid usage data remains unavailable rather than fabricating a value.
- No changes to the connection, startup or terminal controls.

Verification: Windows data tests, standalone package check, fresh-profile smoke test, live Pro check and visual fixtures passed. Apple Silicon macOS 38/38 native tests passed before packaging and after extraction, live Pro check passed, visual fixtures rendered and bundle signature verified. Percentage-only Free behaviour is fixture-tested; the live Free account response and percentage semantics remain to be verified after the owner's subscription changes in January 2027. Exact counts are only displayed when provided by Desktop Commander.

Windows is unsigned; macOS is ad-hoc signed and not notarised. Intel Macs are not supported.

## Release asset SHA-256

fb54db4e139390931a392e09ab24b2b115c7eed1b53dd80288bbafd11106abc3  CommanderCompanion.exe
32e54f6b75d6070fbb1fe9e717bd6508a6b7dbc75e465949bb1c50e8da180e73  CommanderCompanion-macOS-arm64.zip
