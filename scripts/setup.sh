#!/usr/bin/env bash
# Idempotent user-local installer for AirBridge on Arch Linux.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
readonly ROOT_DIR
readonly APP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/airbridge"
readonly BIN_DIR="$HOME/.local/bin"
readonly DESKTOP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
readonly ICON_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps"
readonly SYSTEMD_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
readonly BLUEZ_PERIPHERAL_WHEEL="bluez_peripheral-0.2.0a5-py3-none-any.whl"
readonly BLUEZ_PERIPHERAL_URL="https://files.pythonhosted.org/packages/00/c3/be30e1f8ac9c9664024443fff8493e07850c4ea7a07f6d2a7410adc3a196/$BLUEZ_PERIPHERAL_WHEEL"
readonly BLUEZ_PERIPHERAL_SHA256="385a2e83aa212de0a8f9d2ae9db89cb648a4286d81bb11c62146e56c8edf31f7"

DRY_RUN=0
UNINSTALL=0
CONFIGURE_FIREWALL=0
ENABLE_SERVICES=0

usage() {
    cat <<'EOF'
Usage: ./scripts/setup.sh [options]

  --dry-run             explain every proposed change without applying it
  --uninstall           remove only files installed by AirBridge
  --configure-firewall  explicitly add AirBridge rules to active UFW/firewalld
  --enable-services     explicitly enable required Bluetooth/Avahi services
  -h, --help            show this help

By default the installer does not modify firewall rules or enable system
services. User configuration and logs are preserved during uninstall.
EOF
}

while (($#)); do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --uninstall) UNINSTALL=1 ;;
        --configure-firewall) CONFIGURE_FIREWALL=1 ;;
        --enable-services) ENABLE_SERVICES=1 ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

note() { printf '\n==> %s\n' "$*"; }
ok() { printf '    [ok] %s\n' "$*"; }
warn() { printf '    [!!] %s\n' "$*" >&2; }
run() {
    if ((DRY_RUN)); then
        printf '    + '; printf '%q ' "$@"; printf '\n'
    else
        "$@"
    fi
}

if [[ ! -f /etc/arch-release ]] || ! command -v pacman >/dev/null; then
    printf 'AirBridge setup currently supports Arch Linux and pacman-compatible derivatives.\n' >&2
    exit 1
fi

remove_user_files() {
    note 'Removing AirBridge user-local integration'
    run rm -rf -- "$APP_DIR"
    run rm -f -- \
        "$BIN_DIR/airbridge" "$BIN_DIR/airbridge-control" \
        "$BIN_DIR/airbridge-doctor" "$BIN_DIR/airbridge-ui" \
        "$DESKTOP_DIR/io.github.NolanCotter.AirBridge.desktop" \
        "$DESKTOP_DIR/io.github.NolanCotter.AirBridge.Control.desktop" \
        "$DESKTOP_DIR/io.github.NolanCotter.AirBridge.Diagnostics.desktop" \
        "$ICON_DIR/airbridge.svg" "$SYSTEMD_DIR/airbridge.service"
    if command -v systemctl >/dev/null; then run systemctl --user daemon-reload || true; fi
    if command -v update-desktop-database >/dev/null; then
        run update-desktop-database "$DESKTOP_DIR" || true
    fi
    ok 'Removed installed application files. Configuration, logs, UxPlay, and Bluetooth pairings were preserved.'
}

if ((UNINSTALL)); then
    remove_user_files
    warn 'Firewall rules are not removed automatically; they may have been created outside AirBridge.'
    exit 0
fi

install_uxplay() {
    if command -v uxplay >/dev/null; then
        ok "UxPlay is already installed at $(command -v uxplay)."
        return
    fi
    note 'Installing UxPlay'
    if pacman -Si uxplay >/dev/null 2>&1; then
        run sudo pacman -S --needed uxplay
    elif command -v paru >/dev/null; then
        run paru -S --needed uxplay
    elif command -v yay >/dev/null; then
        run yay -S --needed uxplay
    else
        printf 'UxPlay is unavailable from configured repositories and no paru/yay helper was found.\n' >&2
        printf 'Install UxPlay first, then rerun this installer.\n' >&2
        exit 1
    fi
}

install_uxplay

note 'Installing native runtime dependencies'
run sudo pacman -S --needed \
    python python-gobject gtk4 gst-plugin-gtk4 \
    gst-plugins-base gst-plugins-good gst-plugins-bad gst-libav \
    iproute2 bluez bluez-utils python-dbus-fast curl

if ((ENABLE_SERVICES)); then
    note 'Enabling explicitly requested system services'
    run sudo systemctl enable --now bluetooth.service
else
    if ! systemctl is-active --quiet bluetooth.service 2>/dev/null; then
        warn 'Bluetooth is inactive. Control mode needs: sudo systemctl enable --now bluetooth.service'
    fi
fi

needs_avahi=0
if command -v uxplay >/dev/null; then
    uxplay_libs="$(ldd "$(command -v uxplay)" 2>/dev/null || true)"
    if grep -Eq 'libdns_sd|libavahi-compat-libdns_sd' <<< "$uxplay_libs"; then
        needs_avahi=1
    fi
fi
if ((needs_avahi)); then
    note 'UxPlay uses external DNS-SD and therefore needs Avahi'
    run sudo pacman -S --needed avahi
    if ((ENABLE_SERVICES)); then
        run sudo systemctl enable --now avahi-daemon.service
    elif ! systemctl is-active --quiet avahi-daemon.service 2>/dev/null; then
        warn 'Avahi is required but inactive. Enable it with: sudo systemctl enable --now avahi-daemon.service'
    fi
