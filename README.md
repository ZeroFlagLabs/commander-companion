# Commander Companion

**Keep your Desktop Commander Remote connection and monthly tool-call usage in view.**

A small, independent Windows and macOS launcher and usage monitor by **ZeroFlagLabs**. Connect or disconnect your device, view the terminal, and see the monthly tool-call usage supplied by your account. Not affiliated with or endorsed by [Desktop Commander](https://desktopcommander.app/).

## Download and run

Download the appropriate asset from the [latest release](https://github.com/ZeroFlagLabs/commander-companion/releases/latest).

| Platform | Download | Requirements |
| --- | --- | --- |
| Windows | [CommanderCompanion.exe](https://github.com/ZeroFlagLabs/commander-companion/releases/latest/download/CommanderCompanion.exe) | Windows 11, .NET Framework and Evergreen WebView2 Runtime |
| macOS | [CommanderCompanion-macOS-arm64.zip](https://github.com/ZeroFlagLabs/commander-companion/releases/latest/download/CommanderCompanion-macOS-arm64.zip) | Apple Silicon (M-series), macOS 14 or later |

Tested on Windows 11 x64 and Apple Silicon macOS 27.0.1. Other Windows architectures and older supported macOS versions have not been hardware-tested. Both editions require internet access and your own Desktop Commander account.

**Windows:** Save the single EXE somewhere permanent and run it. No installer or additional files are required. The EXE is unsigned; Windows may display a security prompt. The connection controls remain available if WebView2 is missing, but live account usage requires it.

**macOS:** Extract the ZIP, move **Commander Companion.app** to Applications (or your user Applications folder), and open it. The native ARM64 application is ad-hoc signed, not Apple-notarised. macOS may initially block it. If you have verified the download and trust the developer, use System Settings > Privacy & Security > Open Anyway after attempting to open it. Do not disable Gatekeeper globally. Intel Macs are not supported by this release.

Check the downloaded file against **SHA256SUMS.txt** on the release page. Checksums establish file integrity, not publisher identity. GitHub's automatic source-code archives are for developers.

## Live monthly usage

- **Free:** exact counts when supplied; otherwise the reported usage percentage, progress bar, allowance and reset date. Percentage-only responses are never converted into exact counts.
- **Pro:** **Unlimited**, with the number of calls this month when supplied; otherwise the card indicates that the count is not provided.
- Updated timestamp and immediate refresh control.
- Explicit signed-out, loading and unavailable states; no fabricated account counts.
- **Sign in** opens the vendor's official account page in a dedicated browser window. **View usage** opens the usage page in your default browser.

### Windows

<img src="docs/images/free.png" alt="Windows Free usage" width="460">
<img src="docs/images/pro.png" alt="Windows Pro usage" width="460">

[Windows percentage-only Free example](docs/images/free-percent.png)

### macOS

<img src="docs/images/macos-free.png" alt="macOS Free usage" width="460">
<img src="docs/images/macos-pro.png" alt="macOS Pro usage" width="460">

[macOS percentage-only Free example](docs/images/macos-free-percent.png)

Screenshots use illustrative account figures. This utility does not change your subscription or grant additional calls.

Usage refreshes on startup and approximately every five minutes while the window is open. Signed-out/unavailable states retry about once a minute while open. Usage checks do not start, stop or reconnect the device agent.

## Getting connected

Use the official Desktop Commander connector in your chosen AI application and authorise it with the account that owns your paired device. See the [vendor setup guide](https://desktopcommander.app/help/getting-started/what-is-desktop-commander).

1. Open Commander Companion. It recognises an existing remote agent and otherwise stays disconnected.
2. Click **Connect** to invoke the official vendor setup or start the vendor agent. Node.js may be required. Follow the vendor's instructions.
3. Use **Open terminal** to see setup progress and enter responses. The input box sends a line to the managed console.
4. Sign into the usage panel separately with your Desktop Commander account.

Closing the application or terminal leaves the remote agent running. **Disconnect** stops the identified remote agent. The running status indicates a local agent process, not independent proof of network connectivity.

### Platform-specific behaviour

- **Windows:** The native console viewer preserves colours and Unicode block lettering. Existing external agents are recognised. Enable **Start with Windows** to connect automatically at user sign-in and start minimised. If you move the EXE, untick and re-tick the option to update its path.
- **macOS:** The native menu bar and Dock provide window and connection controls. The managed agent uses a user LaunchAgent and a private pseudo-terminal; the embedded viewer displays plain text with terminal escape sequences removed. Existing externally launched agents remain in their original terminal. Enable **Start with macOS** to launch the agent and minimised interface at user login. Automatic restart is configured for unsuccessful agent exits. If you move the application, untick and re-tick the option. macOS may require permission for specific protected folders or Apple services. This utility does not automatically grant those permissions.

Both platforms can connect under the same Desktop Commander account, subject to the vendor's account and device limits.

## About and updates

The information icon opens version details, credits, project and licence links, and manual update checks. **Check for updates at launch** is optional and enabled initially. Checks read the public `updates/latest.json` manifest; updates are not automatically downloaded or installed. **Open GitHub release** opens the latest release page.

<img src="docs/images/about.png" alt="Windows About window" width="440">
<img src="docs/images/macos-about.png" alt="macOS About window" width="440">

## Privacy and local files

The vendor's website controls authentication and cookies. The utility does not read passwords, reuse agent tokens, copy normal browser cookies or send credentials to GitHub. Its embedded browser has a separate persistent account session. Account usage relies on the official site's authenticated endpoint, not a guaranteed stable public billing API. Vendor changes may temporarily make the usage panel unavailable without affecting the remote agent.

- Windows: embedded support files are verified and extracted to `%LOCALAPPDATA%\ZeroFlagLabs\CommanderCompanion\Runtime`. The dedicated WebView2 profile remains under `%LOCALAPPDATA%\ZeroFlagLabs\RemoteDesktopCommanderLauncher\AccountBrowser` for compatibility.
- macOS: WebKit stores the dedicated browser session locally; the agent runner, private FIFO and bounded terminal logs are in `~/Library/Application Support/ZeroFlagLabs/CommanderCompanion`. Startup definitions are in `~/Library/LaunchAgents`. These are user-level files, not a system-wide daemon.

No personal account profiles, logs or credentials are included in the published source or packages.

## Build from source

Windows: run `build.cmd` using the Windows .NET Framework C# compiler. This runs tests, embeds support files and builds `bin/CommanderCompanion.exe`.

macOS: on Apple Silicon with the Xcode command-line tools installed, run `/bin/sh macos/build.sh`. The app is built into the local cache by default. Set `COMMANDER_BUILD_DIR` to choose an output directory. See [macOS build notes](macos/README.md).

`build.cmd -VerifyHashes` verifies the source manifest on Windows. The separately downloadable release checksums cover the final binaries. See [development and verification notes](docs/DEVELOPMENT.md) for testing and release procedure.

## Licence and credits

Original application code is [MIT licensed](LICENSE), copyright 2026 ZeroFlagLabs. [Artwork provenance](resources/BRANDING.md) is included. No Desktop Commander logo is used.

Windows bundles the WebView2 SDK and its Microsoft licence/notices. macOS uses native AppKit and WebKit rather than WebView2. See [third-party notices](THIRD_PARTY_NOTICES.md). The official Desktop Commander agent and service remain independently supplied by their respective owners.
