# Changelog

All notable changes to AirBridge will be documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed

- Refined the dark GTK mirror-and-control interface and system-action feedback.
- Routed AssistiveTouch system buttons through the active eight-button absolute
  pointer collection for more reliable iOS button discovery.

## [0.1.0] - 2026-07-22

### Added

- Standalone Linux-first extraction from the Arch work developed against AirPlayPC.
- UxPlay and embedded GStreamer H.264 mirroring.
- BLE HID-over-GATT AssistiveTouch pointer, keyboard, scrolling, and system actions.
- Arch setup, diagnostics, XDG integration, systemd user service, and PKGBUILD.
- Headless tests, CI validation, release packaging, security guidance, and attribution.

[Unreleased]: https://github.com/NolanCotter/AirBridge/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/NolanCotter/AirBridge/releases/tag/v0.1.0
