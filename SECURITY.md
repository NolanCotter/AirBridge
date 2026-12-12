# Security policy

## Supported versions

AirBridge is pre-1.0 software. Security fixes target the latest `main` branch and
the newest tagged `0.1.x` release when one exists.

## Reporting a vulnerability

Use the **Report a vulnerability** option in the GitHub Security tab for
`NolanCotter/AirBridge`. Do not open a public issue for an unpatched vulnerability.
Include affected versions, impact, reproduction steps, and a minimal sanitized
proof of concept. Never send real device addresses, credentials, tokens, or
private AirPlay/Bluetooth captures unless a secure exchange is arranged.

## Threat model

AirBridge assumes the Linux account and desktop session are trusted, the local
network may contain untrusted peers, and nearby Bluetooth devices may attempt to
discover or pair while control mode is active. AirBridge is intended only for
iPhones the user owns or is authorized to control.

AirBridge does not attempt to bypass iOS authentication, unlock a protected
device, complete Face ID, or expose an unauthenticated remote-control server.

## Bluetooth pairing

- Advertising begins only when the user starts control mode.
- Advertising and registered GATT services are removed on normal shutdown.
- HID report characteristics retain encrypted read/write flags where supported.
- Input reports are ignored until iOS subscribes to the corresponding report.
- The Bluetooth adapter must already be powered; AirBridge does not silently
  power it on or permanently change unrelated configuration.
- Pairable/discoverable state is restored when control mode exits.

A nearby device may see **AirBridge Input** while pairing mode is active. Start
control only when needed, verify the intended iPhone, and stop it afterward.

## Local socket

The control process uses a Unix socket, never a TCP control port. Its parent
runtime directory is mode `0700`, the socket is mode `0600`, and accepted peers
must report the same Linux UID through `SO_PEERCRED`. Stale sockets are removed
at startup and shutdown. Compromise of the same Linux user account remains out
of scope because that account can already interact with the desktop session.

## Network exposure

UxPlay must listen on LAN-facing AirPlay and mDNS ports. AirBridge defaults to
UDP 5353 and TCP/UDP 7000–7002 so host policy can be explicit. The installer does
not change firewall rules unless `--configure-firewall` is supplied. Embedded
RTP is sent only to `127.0.0.1`.

See the upstream UxPlay project for vulnerabilities in AirPlay protocol handling;
AirBridge does not reimplement that protocol.
