from __future__ import annotations

import configparser
import subprocess
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def test_installer_and_launchers_have_valid_shell_syntax() -> None:
    scripts = sorted((ROOT / "scripts").glob("*.sh"))
    result = subprocess.run(["bash", "-n", *map(str, scripts)], check=False)
    assert result.returncode == 0


def test_installer_help_requires_no_root_or_arch_host() -> None:
    result = subprocess.run(
        [str(ROOT / "scripts/setup.sh"), "--help"],
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    assert result.returncode == 0
    assert "--dry-run" in result.stdout
    assert "--uninstall" in result.stdout


def test_desktop_entries_reference_installed_commands() -> None:
    expected = {
        "io.github.NolanCotter.AirBridge.desktop": "airbridge-ui",
        "io.github.NolanCotter.AirBridge.Control.desktop": "airbridge-control --start",
        "io.github.NolanCotter.AirBridge.Diagnostics.desktop": "airbridge-doctor",
    }
    for filename, command in expected.items():
        parser = configparser.ConfigParser(interpolation=None)
        parser.optionxform = str
        parser.read(ROOT / "packaging/xdg" / filename, encoding="utf-8")
        entry = parser["Desktop Entry"]
        assert entry["Type"] == "Application"
        assert entry["Exec"] == command
        assert entry["Icon"] == "airbridge"
