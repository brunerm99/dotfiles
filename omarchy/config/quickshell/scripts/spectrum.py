#!/usr/bin/python
"""The sound being played, as a spectrum, for the Workbench shell's media popout.

Listens to whatever goes to the default output and prints a line for each
frame: the level in every band from 20 Hz to 20 kHz, lowest first, as numbers
from 0 to 255. Says nothing while the picture does not change. Runs until its
output is closed. WORKBENCH_SPECTRUM=<output's name> listens to that output
instead, for tests.

    spectrum.py --levels    print the loudest band in dBFS instead, to set the scale by
"""

import os
import select
import subprocess
import sys

# The transform runs on one thread; numpy need not start one for every core.
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")

import numpy as np  # noqa: E402

RATE = 48000
FRAMES = 30  # a second
WINDOW = 8192  # samples behind each frame: long enough to tell the low notes apart
BANDS = 64
LOWEST, HIGHEST = 20.0, 20000.0
# The plot is this many decibels tall. Its top follows the loudest band heard
# lately, so that it is filled as well with the volume low as with it high.
SPAN = 48.0
QUIETEST_TOP = -70.0
TOP_FALL = 4.0 / FRAMES  # decibels a frame
RISE = 0.65  # of the way up each frame
FALL = 1.2 / FRAMES  # of the height each frame

HOP = RATE // FRAMES
# The monitor of the default output: what is heard, so after the output's
# volume and silent while it is muted. Passive, so the sound card is not kept
# awake for it. setpriv ends the recorder with this script, however this
# script ends; stdbuf has it hand over each period as it comes.
RECORD = [
    "setpriv", "--pdeathsig", "TERM", "stdbuf", "-o0",
    "pw-record", "--raw", "--format", "f32", "--rate", str(RATE), "--channels", "1", "--latency", "512",
    "-P", '{ stream.capture.sink = true, node.passive = true, node.name = "workbench-spectrum", media.name = "Spectrum" }',
    "-",
]


def bands():
    """A function from a window of samples to the power in each band, where a full-scale sine is 1."""
    shape = np.hanning(WINDOW)
    scale = 4 / (WINDOW * np.sum(shape**2))
    step = RATE / WINDOW
    # Each bin of the transform covers half a step either side of its frequency.
    bin_edges = (np.arange(WINDOW // 2 + 2) - 0.5) * step
    band_edges = np.geomspace(LOWEST, HIGHEST, BANDS + 1)

    def measure(samples):
        power = np.abs(np.fft.rfft(samples * shape)) ** 2 * scale
        # Adding up to each band's edges shares a bin between the bands narrower than it.
        total = np.concatenate(([0.0], np.cumsum(power)))
        return np.diff(np.interp(band_edges, bin_edges, total))

    return measure


def main():
    show_levels = "--levels" in sys.argv[1:]
    measure = bands()
    command = list(RECORD)
    if os.environ.get("WORKBENCH_SPECTRUM"):
        command[-1:-1] = ["--target", os.environ["WORKBENCH_SPECTRUM"]]
    recorder = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    source = recorder.stdout.fileno()
    os.set_blocking(source, False)

    poll = select.poll()
    poll.register(source, select.POLLIN)
    # Nothing is written during silence, so watch for the reader going away.
    poll.register(sys.stdout.fileno(), 0)

    samples = np.zeros(WINDOW)
    waiting = b""
    due = 0  # samples heard since the last frame
    shown = np.zeros(BANDS)
    top = QUIETEST_TOP
    last = ""

    try:
        while True:
            for descriptor, event in poll.poll(100):
                if descriptor != source:
                    return
                data = os.read(source, 1 << 16)
                if not data:
                    return
                waiting += data
            usable = len(waiting) // 4 * 4
            if usable:
                heard = np.frombuffer(waiting[:usable], dtype="<f4")
                waiting = waiting[usable:]
            elif recorder.poll() is not None:
                return
            else:
                # An idle sound card sends nothing at all: let the plot settle.
                heard = np.zeros(RATE // 10)
            samples = np.concatenate((samples, heard))[-WINDOW:]
            due += len(heard)
            if due < HOP:
                continue
            # A late burst makes one frame, moved on by as many as it stands for.
            frames, due = divmod(due, HOP)

            decibels = 10 * np.log10(measure(samples) + 1e-12)
            top = max(decibels.max(), top - TOP_FALL * frames, QUIETEST_TOP)
            level = np.clip((decibels - (top - SPAN)) / SPAN, 0, 1)
            rise = 1 - (1 - RISE) ** frames
            shown = np.where(level > shown, shown + (level - shown) * rise, np.maximum(level, shown - FALL * frames))
            if show_levels:
                line = f"{decibels.max():6.1f} dBFS  top {top:6.1f}  frames {frames}"
            else:
                line = " ".join(str(value) for value in np.rint(shown * 255).astype(int))
            if line != last:
                last = line
                print(line, flush=True)
    except (BrokenPipeError, KeyboardInterrupt):
        pass
    finally:
        recorder.kill()


if __name__ == "__main__":
    main()
