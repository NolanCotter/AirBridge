from __future__ import annotations

import json
from dataclasses import replace

import pytest

from airbridge.common import (
    APP_NAME,
    ReceiverSettings,
    build_uxplay_args,
    load_settings,
    resolve_device_name,
    runtime_dir,
    runtime_socket_path,
    save_settings,
)


def test_uxplay_arguments_cover_fixed_ports_and_low_latency() -> None:
    settings = ReceiverSettings(name="Demo", fps=30, resolution="1280x720")
    args, notes = build_uxplay_args(settings, probe_plugins=False)
    assert args[:7] == ["-n", "Demo", "-nh", "-s", "1280x720@60", "-fps", "30"]
    assert args[args.index("-p") + 1] == "7000"
    assert args[args.index("-vsync") : args.index("-vsync") + 2] == ["-vsync", "no"]
    assert "-h265" in args
    assert notes == []


def test_uxplay_arguments_cover_pin_dynamic_ports_and_validation() -> None:
    settings = ReceiverSettings(port=None, pin=True)
    args, _ = build_uxplay_args(settings, pin_code="0042", probe_plugins=False)
    assert "-p" not in args
    assert args[args.index("-pin") : args.index("-pin") + 3] == ["-pin", "0042", "-reg"]
    with pytest.raises(ValueError, match="base port"):
        build_uxplay_args(replace(settings, port=80), probe_plugins=False)
    with pytest.raises(ValueError, match="Resolution"):
        build_uxplay_args(replace(settings, resolution="1080p"), probe_plugins=False)


def test_configuration_round_trip_and_invalid_values(tmp_path) -> None:
    path = tmp_path / "settings.json"
    expected = ReceiverSettings(name="Living Room", port=None, no_audio=True)
    save_settings(expected, path)
    assert load_settings(path) == expected

    path.write_text(
        json.dumps({"name": 42, "fps": True, "port": "7000"}), encoding="utf-8"
    )
    recovered = load_settings(path)
    assert recovered.name == APP_NAME
    assert recovered.fps == 60
    assert recovered.port == 7000


def test_device_name_normalization() -> None:
    assert resolve_device_name("  Demo  ") == ("Demo", True)
    assert resolve_device_name("\0") == (APP_NAME, True)
    with pytest.raises(ValueError, match="cannot start"):
        resolve_device_name("-unsafe")


def test_runtime_socket_is_private_and_xdg_scoped(tmp_path, monkeypatch) -> None:
    monkeypatch.setenv("XDG_RUNTIME_DIR", str(tmp_path))
    directory = runtime_dir()
    socket_path = runtime_socket_path("control.sock")
    assert directory == tmp_path / "airbridge"
    assert socket_path == directory / "control.sock"
    assert directory.stat().st_mode & 0o777 == 0o700
    with pytest.raises(ValueError):
        runtime_socket_path("../escape.sock")