else
    ok 'UxPlay uses its built-in mDNS responder; Avahi is not required.'
fi

note 'Firewall review'
printf '    AirBridge receives mDNS on UDP 5353 and AirPlay on TCP/UDP 7000-7002.\n'
printf '    No firewall change is made unless --configure-firewall is supplied.\n'
if ((CONFIGURE_FIREWALL)); then
    if command -v firewall-cmd >/dev/null && systemctl is-active --quiet firewalld.service; then
        run sudo firewall-cmd --permanent --new-service=airbridge || true
        run sudo firewall-cmd --permanent --service=airbridge --set-description='AirBridge AirPlay receiver'
        run sudo firewall-cmd --permanent --service=airbridge --add-port=5353/udp
        run sudo firewall-cmd --permanent --service=airbridge --add-port=7000-7002/tcp
        run sudo firewall-cmd --permanent --service=airbridge --add-port=7000-7002/udp
        run sudo firewall-cmd --permanent --add-service=airbridge
        run sudo firewall-cmd --reload
    elif command -v ufw >/dev/null && grep -q '^Status: active' <<< "$(sudo ufw status 2>/dev/null || true)"; then
        run sudo ufw allow 5353/udp comment AirBridge-mDNS
        run sudo ufw allow 7000:7002/tcp comment AirBridge
        run sudo ufw allow 7000:7002/udp comment AirBridge
    else
        warn 'No active supported firewall was detected; no rules were changed.'
    fi
fi

note 'Installing AirBridge for the current user'
run install -d "$APP_DIR" "$APP_DIR/scripts" "$BIN_DIR" "$DESKTOP_DIR" "$ICON_DIR" "$SYSTEMD_DIR"
if ((DRY_RUN)); then
    printf '    + replace %q with the repository airbridge package and launcher scripts\n' "$APP_DIR"
else
    rm -rf -- "$APP_DIR/airbridge" "$APP_DIR/scripts"
    cp -a -- "$ROOT_DIR/airbridge" "$APP_DIR/airbridge"
    cp -a -- "$ROOT_DIR/scripts" "$APP_DIR/scripts"
    rm -rf -- "$APP_DIR/airbridge/__pycache__"
fi
run ln -sfn "$APP_DIR/scripts/airbridge.sh" "$BIN_DIR/airbridge"
run ln -sfn "$APP_DIR/scripts/control.sh" "$BIN_DIR/airbridge-control"
run ln -sfn "$APP_DIR/scripts/doctor.sh" "$BIN_DIR/airbridge-doctor"
run ln -sfn "$APP_DIR/scripts/ui.sh" "$BIN_DIR/airbridge-ui"
run install -m 0644 "$ROOT_DIR/packaging/xdg/io.github.NolanCotter.AirBridge.desktop" "$DESKTOP_DIR/io.github.NolanCotter.AirBridge.desktop"
run install -m 0644 "$ROOT_DIR/packaging/xdg/io.github.NolanCotter.AirBridge.Control.desktop" "$DESKTOP_DIR/io.github.NolanCotter.AirBridge.Control.desktop"
run install -m 0644 "$ROOT_DIR/packaging/xdg/io.github.NolanCotter.AirBridge.Diagnostics.desktop" "$DESKTOP_DIR/io.github.NolanCotter.AirBridge.Diagnostics.desktop"
run install -m 0644 "$ROOT_DIR/assets/airbridge.svg" "$ICON_DIR/airbridge.svg"
run install -m 0644 "$ROOT_DIR/packaging/systemd/airbridge.service" "$SYSTEMD_DIR/airbridge.service"

note 'Installing checksum-verified private Bluetooth helper'
if ((DRY_RUN)); then
    printf '    + download %s\n' "$BLUEZ_PERIPHERAL_URL"
    printf '    + verify SHA-256 %s\n' "$BLUEZ_PERIPHERAL_SHA256"
    printf '    + extract into %q\n' "$APP_DIR/vendor"
else
    wheel_file="$(mktemp --suffix=.whl)"
    trap 'rm -f -- "$wheel_file"' EXIT
    curl --fail --location --silent --show-error "$BLUEZ_PERIPHERAL_URL" --output "$wheel_file"
    printf '%s  %s\n' "$BLUEZ_PERIPHERAL_SHA256" "$wheel_file" | sha256sum --check --status || {
        printf 'Bluetooth helper SHA-256 verification failed.\n' >&2
        exit 1
    }
    rm -rf -- "$APP_DIR/vendor"
    install -d "$APP_DIR/vendor"
    python -m zipfile -e "$wheel_file" "$APP_DIR/vendor"
    rm -rf -- "$APP_DIR/vendor/tests"
    rm -f -- "$wheel_file"
    trap - EXIT
fi

if command -v systemctl >/dev/null; then run systemctl --user daemon-reload; fi
if command -v update-desktop-database >/dev/null; then run update-desktop-database "$DESKTOP_DIR"; fi

note 'Verification'
if ((DRY_RUN)); then
    printf '    + %q self-test\n' "$BIN_DIR/airbridge"
    printf '    + %q --self-test\n' "$BIN_DIR/airbridge-control"
else
    "$BIN_DIR/airbridge" self-test
    "$BIN_DIR/airbridge-control" --self-test
fi
ok 'AirBridge is installed.'
printf '\nRun “airbridge-doctor”, then launch AirBridge from the application menu or run “airbridge-control --start”.\n'
