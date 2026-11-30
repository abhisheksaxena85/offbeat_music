#!/usr/bin/env python3
"""WI-022 session 3: fictional test library for the 1000-track device scan.

    python3 make_scan_audio.py [--count N] [--push] OUT_DIR

Makes N (default 1000) short sine-wave tracks in five formats, ten tracks per
album, five albums per artist; the album number picks the format:

    album % 5 == 0 MP3 (ID3v2.3)   1 FLAC (Vorbis comments + PICTURE block)
              2 M4A (AAC, iTunes atoms)  3 OGG Vorbis  4 WAV (RIFF INFO)

Every track gets title, artist, album, album artist, track n/10, year and a
genre. Every album except album % 20 == 19 gets an embedded cover in each of
its files: 600 x 600 JPEG, or 1400 x 1400 PNG when album % 4 == 0 (so the
1024 px size is scaled down). OGG covers are a base64 METADATA_BLOCK_PICTURE
comment; ffmpeg cannot put a cover in WAV, so WAV albums have none. The first
track of every album gets a sidecar `.lrc` (synced; album % 10 == 7: plain
text). File names are not the titles, so a title taken from the file name
shows that the title tag did not come through.

--push copies OUT_DIR to /sdcard/Music/OffbeatScan on the one connected
device (replacing what is there) and asks MediaStore to index the volume.
Fictional data only; never commit the generated files.
"""

import argparse
import base64
import concurrent.futures
import os
import shutil
import struct
import subprocess
import sys
import tempfile

FORMATS = ["mp3", "flac", "m4a", "ogg", "wav"]
GENRES = ["Ambient", "Folk", "Jazz", "Dub", "Chamber", "Shoegaze", "Bossa", "Drone"]
REMOTE = "/sdcard/Music/OffbeatScan"


def run(cmd):
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)


def make_cover(album, tmp):
    if album % 20 == 19:
        return None
    big = album % 4 == 0
    size, ext = (1400, "png") if big else (600, "jpg")
    r, g, b = (album * 37) % 200 + 30, (album * 71) % 200 + 30, (album * 113) % 200 + 30
    path = os.path.join(tmp, f"cover_{album:03d}.{ext}")
    run(["ffmpeg", "-loglevel", "error", "-y", "-f", "lavfi",
         "-i", f"color=c=0x{r:02x}{g:02x}{b:02x}:s={size}x{size}",
         "-frames:v", "1", path])
    return path, size, ("image/png" if big else "image/jpeg")


def picture_block(cover):
    """FLAC METADATA_BLOCK_PICTURE (front cover), base64, for Vorbis comments."""
    path, size, mime = cover
    with open(path, "rb") as f:
        data = f.read()
    desc = b"Cover (front)"
    block = struct.pack(">I", 3)
    block += struct.pack(">I", len(mime)) + mime.encode()
    block += struct.pack(">I", len(desc)) + desc
    block += struct.pack(">IIII", size, size, 24, 0)
    block += struct.pack(">I", len(data)) + data
    return base64.b64encode(block).decode()


def make_track(n, out_dir, covers):
    album = (n - 1) // 10 + 1
    track = (n - 1) % 10 + 1
    artist = (album - 1) // 5 + 1
    fmt = FORMATS[album % 5]
    cover = covers.get(album)
    title = f"Scan Song {n:04d}"
    base = os.path.join(out_dir, f"a{album:03d}", f"t{n:04d}")
    os.makedirs(os.path.dirname(base), exist_ok=True)
    file = f"{base}.{fmt}"
    tags = {
        "title": title,
        "artist": f"Scan Artist {artist:02d}",
        "album": f"Scan Album {album:03d}",
        "album_artist": f"Scan Artist {artist:02d}",
        "track": f"{track}/10",
        "date": str(2000 + album % 25),
        "genre": GENRES[album % len(GENRES)],
    }
    seconds = 2 + n % 3
    cmd = ["ffmpeg", "-loglevel", "error", "-y", "-f", "lavfi",
           "-i", f"sine=frequency={200 + n % 600}:duration={seconds}:sample_rate=22050"]
    picture_stream = cover is not None and fmt in ("mp3", "flac", "m4a")
    if picture_stream:
        cmd += ["-i", cover[0], "-map", "0:a", "-map", "1:v", "-c:v", "copy",
                "-disposition:v", "attached_pic"]
    else:
        cmd += ["-map", "0:a"]
    if fmt == "mp3":
        cmd += ["-c:a", "libmp3lame", "-b:a", "48k", "-id3v2_version", "3"]
    elif fmt == "flac":
        cmd += ["-c:a", "flac"]
    elif fmt == "m4a":
        cmd += ["-c:a", "aac", "-b:a", "48k", "-f", "ipod"]
    elif fmt == "ogg":
        # ffmpeg's own Vorbis encoder (builds without libvorbis have only
        # this one); it needs two channels.
        cmd += ["-c:a", "vorbis", "-strict", "-2", "-ac", "2"]
        if cover is not None:
            tags["METADATA_BLOCK_PICTURE"] = picture_block(cover)
    elif fmt == "wav":
        cmd += ["-c:a", "pcm_s16le"]
    for key, value in tags.items():
        cmd += ["-metadata", f"{key}={value}"]
    run(cmd + [file])
    if track == 1:
        with open(f"{base}.lrc", "w", encoding="utf-8") as f:
            if album % 10 == 7:
                f.write(f"Plain words for {title}\nSecond line\n")
            else:
                f.write(f"[ar:Scan Artist {artist:02d}]\n[ti:{title}]\n"
                        f"[00:00.50]First line of {title}\n[00:01.50]Second line\n")
    return fmt


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("out_dir")
    parser.add_argument("--count", type=int, default=1000)
    parser.add_argument("--push", action="store_true")
    args = parser.parse_args()
    if shutil.which("ffmpeg") is None:
        sys.exit("ffmpeg is required")

    shutil.rmtree(args.out_dir, ignore_errors=True)
    os.makedirs(args.out_dir)
    albums = (args.count + 9) // 10
    with tempfile.TemporaryDirectory() as tmp:
        with concurrent.futures.ThreadPoolExecutor(os.cpu_count()) as pool:
            covers = dict(zip(range(1, albums + 1),
                              pool.map(lambda a: make_cover(a, tmp), range(1, albums + 1))))
            covers = {a: c for a, c in covers.items() if c is not None}
            formats = list(pool.map(lambda n: make_track(n, args.out_dir, covers),
                                    range(1, args.count + 1)))
    counts = {f: formats.count(f) for f in FORMATS}
    print(f"Generated {args.count} tracks in {args.out_dir}: {counts}")

    if args.push:
        subprocess.run(["adb", "shell", "rm", "-rf", REMOTE], check=True)
        subprocess.run(["adb", "shell", "mkdir", "-p", REMOTE], check=True)
        subprocess.run(["adb", "push", f"{args.out_dir}/.", f"{REMOTE}/"], check=True,
                       stdout=subprocess.DEVNULL)
        subprocess.run(["adb", "shell", "content", "call", "--uri", "content://media",
                        "--method", "scan_volume", "--arg", "external_primary"],
                       stdout=subprocess.DEVNULL)
        print(f"Pushed to {REMOTE}")


if __name__ == "__main__":
    main()
