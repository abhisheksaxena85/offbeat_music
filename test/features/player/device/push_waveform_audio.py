#!/usr/bin/env python3
"""WI-036 AC2: makes fictional 5-minute test tracks for the waveform
harness, pushes them to the emulator and prints their MediaStore URIs.

A 220 Hz tone whose loudness rises and falls (so the waveform has a shape),
encoded three ways with ffmpeg: MP3 320 kbps, FLAC 16-bit / 44.1 kHz, FLAC
24-bit / 96 kHz. No real music. Needs ffmpeg and adb on PATH.

    python3 test/features/player/device/push_waveform_audio.py

Prints one line `URIS=<uri>,<uri>,<uri>` for
`flutter run --profile -t test/features/player/device/waveform_harness.dart
--dart-define=URIS=...`.
"""
import subprocess
import tempfile
import time

REMOTE = "/sdcard/Music/OffbeatWaveform"
SECONDS = 300
FILES = [
    ("wave_mp3_320.mp3", ["-c:a", "libmp3lame", "-b:a", "320k", "-ar", "44100"]),
    ("wave_flac_16_44.flac", ["-c:a", "flac", "-sample_fmt", "s16", "-ar", "44100"]),
    ("wave_flac_24_96.flac", ["-c:a", "flac", "-sample_fmt", "s32", "-bits_per_raw_sample", "24", "-ar", "96000"]),
]


def run(*args):
    return subprocess.run(list(args), check=True, capture_output=True, text=True).stdout


def adb(*args):
    return run("adb", *args)


def main():
    with tempfile.TemporaryDirectory() as tmp:
        adb("shell", "mkdir", "-p", REMOTE)
        for name, codec in FILES:
            run(
                "ffmpeg", "-y", "-loglevel", "error",
                "-f", "lavfi", "-i", f"sine=frequency=220:duration={SECONDS}:sample_rate=96000",
                "-af", "volume='0.15+0.7*abs(sin(t/23))*abs(sin(t/7))':eval=frame",
                "-ac", "2",
                "-metadata", f"title=Waveform test {name}",
                "-metadata", "artist=Offbeat Test",
                "-metadata", "album=Waveform tests",
                *codec,
                f"{tmp}/{name}",
            )
            adb("push", f"{tmp}/{name}", f"{REMOTE}/{name}")
    adb("shell", "content", "call", "--uri", "content://media", "--method", "scan_volume",
        "--arg", "external_primary")
    # MediaStore names the files by /storage/emulated/0/…, not /sdcard/…,
    # and may take a few seconds to list them.
    wanted = [f"/Music/OffbeatWaveform/{name}" for name, _ in FILES]
    for _ in range(15):
        time.sleep(2)
        rows = adb("shell", "content", "query", "--uri", "content://media/external/audio/media",
                   "--projection", "_id:_data:duration")
        if all(w in rows for w in wanted):
            break
    uris = []
    for name, _ in FILES:
        line = next((r for r in rows.splitlines() if f"/Music/OffbeatWaveform/{name}" in r), None)
        if line is None:
            raise SystemExit(f"not in MediaStore after the scan: {name}")
        row_id = line.split("_id=")[1].split(",")[0]
        print(f"{name}: id {row_id}, {line.split('duration=')[1].strip()} ms")
        uris.append(f"content://media/external/audio/media/{row_id}")
    print("URIS=" + ",".join(uris))


if __name__ == "__main__":
    main()
