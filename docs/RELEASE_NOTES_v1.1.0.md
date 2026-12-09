# Commander Companion v1.1.0

First cross-platform release.

- Native Apple Silicon macOS application with the familiar usage panel, menu bar/Dock controls, independent background agent, terminal viewer and optional launch at login.
- Windows retains its existing behaviour and layout; the About window's Close button is centred.
- Consistent application version, branding, update checks and documentation.
- Separate Windows EXE and macOS ARM64 ZIP with SHA-256 release checksums.

Tested on Windows 11 x64 and Apple Silicon macOS 27.0.1. Windows standalone package and fresh WebView2 profile checks passed. macOS native tests, extracted bundle signature, usage-state rendering and window controls passed. Live macOS usage and connection controls were confirmed by the owner. Full macOS reboot/login and clean-machine Gatekeeper checks remain unverified. Windows EXE is unsigned; macOS is ad-hoc signed and not notarised. Intel Macs are not supported.
