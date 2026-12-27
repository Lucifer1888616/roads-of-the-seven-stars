#!/usr/bin/env python3
"""Scales the recorded frames 4x into a 1080p picture and mixes music with the game's sound."""
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
work, out = pathlib.Path(sys.argv[1]), ROOT / sys.argv[2]
m = json.loads((work / "marks.json").read_text())
end = m["stop"]

inputs = ["-framerate", "60", "-i", str(work / "f%08d.png"), "-i", str(work / "f.wav")]
chains, labels = [], ["[game]"]
index = 2
chains.append("[1:a]aresample=48000,volume=0.8[game]")


def add(path, start, length=None, gain=1.0, fade_in=0.0, fade_out=0.0):
    global index
    inputs.extend(["-i", str(path)])
    f = "[%d:a]aresample=48000" % index
    if length:
        f += ",atrim=0:%.3f,asetpts=PTS-STARTPTS" % length
        if fade_in:
            f += ",afade=t=in:d=%.2f" % fade_in
        if fade_out:
            f += ",afade=t=out:st=%.3f:d=%.2f" % (length - fade_out, fade_out)
    f += ",volume=%.2f,adelay=%d:all=1[a%d]" % (gain, int(start * 1000), index)
    chains.append(f)
    labels.append("[a%d]" % index)
    index += 1


music = ROOT / "assets/music"
add(music / "temple.ogg", 0.0, m["title"] + 0.4, 0.95, 0.8, 0.8)
add(music / "title.ogg", m["title"], m["roads"] - m["title"] + 0.3, 0.9, 0.0, 0.5)
add(music / "liberation.ogg", m["roads"], m["end"] - m["roads"] + 0.2, 0.62, 0.0, 0.6)
add(music / "title.ogg", m["end"], end - m["end"], 0.9, 0.0, 2.5)
for k in range(3):
    add(ROOT / "assets/sfx/kick.wav", m["thud%d" % k], gain=0.6)
for k in range(6):
    add(ROOT / "assets/sfx/select.wav", m["ping%d" % k], gain=0.45)

chains.append("%samix=inputs=%d:duration=longest:normalize=0,alimiter=limit=0.95,atrim=0:%.3f[mix]" % ("".join(labels), len(labels), end))
chains.append("[0:v]scale=1280:896:flags=neighbor,pad=1920:1080:320:92:color=black,format=yuv420p[pic]")
out.parent.mkdir(exist_ok=True)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *inputs, "-filter_complex", ";".join(chains),
                "-map", "[pic]", "-map", "[mix]", "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-tune", "animation",
                "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-t", "%.3f" % end, str(out)], check=True)
print("wrote", out)
