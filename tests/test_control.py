from __future__ import annotations

import asyncio

from airbridge.common import ReceiverSettings
from airbridge.control import (
    KEY_CODES,
    REPORT_MAP,
    HidState,
    build_absolute_report,
    build_consumer_report,
    build_embedded_receiver_args,
    build_keyboard_report,
    build_mouse_report,
    encode_character,
    scale_picture_coordinates,
)


class FakeCharacteristic:
    def __init__(self, subscribed: bool = True) -> None:
        self._notify = subscribed
        self.reports: list[bytes] = []

    def changed(self, report: bytes) -> None:
        self.reports.append(report)


def test_keyboard_character_encoding() -> None:
    assert encode_character("a") == (0, KEY_CODES["a"])
    assert encode_character("A") == (2, KEY_CODES["a"])
    assert encode_character(" ") == (2, KEY_CODES[" "])
    assert encode_character("é") is None


def test_shifted_symbols() -> None:
    assert encode_character("!") == (2, KEY_CODES["1"])
    assert encode_character("?") == (2, KEY_CODES["/"])
    assert encode_character("_") == (2, KEY_CODES["-"])


def test_relative_mouse_report_creation() -> None:
    assert build_mouse_report(1, -1, 127, -5, 6) == b"\x01\xff\x7f\xfb\x06"
    assert build_mouse_report(0x80) == b"\x80\x00\x00\x00\x00"


def test_absolute_pointer_report_supports_system_buttons() -> None:
    assert build_absolute_report(1, 0, 32767) == b"\x01\x00\x00\xff\x7f"
    assert build_absolute_report(0x80, 32767, 0) == b"\x80\xff\x7f\x00\x00"
    assert len(REPORT_MAP) == 181


def test_consumer_and_keyboard_reports() -> None:
    assert build_consumer_report(0x029F) == b"\x9f\x02"
    assert build_keyboard_report(2, [4]) == b"\x02\x00\x04\x00\x00\x00\x00\x00"


def test_coordinate_scaling_handles_letterboxing() -> None:
    assert scale_picture_coordinates(50, 50, 100, 100, 100, 200) == (0.5, 0.5)
    assert scale_picture_coordinates(0, 0, 100, 100, 100, 200) == (0.0, 0.0)
    assert scale_picture_coordinates(100, 100, 100, 100, 100, 200) == (1.0, 1.0)
    assert scale_picture_coordinates(1, 1, 0, 100, 100, 200) == (0.5, 0.5)


def test_embedded_receiver_arguments_are_loopback_h264() -> None:
    args, notes = build_embedded_receiver_args(
        ReceiverSettings(), 5010, probe_plugins=False
    )
    assert "-h265" not in args
    assert args[-2:] == [
        "-vrtp",
        "config-interval=1 pt=96 ! udpsink host=127.0.0.1 port=5010 sync=false async=false",
    ]
    assert notes


def test_home_uses_active_absolute_pointer_collection() -> None:
    mouse = FakeCharacteristic()
    keyboard = FakeCharacteristic()
    absolute = FakeCharacteristic()
    state = HidState(mouse, keyboard, absolute)
    asyncio.run(state.click_button(2, absolute=True))
    assert mouse.reports == []
    assert absolute.reports == [
        build_absolute_report(2, 16384, 16384),
        build_absolute_report(0, 16384, 16384),
    ]


def test_unsubscribed_input_is_ignored() -> None:
    mouse = FakeCharacteristic(subscribed=False)
    keyboard = FakeCharacteristic(subscribed=False)
    absolute = FakeCharacteristic(subscribed=False)
    state = HidState(mouse, keyboard, absolute)
    asyncio.run(state.mouse_move(10, 10))
    asyncio.run(state.key(0, KEY_CODES["a"]))
    asyncio.run(state.click_button(2, absolute=True))
    assert mouse.reports == keyboard.reports == absolute.reports == []
