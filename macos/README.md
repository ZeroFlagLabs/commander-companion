# Commander Companion for macOS

Native Apple Silicon edition of Commander Companion. Requires macOS 14 or later and Xcode command-line tools to build. Tested on Apple Silicon macOS 27.0.1.

## Build and package

From the repository root:

```sh
COMMANDER_BUILD_DIR="$HOME/Library/Caches/ZeroFlagLabs/CommanderCompanionBuild" /bin/sh macos/build.sh
```

The build compiles the Swift/AppKit/WebKit application and native PTY helper, runs the self-tests, signs the application ad hoc and verifies the bundle. The output is `Commander Companion.app` inside the selected build directory. Package using `ditto -c -k --sequesterRsrc --keepParent` and verify the signature after extracting the ZIP. No paid developer membership is required for the local build; this edition is not notarised.

## Architecture

- `main.swift`: native windows, menu bar, usage presentation, update checks and diagnostics.
- `Usage.swift`: dedicated official website session and validated account usage parsing.
- `Agent.swift`: remote process discovery, user LaunchAgent controls and terminal input/output.
- `agent.sh`: invokes the official agent, avoiding duplicate sessions.
- `pty.c`: native pseudo-terminal bridge with private FIFO and bounded logging.
- `Info.plist`: bundle metadata and minimum OS.
- `build.sh`: native build and signature verification.

The agent runs independently of the interface. Enable startup only in a permanent application location. It starts after user login, not before macOS authentication. Existing external agent sessions are recognised; their original console stays external. Managed terminal output is plain text, not a full ANSI emulator.

## Verification

Run the bundled executable with `--self-test` for process-matching, account parsing and version checks. Developer diagnostics include `--check-agent`, `--visual-test`, `--control-test`, `--window-test` and `--check-usage`. Visual tests use fixture counts; they do not record personal usage. The visual test creates images in the user's local cache. Do not publish private account diagnostics or terminal logs.

The first stable macOS release was tested on an M-series Mac with the Windows edition online simultaneously. The user approved the interface and confirmed live usage, terminal and connection controls. Login configuration and an isolated LaunchAgent were tested, but a full logout/login or reboot acceptance test was not performed. Downloaded Gatekeeper behaviour was not tested on a separate clean Mac. The application is ad-hoc signed, not notarised.
