"""BUG-002 device check: test tracks for stall_harness.dart.

    python3 push_stall_audio.py RUN [--count N] [--seconds S]
    python3 push_stall_audio.py RUN --measure

Writes N quiet sine-tone WAV files (S seconds each, a different pitch per
track; fictional, no real music) into a temporary folder, pushes them to
/sdcard/Music/OffbeatBug002/RUN on the one connected device, asks MediaStore
to scan the volume and prints, in queue order, each track's path and its
content URI, then one line `URIS=<uri>,<uri>,...` for
`--dart-define=URIS=...`. Delete a track while it is queued with
`adb shell 'date +%s%3N; rm <path>'` (the MediaStore row stays, so the app
sees a row whose file is gone, as after a delete by another app or a USB
transfer).

--measure makes the set for the stall-limit measurement instead (needs
ffmpeg): every library format (MP3 VBR, FLAC, M4A, OGG, WAV), 3 and 10
minutes each, stereo 44.1 kHz, a tone over quiet noise so lossless files are
as large as real music (a 10-minute WAV is about 106 MB).
"""

import argparse
import math
import struct
import subprocess
import tempfile
import wave

RATE = 44100
REMOTE = "/sdcard/Music/OffbeatBug002"


def tone(path, seconds, hertz):
    frames = bytearray()
    for i in range(int(RATE * seconds)):
        frames += struct.pack("<h", int(0.05 * 32767 * math.sin(2 * math.pi * hertz * i / RATE)))
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(bytes(frames))


MEASURE = [  # (extension, ffmpeg codec options), each at 180 s and 600 s
    ("mp3", ["-c:a", "libmp3lame", "-q:a", "2"]),
    ("flac", ["-c:a", "flac"]),
    ("m4a", ["-c:a", "aac", "-b:a", "256k"]),
    ("ogg", ["-c:a", "vorbis", "-strict", "-2", "-ac", "2"]),
    ("wav", ["-c:a", "pcm_s16le"]),
]


def encoded(path, seconds, hertz, codec):
    subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-y",
         "-f", "lavfi", "-i", f"sine=frequency={hertz}:sample_rate={RATE}:duration={seconds}",
         "-f", "lavfi", "-i", f"anoisesrc=color=pink:amplitude=0.05:sample_rate={RATE}:duration={seconds}",
         "-filter_complex", "[0][1]amix=inputs=2:duration=shortest,volume=0.5,aformat=channel_layouts=stereo",
         *codec, path],
        check=True)


def adb(*args):
    return subprocess.run(["adb", *args], check=True, capture_output=True, text=True).stdout


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("run")
    parser.add_argument("--count", type=int, default=4)
    parser.add_argument("--seconds", type=float, default=20)
    parser.add_argument("--measure", action="store_true")
    args = parser.parse_args()
    remote = f"{REMOTE}/{args.run}"
    if args.measure:
        names = [f"bug002_{args.run}_{ext}_{sec}s.{ext}" for sec in (600, 180) for ext, _ in MEASURE]
    else:
        names = [f"bug002_{args.run}_t{n}.wav" for n in range(1, args.count + 1)]
    with tempfile.TemporaryDirectory() as tmp:
        if args.measure:
            for n, name in enumerate(names):
                ext, codec = MEASURE[n % len(MEASURE)]
                encoded(f"{tmp}/{name}", 600 if n < len(MEASURE) else 180, 330 + 55 * n, codec)
        else:
            for n, name in enumerate(names):
                tone(f"{tmp}/{name}", args.seconds, 330 + 110 * n)
        adb("shell", "mkdir", "-p", remote)
        for name in names:
            adb("push", f"{tmp}/{name}", f"{remote}/{name}")
    adb("shell", "content", "call", "--uri", "content://media", "--method", "scan_volume",
        "--arg", "external_primary")
    rows = adb("shell", "content", "query", "--uri", "content://media/external/audio/media",
               "--projection", "_id:_data", "--where", f"\"_data LIKE '%/{args.run}/%'\"")
    ids = {}
    for line in rows.splitlines():
        if "_id=" not in line:
            continue
        fields = dict(part.strip().split("=", 1) for part in line.split(",") if "=" in part)
        row_id = fields.get("Row: 0 _id") or fields.get("_id") or line.split("_id=")[1].split(",")[0]
        ids[fields["_data"].strip()] = row_id.strip()
    uris = []
    for name in names:
        path = next((p for p in ids if p.endswith(name)), None)
        if path is None:
            raise SystemExit(f"not in MediaStore after the scan: {name}")
        uri = f"content://media/external_primary/audio/media/{ids[path]}"
        uris.append(uri)
        print(f"{path} {uri}")
    print("URIS=" + ",".join(uris))


if __name__ == "__main__":
    main()
