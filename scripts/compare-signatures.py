#!/usr/bin/env python3
"""Compare the DKIM signatures of this project with those of dkimpy.

Three steps, with a directory that `compare.py write` has filled:

    pip install --require-hashes -r scripts/signatures.txt
    python3 scripts/compare-signatures.py write DIRECTORY
    (in Pharo) EmailComparison new runSignatures: 'DIRECTORY' asFileReference
    python3 scripts/compare-signatures.py check DIRECTORY

dkimpy signs some of the random messages, in both canonical forms. Pharo checks
them, finds the byte that was changed in a copy of each, and signs the same
messages. dkimpy then checks these, and a copy of each with a changed byte.
Nothing asks the DNS: the key is in data/dkimpy.
"""

import argparse
import base64
import itertools
import json
import pathlib
import random
import re
import sys

import dkim

KEYS = pathlib.Path(__file__).resolve().parent.parent / "data" / "dkimpy"
FORMS = list(itertools.product(["simple", "relaxed"], repeat=2))


def lines_of(path):
    with open(path, encoding="utf-8") as lines:
        for line in lines:
            yield json.loads(line)


def encoded(data):
    return base64.b64encode(data).decode()


def change(data, generator):
    """Another letter in place of one letter of the body, or of the date when the body has none."""
    start = data.index(b"\r\n\r\n" if b"\r\n\r\n" in data else b"\n\n")
    places = [index for index in range(start, len(data)) if chr(data[index]).isalnum() and data[index] < 128]
    if not places:
        year = re.search(rb"\nDate: [^\r\n]*? (\d{4}) ", data)
        places = range(year.start(1), year.end(1))
    place = generator.choice(places)
    return data[:place] + (b"7" if data[place] != ord("7") else b"8") + data[place + 1 :]


def write(directory, count, seed):
    generator = random.Random(seed)
    key = (KEYS / "test.private").read_bytes()
    messages = itertools.islice(lines_of(directory / "python-written.jsonl"), count)
    with open(directory / "python-signed.jsonl", "w", encoding="utf-8") as lines:
        for number, line in enumerate(messages):
            message = base64.b64decode(line["message"])
            header, body = FORMS[number % len(FORMS)]
            signature = dkim.sign(
                message, b"test", b"example.com", key, canonicalize=(header.encode(), body.encode()), length=number % 3 == 0
            )
            signed = signature + message
            found = {"name": line["name"], "message": line["message"], "headerForm": header, "bodyForm": body}
            found |= {"signed": encoded(signed), "changed": encoded(change(signed, generator))}
            lines.write(json.dumps(found) + "\n")
    print(f"{count} messages signed with dkimpy")


def is_valid(message):
    return dkim.verify(message, dnsfunc=lambda name, timeout=5: (KEYS / "test.txt").read_bytes())


def check(directory, seed):
    generator = random.Random(seed)
    wrong = []
    counts = [0, 0]
    for line in lines_of(directory / "pharo-checked.jsonl"):
        counts[0] += 1
        if line["signed"] is not None:
            wrong.append(f"{line['name']}: Pharo refuses the signature of dkimpy: {line['signed']}")
        if line["changed"] is None:
            wrong.append(f"{line['name']}: Pharo does not find the changed byte")
    for line in lines_of(directory / "pharo-signed.jsonl"):
        counts[1] += 1
        message = base64.b64decode(line["message"])
        if not is_valid(message):
            wrong.append(f"{line['name']}: dkimpy refuses the signature of Pharo")
        if is_valid(change(message, generator)):
            wrong.append(f"{line['name']}: dkimpy does not find the changed byte")
    print(*wrong, sep="\n")
    print(f"{counts[0]} signatures of dkimpy checked in Pharo, {counts[1]} the other way round, {len(wrong)} wrong")
    return 0 if all(counts) and not wrong else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("step", choices=["write", "check"])
    parser.add_argument("directory", type=pathlib.Path)
    parser.add_argument("--count", type=int, default=400)
    parser.add_argument("--seed", type=int, default=112)
    options = parser.parse_args()
    if options.step == "write":
        write(options.directory, options.count, options.seed)
        return 0
    return check(options.directory, options.seed)


if __name__ == "__main__":
    sys.exit(main())
