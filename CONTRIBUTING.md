# Contributing to AirBridge

## Development setup

On Arch Linux, install the native and test dependencies:

```bash
sudo pacman -S --needed uxplay python python-pytest python-build python-wheel \
  python-gobject gtk4 gst-plugin-gtk4 gst-plugins-base gst-plugins-good \
  gst-plugins-bad gst-libav bluez bluez-utils python-dbus-fast iproute2
```

Run from the repository root so the local `airbridge` package is imported.
Do not install GTK, GStreamer, BlueZ, or UxPlay through pip.

## Code style

- Target Python 3.11 or newer and use type hints where they improve interfaces.
- Prefer `pathlib`, explicit subprocess argument lists, and narrowly scoped exceptions.
- Keep AirPlay, GStreamer, Bluetooth, and local IPC failures independently diagnosable.
- Preserve Wayland/X11 distinctions and avoid code that requires root at runtime.
- Keep the GTK interface keyboard-accessible and usable at smaller window sizes.

## Test commands

```bash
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
git diff --check
```

## Hardware testing

Automated tests must remain headless and hardware-independent. Real iPhone tests
belong in the optional checklist at `tests/LIVE_TEST_CHECKLIST.md`. Compatibility
reports should include distribution, kernel, desktop/compositor, UxPlay version,
GPU/decoder path, iOS version, and Bluetooth adapter model when relevant.

Never include personal Bluetooth addresses, device identifiers, LAN addresses,
credentials, authentication tokens, private logs, or unredacted packet captures
in commits or issues. Reduce logs to the smallest sanitized excerpt needed.

## Pull requests

Keep changes focused, explain user-visible behavior and security impact, and add
headless regression coverage. Do not claim compatibility that was not tested on
real hardware; describe it as expected or unverified instead.
