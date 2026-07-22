# AirBridge

Mirror and control an iPhone from Linux using AirPlay and Bluetooth
AssistiveTouch.

AirBridge combines native [UxPlay](https://github.com/FDH2/UxPlay) video with a
GTK 4 desktop interface and an encrypted BLE HID mouse/keyboard. It does **not**
implement or clone Apple’s authenticated macOS iPhone Mirroring protocol.
Control uses the Bluetooth pointer and keyboard interface that iOS officially
supports through AssistiveTouch.

> **Screenshot/demo placeholder:** a recorded walkthrough and distribution-safe
> screenshot will be added after the first tagged release. The current control
> window uses a dark phone canvas, persistent Home/App Switcher/Spotlight
> toolbar, live connection status, and a scrollable input sidebar.

## Features

- Native Linux UxPlay receiver with fixed, firewall-friendly ports.
- GTK 4 receiver settings and a combined **Mirror & Control** window.
- Embedded low-latency H.264 video through loopback RTP and GStreamer.
- Direct absolute pointing on the mirrored screen with correct letterbox scaling.
- Relative touchpad, click, drag lock, vertical scrolling, and horizontal paging.
- Direct hardware-keyboard typing plus a persistent text proxy.
- Select All, Copy, Paste, Backspace, Return, and arrow-key forwarding.
- Prominent Home, App Switcher, and Spotlight AssistiveTouch button mappings.
- Pointer overlay that remains visible in a window capture.
- Arch installer, diagnostics, XDG launchers, systemd user service, and PKGBUILD.
- Headless tests that require no display, Bluetooth adapter, UxPlay process, or iPhone.

## Architecture

```text
iPhone video
    ↓ AirPlay
UxPlay
    ↓ loopback RTP/H.264
GStreamer
    ↓
GTK 4 window

Linux mouse and keyboard
    ↓ BLE HID-over-GATT
iOS AssistiveTouch
```

AirPlay and control remain independently diagnosable. UxPlay owns discovery,
pairing, FairPlay handling, and the AirPlay receiver protocol. AirBridge embeds
UxPlay’s decrypted H.264 output locally; it never exposes that loopback RTP
stream on the LAN. The BLE service is advertised only while control mode is
running.

## Supported environments

- Arch Linux and pacman-compatible Arch derivatives.
- Wayland or X11 for embedded mirroring and control.
- X11 only for the optional decorative frame around a separate UxPlay window.
- UxPlay 1.73 or newer.
- BlueZ with a Bluetooth LE adapter capable of peripheral advertising for control.
- An iPhone on the same local broadcast domain as the Linux host.

Other Linux distributions can run the Python package when equivalent native
dependencies are installed, but the automated installer and PKGBUILD currently
target Arch.

## Installation

Clone the repository and preview every installer action:

```bash
git clone https://github.com/NolanCotter/AirBridge.git
cd AirBridge
./scripts/setup.sh --dry-run
./scripts/setup.sh
```

The default setup installs required Arch packages and user-local AirBridge
files. It does **not** change firewall rules or enable system services unless
you explicitly request those actions:

```bash
./scripts/setup.sh --configure-firewall
./scripts/setup.sh --enable-services
```

Uninstall removes only files installed by AirBridge and preserves configuration,
logs, UxPlay, and Bluetooth pairings:

```bash
./scripts/setup.sh --uninstall
```

## Arch Linux installation

The local installer prefers an already-installed UxPlay, then a configured
binary repository, then `paru` or `yay`. Native GTK, GStreamer, BlueZ, and UxPlay
dependencies come from system packages; they are never installed from PyPI.

For a tracked system package, copy `packaging/arch/PKGBUILD` into an empty build
directory and run:

```bash
makepkg -si
```

The `airbridge-git` package installs only to package-managed system paths. It
does not write into a user’s home directory.

## Manual installation and source use

Install native dependencies first:

```bash
sudo pacman -S --needed uxplay python python-gobject gtk4 gst-plugin-gtk4 \
  gst-plugins-base gst-plugins-good gst-plugins-bad gst-libav \
  bluez bluez-utils python-dbus-fast iproute2
```

Run directly from a checkout:

```bash
./scripts/start.sh --dry-run
./scripts/doctor.sh
./scripts/control.sh --start
```

Build the pure Python distribution without attempting to bundle native libraries:

```bash
sudo pacman -S --needed python-build python-installer python-wheel
python -m build --no-isolation
```

Control mode additionally needs `bluez-peripheral` 0.2.0a5. The local installer
downloads its wheel from PyPI, verifies SHA-256
`385a2e83aa212de0a8f9d2ae9db89cb648a4286d81bb11c62146e56c8edf31f7`,
and extracts it into AirBridge’s private data directory. The Arch package uses
the same pinned artifact and checksum at build time.

## Usage

```bash
airbridge start                         # separate UxPlay receiver
airbridge start --name "Demo iPhone"   # custom Screen Mirroring name
airbridge start --sync                  # prioritize A/V sync
airbridge start --software-decode
airbridge start --dry-run               # print exact UxPlay argv
airbridge-doctor
airbridge-control --start               # embedded mirror and control
airbridge-ui                            # receiver settings window
```

In the combined window, select **AirBridge** from iPhone Control Center → Screen
Mirroring. Click the embedded phone screen to point, click, or focus direct
keyboard input. The right sidebar provides a relative touchpad and editing tools.

## iPhone pairing

1. Start `airbridge-control` or use `--start` to start video and Bluetooth together.
2. On the iPhone, open **Settings → Accessibility → Touch → AssistiveTouch**.
3. Turn on AssistiveTouch.
4. Open **Devices → Bluetooth Devices** and pair **AirBridge Input**.
5. If the phone was paired to an older descriptor, forget AirBridge Input and
   pair it again.

AirBridge advertises the HID service only while control mode runs and restores
the adapter’s prior pairable/discoverable state when it exits.

## AssistiveTouch and system button mapping

Apple requires third-party pointer buttons to be assigned on the iPhone once:

1. Open **AssistiveTouch → Devices → AirBridge Input**.
2. Choose **Customize Additional Buttons** (or select the detected button).
3. When iOS asks for a button, click **Home** in AirBridge and assign **Home**.
4. Repeat for **App Switcher** and **Spotlight**.

AirBridge sends these as Buttons 2, 3, and 4 on the same eight-button absolute
pointer collection used by the mirrored screen. This avoids the older design’s
second-pointer ambiguity. The mapping itself cannot be set remotely: iOS keeps
that consent on the phone. Apple documents pointer pairing and button assignment
in its [AssistiveTouch pointer guide](https://support.apple.com/en-mide/111775).

Full Keyboard Access is separate from AssistiveTouch and may reserve keys such
as Space. AirBridge includes a Shift-Space compatibility path, but keeping Full
Keyboard Access off gives the least surprising typing behavior.

## Wayland and X11

Embedded mirroring, direct pointing, keyboard input, and the capture-visible
cursor work on both Wayland and X11. The optional `airbridge.frame` helper is
X11-only because Wayland intentionally prevents one client from locating and
positioning itself around another client’s window. This does not affect the
combined Mirror & Control window.

## Security and privacy

- AirPlay receiver ports are LAN-facing because the iPhone must reach UxPlay.
- Embedded RTP is bound to `127.0.0.1` and is not exposed to the network.
- Control uses BLE pairing and encrypted HID characteristics where BlueZ/iOS support them.
- The BLE service starts and advertises only after explicit control-mode activation.
- HID reports are ignored until the iPhone subscribes to the matching characteristic.
- The control IPC endpoint is a Unix socket inside a mode-`0700` runtime directory,
  the socket is mode `0600`, and Linux peer credentials must match the current user.
- No TCP/UDP control API exists.
- Keyboard input is captured only while the mirrored video has focus or through
  the explicit text field/buttons.
- Normal application use does not require root. Setup needs elevation only for
  system packages and explicitly requested system configuration.

Use AirBridge only with devices you own or are authorized to control. See
[`SECURITY.md`](SECURITY.md) for the threat model and reporting process.

## Known limitations

- An unlocked iPhone is generally required.
- Face ID cannot be remotely completed.
- Protected lock-screen input is unavailable.
- True multitouch gestures are unavailable.
- Camera and microphone integration are unavailable.
- Universal clipboard integration is not currently available.
- Some system actions require one-time AssistiveTouch button mapping.
- Embedded mode deliberately requests 1080p H.264; the separate receiver can
  retain UxPlay’s H.265/4K capabilities.
- Latency depends on Wi-Fi, Bluetooth, the compositor, and decoding performance.
- This is not Apple’s authenticated macOS iPhone Mirroring protocol.

## Troubleshooting

Start with:

```bash
airbridge-doctor
```

Common issues:

- **AirBridge is absent from Screen Mirroring:** verify the same subnet, mDNS,
  UDP 5353, and that no competing receiver is running.
- **Video connects but is blank:** verify H.264 parser/decoder plugins and
  `gtk4paintablesink`; try `--software-decode` for the separate receiver.
- **Control does not pair:** confirm `bluetooth.service` is active and the adapter
  supports LE peripheral mode.
- **Pointer works but Home does not:** forget/re-pair older builds, then remap
  Button 2 under AssistiveTouch device customization.
- **Spaces activate UI elements:** disable iOS Full Keyboard Access while typing.
- **Frame unavailable:** use X11 or the embedded Mirror & Control window.

Logs live under `${XDG_STATE_HOME:-~/.local/state}/airbridge/`; settings live
under `${XDG_CONFIG_HOME:-~/.config}/airbridge/`; runtime sockets live below
`${XDG_RUNTIME_DIR}/airbridge/` when available.

## Development and testing

```bash
sudo pacman -S --needed python-pytest python-build python-wheel
python -m pytest -q
python -m py_compile airbridge/*.py tests/*.py
ruff check airbridge tests
ruff format --check airbridge tests
python -m airbridge.cli self-test
python -m airbridge.ui --self-test
python -m airbridge.frame --self-test
python -m airbridge.control --self-test
bash -n scripts/*.sh packaging/arch/PKGBUILD
shellcheck scripts/*.sh
python -m build --no-isolation
```

No automated test requires a display, iPhone, Bluetooth hardware, root, or a
running UxPlay instance. Real-device coverage is documented in
[`tests/LIVE_TEST_CHECKLIST.md`](tests/LIVE_TEST_CHECKLIST.md).

## Packaging

- `pyproject.toml` defines the Python package and console scripts.
- `packaging/arch/PKGBUILD` builds `airbridge-git` in system paths.
- `packaging/xdg/` provides application launchers.
- `packaging/systemd/airbridge.service` provides an optional user receiver.
- `scripts/setup.sh` provides an auditable user-local Arch installation.
- Tags matching `v*` build source/install bundles and checksums; releases are
  never created from ordinary branch pushes.

## Attribution and upstream relationship

AirBridge began as the Linux work developed against Grega Bulog’s MIT-licensed
[AirPlayPC](https://github.com/gbulog/pcairplay) project and submitted as
[`gbulog/pcairplay#1`](https://github.com/gbulog/pcairplay/pull/1). That PR may
still be merged upstream; AirBridge is the independently maintained Linux-first
distribution. Nolan Cotter developed the Linux port and AssistiveTouch control.

UxPlay is an independent dependency and implements the AirPlay receiver. AirBridge
does not claim authorship of AirPlayPC, UxPlay, GTK, GStreamer, BlueZ, or
bluez-peripheral, and no upstream project or Apple endorses AirBridge. See
[`NOTICE`](NOTICE).

## License

AirBridge preserves the original MIT license notice from AirPlayPC. See
[`LICENSE`](LICENSE) and [`NOTICE`](NOTICE). Dependencies retain their own
copyrights and licenses.
