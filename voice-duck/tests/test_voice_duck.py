"""Unit tests for voice_duck.

Run: cd ~/Work/voice-duck && /usr/bin/python3 -m unittest discover -s tests -v
"""

from __future__ import annotations

import json
import os
import socket
import sys
import tempfile
import threading
import time
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import voice_duck as vd  # noqa: E402


class FakeMpris:
    """A fake `busctl` for one or more Chrome sessions, with mutable state."""

    def __init__(self, tracks, refuse_pause=()):
        self.tracks = tracks
        self.refuse_pause = set(refuse_pause)
        self.calls: list[list[str]] = []

    def __call__(self, argv, timeout=1.0):
        self.calls.append(list(argv))
        if "list" in argv and "call" not in argv:
            return "".join(f"{name} 1 chrome proto :1.1 user@1000.service - -\n" for name in self.tracks)
        if "call" not in argv:
            return ""
        name = argv[argv.index("call") + 1]
        track = self.tracks.get(name)
        if track is None:
            return ""
        if "GetAll" in argv:
            props = {
                "PlaybackStatus": {"type": "s", "data": track["status"]},
                "CanPause": {"type": "b", "data": track.get("can_pause", True)},
                "CanPlay": {"type": "b", "data": track.get("can_play", True)},
                "Metadata": {"type": "a{sv}", "data": {
                    "mpris:trackid": {"type": "o", "data": track["trackid"]},
                    "xesam:title": {"type": "s", "data": track["title"]},
                }},
            }
            return json.dumps({"type": "a{sv}", "data": [props]})
        method = argv[-1]
        if method == "Pause" and name not in self.refuse_pause:
            track["status"] = "Paused"
        if method == "Play":
            track["status"] = "Playing"
        return ""

    def methods(self, method):
        return [call for call in self.calls if call[-1] == method]


class PhaseTests(unittest.TestCase):
    def test_dictating_phases(self):
        for phase in ("recording", "stopping", "transcribing", "vocabulary", "cleaning", "delivering"):
            self.assertTrue(vd.phase_busy(phase), phase)

    def test_sticky_and_unknown_phases_are_idle(self):
        for phase in ("idle", "cancelled", "failed", None, "", "garbage"):
            self.assertFalse(vd.phase_busy(phase), phase)

    def test_warming_only_extends_an_existing_hold(self):
        self.assertFalse(vd.phase_busy("warming", held=False))
        self.assertTrue(vd.phase_busy("warming", held=True))

    def test_read_phase_talks_to_the_control_socket(self):
        with tempfile.TemporaryDirectory() as tmp:
            sock_path = Path(tmp) / "control.sock"
            server = socket.socket(socket.AF_UNIX)
            server.bind(str(sock_path))
            server.listen(1)

            def serve():
                conn, _ = server.accept()
                with conn:
                    conn.recv(1024)
                    conn.sendall(b'{"version":1,"phase":"recording"}\n')

            thread = threading.Thread(target=serve, daemon=True)
            thread.start()
            self.assertEqual(vd.read_phase(sock_path), "recording")
            thread.join(timeout=2)
            server.close()

    def test_read_phase_without_a_socket_is_none(self):
        self.assertIsNone(vd.read_phase(Path("/nonexistent/control.sock")))


