#!/usr/bin/env python3
"""WI-060 AC3: makes a fictional 3-minute test track for the visualizer
sync check, pushes it to the emulator and prints its MediaStore URI.

A pure tone that steps to the next spectrum band every 2 seconds: from
second 2k to 2k + 2 it sits at the centre of band 4 + (k mod 16) of the
visualizer's 24 log-spaced bands (40 Hz-16 kHz, WI-059's Spectrum.kt), so
the tallest bar on screen tells the playback position (mod 32 s). Encoded
as MP3 320 kbps (the slowest spectrum to make, so the waveform stand-in
shows first). No real music. Needs ffmpeg and adb on PATH.

    python3 test/features/player/device/push_visualizer_audio.py

Remove it afterwards with --remove.
"""
import math
import struct
import subprocess
import sys
import tempfile
import time
import wave

REMOTE_DIR = "OffbeatVisualizer"
REMOTE = f"/sdcard/Music/{REMOTE_DIR}"
NAME = "visualizer_sweep.mp3"
SECONDS = 180
RATE = 44100
STEP = 2
FIRST_BAND = 4
BANDS_USED = 16


def band_centre(band):
    """Centre (geometric) of band `band` of 24 between 40 Hz and 16 kHz."""
    return 40 * (16000 / 40) ** ((band + 0.5) / 24)


def band_at(seconds):
    return FIRST_BAND + int(seconds // STEP) % BANDS_USED


def run(*args):
    return subprocess.run(list(args), check=True, capture_output=True, text=True).stdout


def adb(*args):
    return run("adb", *args)


def make_wav(path):
    phase = 0.0
    frames = bytearray()
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        for i in range(SECONDS * RATE):
            freq = band_centre(band_at(i / RATE))
            phase += 2 * math.pi * freq / RATE
            frames += struct.pack("<h", int(12000 * math.sin(phase)))
            if len(frames) >= RATE * 2:
                out.writeframes(bytes(frames))
                frames = bytearray()
        out.writeframes(bytes(frames))


def remove():
    adb("shell", "content", "delete", "--uri", "content://media/external/audio/media",
        "--where", f"\"_data LIKE '/storage/emulated/0/Music/{REMOTE_DIR}/%'\"")
    adb("shell", "rm", "-rf", REMOTE)
    print("removed")


def main():
    if "--remove" in sys.argv:
        remove()
        return
    with tempfile.TemporaryDirectory() as tmp:
        make_wav(f"{tmp}/sweep.wav")
        run(
            "ffmpeg", "-y", "-loglevel", "error", "-i", f"{tmp}/sweep.wav",
            "-ac", "2", "-c:a", "libmp3lame", "-b:a", "320k", "-ar", "44100",
            "-metadata", "title=Visualizer sweep",
            "-metadata", "artist=Offbeat Test",
            "-metadata", "album=Visualizer tests",
            f"{tmp}/{NAME}",
        )
        adb("shell", "mkdir", "-p", REMOTE)
        adb("push", f"{tmp}/{NAME}", f"{REMOTE}/{NAME}")
    adb("shell", "content", "call", "--uri", "content://media", "--method", "scan_volume",
        "--arg", "external_primary")
    wanted = f"/Music/{REMOTE_DIR}/{NAME}"
    rows = ""
    for _ in range(15):
        time.sleep(2)
        rows = adb("shell", "content", "query", "--uri", "content://media/external/audio/media",
                   "--projection", "_id:_data:duration")
        if wanted in rows:
            break
    line = next((r for r in rows.splitlines() if wanted in r), None)
    if line is None:
        raise SystemExit(f"not in MediaStore after the scan: {NAME}")
    row_id = line.split("_id=")[1].split(",")[0]
    print(f"{NAME}: id {row_id}, {line.split('duration=')[1].strip()} ms")
    print(f"URI=content://media/external/audio/media/{row_id}")


if __name__ == "__main__":
    main()
