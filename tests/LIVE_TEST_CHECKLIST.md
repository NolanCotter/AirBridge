# Optional hardware test checklist

These checks are intentionally excluded from CI because they require an Arch
desktop, Bluetooth peripheral support, UxPlay, and an owned iPhone.

- Run `airbridge-doctor` with no active receiver and resolve all failures.
- Start the embedded mirror and confirm AirBridge appears in Screen Mirroring.
- Pair **AirBridge Input** only while control mode is explicitly running.
- Confirm the video surface maps all four corners correctly in portrait and landscape.
- Confirm click, drag, vertical scroll, horizontal paging, and direct keyboard input.
- In AssistiveTouch button customization, map absolute-pointer Button 2 to Home,
  Button 3 to App Switcher, and Button 4 to Spotlight; test each toolbar action.
- Exit control mode and confirm advertising, UxPlay, GStreamer, and the private
  Unix socket all stop without stale processes or runtime files.