class LockTests(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self._old = os.environ.get("XDG_RUNTIME_DIR")
        os.environ["XDG_RUNTIME_DIR"] = self._tmp.name

    def tearDown(self):
        if self._old is None:
            os.environ.pop("XDG_RUNTIME_DIR", None)
        else:
            os.environ["XDG_RUNTIME_DIR"] = self._old
        self._tmp.cleanup()

    def test_a_shared_hold_makes_the_probe_busy_until_released(self):
        probe = vd.open_lock()
        holder = vd.open_lock()
        self.assertFalse(vd.busy(probe))
        self.assertTrue(vd.hold(holder))
        self.assertTrue(vd.busy(probe))
        vd.release(holder)
        self.assertFalse(vd.busy(probe))
        vd.release(probe)

    def test_two_holders_must_both_release(self):
        probe = vd.open_lock()
        first, second = vd.open_lock(), vd.open_lock()
        vd.hold(first)
        vd.hold(second)
        vd.release(first)
        self.assertTrue(vd.busy(probe))
        vd.release(second)
        self.assertFalse(vd.busy(probe))
        vd.release(probe)


class MprisTests(unittest.TestCase):
    def test_pauses_only_a_playing_pausable_track(self):
        fake = FakeMpris({
            "org.mpris.MediaPlayer2.chromium.instance1": {"status": "Playing", "trackid": "/t/1", "title": "YouTube"},
            "org.mpris.MediaPlayer2.chromium.instance2": {"status": "Paused", "trackid": "/t/2", "title": "Other"},
            "org.mpris.MediaPlayer2.chromium.instance3": {"status": "Playing", "trackid": "/t/3", "title": "No pause",
                                                          "can_pause": False},
        })
        saved = vd.pause_playing(fake, sleep=lambda _s: None)
        self.assertEqual(saved["name"], "org.mpris.MediaPlayer2.chromium.instance1")
        self.assertEqual(saved["trackid"], "/t/1")
        self.assertEqual([call[3] for call in fake.methods("Pause")],
                         ["org.mpris.MediaPlayer2.chromium.instance1"])

    def test_an_unconfirmed_pause_is_not_remembered(self):
        fake = FakeMpris({"org.mpris.MediaPlayer2.chromium.instance1":
                          {"status": "Playing", "trackid": "/t/1", "title": "YouTube"}},
                         refuse_pause={"org.mpris.MediaPlayer2.chromium.instance1"})
        self.assertIsNone(vd.pause_playing(fake, sleep=lambda _s: None))

    def test_resume_only_the_same_paused_track(self):
        fake = FakeMpris({"org.mpris.MediaPlayer2.chromium.instance1":
                          {"status": "Paused", "trackid": "/t/1", "title": "YouTube"}})
        saved = {"name": "org.mpris.MediaPlayer2.chromium.instance1", "trackid": "/t/1", "title": "YouTube"}
        self.assertTrue(vd.resume_item(saved, fake))
        self.assertEqual(len(fake.methods("Play")), 1)

        fake.tracks["org.mpris.MediaPlayer2.chromium.instance1"]["trackid"] = "/t/9"
        fake.tracks["org.mpris.MediaPlayer2.chromium.instance1"]["status"] = "Paused"
        self.assertFalse(vd.resume_item(saved, fake))
        self.assertEqual(len(fake.methods("Play")), 1)

    def test_resume_skips_a_track_that_is_already_playing(self):
        fake = FakeMpris({"org.mpris.MediaPlayer2.chromium.instance1":
                          {"status": "Playing", "trackid": "/t/1", "title": "YouTube"}})
        saved = {"name": "org.mpris.MediaPlayer2.chromium.instance1", "trackid": "/t/1", "title": "YouTube"}
        self.assertFalse(vd.resume_item(saved, fake))
        self.assertEqual(fake.methods("Play"), [])


class ConfigSwitchTests(unittest.TestCase):
    def test_parse_media_pause(self):
        self.assertFalse(vd.parse_media_pause("voice:\n  media_pause: false\n"))
        self.assertTrue(vd.parse_media_pause("voice:\n  media_pause: true\n"))
        self.assertTrue(vd.parse_media_pause("voice:\n  record_key: ctrl+o\n"))  # absent → on
        self.assertTrue(vd.parse_media_pause(""))  # unreadable → on
        self.assertFalse(vd.parse_media_pause("voice:\n  media_pause: 'no'\n"))
        self.assertFalse(vd.parse_media_pause("voice:\n  media_pause: off  # switched off\n"))

    def test_parse_ignores_media_pause_outside_the_voice_block(self):
        self.assertTrue(vd.parse_media_pause("tts:\n  media_pause: false\nvoice:\n  record_key: ctrl+o\n"))

    def test_media_pause_enabled_reloads_when_the_file_changes(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "config.yaml"
            path.write_text("voice:\n  media_pause: true\n", encoding="utf-8")
            self.assertTrue(vd.media_pause_enabled(path))
            path.write_text("voice:\n  media_pause: false\n", encoding="utf-8")
            os.utime(path, (time.time() + 5, time.time() + 5))
            self.assertFalse(vd.media_pause_enabled(path))
            self.assertTrue(vd.media_pause_enabled(Path(tmp) / "missing.yaml"))


class WatcherTests(unittest.TestCase):
    def make(self, phases, max_hold=600.0, enabled=lambda: True):
        seq = iter(phases)
        events = []
        watcher = vd.Watcher(
            phase=lambda: next(seq, "idle"),
            probe=None,
            pause=lambda: {"name": "p", "trackid": "/t/1", "title": "Video"},
            resume=lambda item: events.append(("resume", item["trackid"])) or True,
            max_hold=max_hold,
            emit=events.append,
            enabled=enabled,
        )
        return watcher, events

    def test_pause_then_resume_on_the_edges(self):
        watcher, events = self.make(["recording", "recording", "idle", "idle"])
        self.assertEqual(watcher.step(1000.0), "paused")
        self.assertIsNone(watcher.step(1001.0))
        self.assertEqual(watcher.step(1002.0), "resumed")
        self.assertIsNone(watcher.step(1003.0))
        self.assertEqual(events[0], "paused Video")
        self.assertEqual(events[1], ("resume", "/t/1"))

    def test_cancelled_never_holds(self):
        watcher, _ = self.make(["cancelled", "cancelled"])
        self.assertIsNone(watcher.step(1000.0))
        self.assertIsNone(watcher.step(1001.0))

    def test_max_hold_guard_releases_a_stuck_producer(self):
        watcher, events = self.make(["recording"] * 10, max_hold=30.0)
        self.assertEqual(watcher.step(1000.0), "paused")
        self.assertIsNone(watcher.step(1010.0))
        self.assertEqual(watcher.step(1031.0), "timeout")
        self.assertFalse(watcher.held)

    def test_disabled_switch_never_pauses(self):
        watcher, events = self.make(["recording", "recording"], enabled=lambda: False)
        self.assertIsNone(watcher.step(1000.0))
        self.assertIsNone(watcher.step(1001.0))
        self.assertEqual(events, [])

    def test_disabling_mid_hold_releases_immediately(self):
        flag = {"on": True}
        watcher, _ = self.make(["recording", "recording"], enabled=lambda: flag["on"])
        self.assertEqual(watcher.step(1000.0), "paused")
        flag["on"] = False
        self.assertEqual(watcher.step(1001.0), "resumed")
        self.assertFalse(watcher.held)


if __name__ == "__main__":
    unittest.main()
