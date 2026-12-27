"""Reads the recordings and writes what train.swift and check.swift use.

Run where `multi.mat` is, which is `exercise_data.50.0000_multionly.mat` from
https://github.com/microsoft/Exercise-Recognition-from-Wearable-Sensors (1.6 GB).

steps.bin has 12.5 rows a second: pull in g, turn in radians a second, 1 while
repetitions are being done, and 1 where that is known.
steps.json says where each person and each set is.
"""

import array
import json
import math
import struct
import zlib

# Repetitions that are not counted one by one, or that the arm with the sensor sits out.
LEFT_OUT = {
    "Fast Alternating Punches", "Jump Rope", "Box Jump (on bench)", "Jumping Jacks",
}
# Written down, and without repetitions.
STILL = {
    "Non-Exercise", "Plank", "Wall Squat", "Static stretch", "Walk", "Device on Table",
    "Side Plank Right side", "Side Plank Left side", "Power Boat pose", "Rest",
    "Running (treadmill)", "<Initial Activity>", "Arm Band Adjustment",
}
KINDS = {1: "b", 2: "B", 3: "h", 4: "H", 5: "i", 6: "I", 7: "f", 9: "d",
         12: "q", 13: "Q", 16: "B", 17: "H"}
PACKED, MATRIX = 15, 14
CELL, STRUCT, OBJECT, TEXT = 1, 2, 3, 4


def numbers(data, at):
    """The numbers in the element at a place, and where the next one is."""
    kind, size = struct.unpack_from("<II", data, at)
    if kind >> 16:
        kind, size, start, end = kind & 0xFFFF, kind >> 16, at + 4, at + 8
    else:
        start, end = at + 8, at + 8 + ((size + 7) & ~7)
    values = array.array(KINDS[kind])
    values.frombytes(data[start:start + size])
    return values, end


def matrix(data, at):
    """A MATLAB value as (name, shape, value), and where the next one is."""
    kind, size = struct.unpack_from("<II", data, at)
    assert kind == MATRIX, (kind, at)
    end = at + 8 + ((size + 7) & ~7)
    if size == 0:
        return None, end
    flags, at = numbers(data, at + 8)
    shape, at = numbers(data, at)
    name, at = numbers(data, at)
    kind, count = flags[0] & 255, math.prod(shape)
    if kind == CELL:
        value = []
        for _ in range(count):
            item, at = matrix(data, at)
            value.append(item)
    elif kind in (STRUCT, OBJECT):
        if kind == OBJECT:
            _, at = numbers(data, at)
        length, at = numbers(data, at)
        fields, at = numbers(data, at)
        text = bytes(c & 255 for c in fields)
        keys = [text[i:i + length[0]].split(b"\0")[0].decode()
                for i in range(0, len(text), length[0])]
        value = []
        for _ in range(count):
            item = {}
            for key in keys:
                item[key], at = matrix(data, at)
            value.append(item)
    else:
        value = numbers(data, at)[0] if count else array.array("d")
        if kind == TEXT:
            value = "".join(map(chr, value))
    return (bytes(c & 255 for c in name).decode(), list(shape), value), end


def subjects(path):
    with open(path, "rb") as file:
        data = memoryview(file.read())
    at = 128
    while at < len(data):
        kind, size = struct.unpack_from("<II", data, at)
        if kind == PACKED:
            item, _ = matrix(zlib.decompress(data[at + 8:at + 8 + size]), 0)
            if item and item[0] == "subject_data":
                yield from enumerate(item[2])
        at += 8 + size


def single(cell):
    return cell[2] if isinstance(cell[2], str) else (cell[2][0] if len(cell[2]) else None)


recordings, sets, position = [], [], 0
with open("steps.bin", "wb") as out:
    for subject, visits in subjects("multi.mat"):
        for visit in visits[2] if visits else []:
            sensors = visit["data"][2][0]
            pull, turn = sensors["accelDataMatrix"], sensors["gyroDataMatrix"]
            # A column of times, then x, y and z, 50 times a second.
            steps = min(pull[1][0], turn[1][0]) // 4
            rows = array.array("f", bytes(4 * 8 * steps))
            for column in range(6):
                sensor, scale = (pull, 1) if column < 3 else (turn, math.pi / 180)
                start = (column % 3 + 1) * sensor[1][0]
                values = array.array("f", sensor[2][start:start + 4 * steps])
                rows[column::8] = array.array(
                    "f", (sum(values[i:i + 4]) / 4 * scale for i in range(0, 4 * steps, 4)))
            began, (_, (count, width), cells) = pull[2][0], visit["activityStartMatrix"]
            for row in range(count):
                name, first, last, _, reps = (
                    single(cells[row + column * count]) for column in range(5))
                i = max(0, round((first - began) * 12.5))
                j = min(steps, round((last - began) * 12.5))
                one_side = "left arm" in name or (
                    "both arms)" in name.replace("(both arms, not alternating)", ""))
                counted = reps and reps > 0 and name not in LEFT_OUT and not one_side
                if j <= i or not (counted or name in STILL):
                    continue
                known = array.array("f", [1]) * (j - i)
                rows[i * 8 + 7:j * 8:8] = known
                if name not in STILL:
                    rows[i * 8 + 6:j * 8:8] = known
                    sets.append(dict(rec=len(recordings), i=i, j=j, n=int(reps), name=name,
                                     subject=subject))
            rows.tofile(out)
            recordings.append(dict(start=position, n=steps, subject=subject))
            position += steps
with open("steps.json", "w") as file:
    json.dump(dict(recs=recordings, sets=sets), file)
print(len(recordings), "recordings,", len(sets), "sets")
