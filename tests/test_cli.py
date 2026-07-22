from __future__ import annotations

from airbridge.cli import build_parser, settings_from_args
from airbridge.control import build_parser as build_control_parser


def test_cli_argument_parsing() -> None:
    args = build_parser().parse_args([
        "start", "--name", "Demo", "--fps", "30", "--dynamic-ports", "--no-audio"
    ])
    settings = settings_from_args(args)
    assert settings.name == "Demo"
    assert settings.fps == 30
    assert settings.port is None
    assert settings.no_audio


def test_doctor_and_control_argument_parsing() -> None:
    doctor = build_parser().parse_args(["doctor", "--phone-ip", "192.0.2.1"])
    assert doctor.command == "doctor"
    assert doctor.phone_ip == "192.0.2.1"
    control = build_control_parser().parse_args(["--start"])
    assert control.start and not control.server
