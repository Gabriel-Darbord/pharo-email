#!/usr/bin/env python3
"""Compare this project with the package email of Python.

Three steps, with the same directory each time:

    python3 scripts/compare.py write DIRECTORY
    (in Pharo) EmailComparison new run: 'DIRECTORY' asFileReference
    python3 scripts/compare.py check DIRECTORY

The first step writes random messages with Python, and what each one has.
Pharo reads them, reads the test messages in data/, and writes random messages
of its own. The last step reads all of them with Python and compares. It prints
each difference, and ends with an error when one of them has no reason in
EXPLAINED.

Pharo also does a part of it with a planted fault, for each fault of
EmailPlantedFault, in a directory with its name. The last step must find
differences there: otherwise the comparison is not worth much.
"""

import argparse
import base64
import collections
import datetime
import json
import pathlib
import random
import sys
import warnings
from email import message_from_bytes, policy
from email.headerregistry import Address, Group
from email.message import EmailMessage

ROOT = pathlib.Path(__file__).resolve().parent.parent
READING = policy.default

# A word list for each script, with the charsets that can write it.
SCRIPTS = [
    ("plan letter meeting tomorrow yes no", ["us-ascii", "utf-8", "iso-8859-1"]),
    ("été garçon naïve Straße mañana œuvre", ["windows-1252", "iso-8859-15", "utf-8"]),
    ("zażółć gęślą jaźń příliš žluťoučký", ["iso-8859-2", "windows-1250", "utf-8"]),
    ("Καλημέρα κόσμε γράμμα αύριο", ["iso-8859-7", "windows-1253", "utf-8"]),
    ("Привет мир письмо завтра", ["koi8-r", "windows-1251", "iso-8859-5", "utf-8"]),
    ("שלום עולם מכתב", ["windows-1255", "utf-8"]),
    ("مرحبا بالعالم رسالة", ["windows-1256", "iso-8859-6", "utf-8"]),
    ("สวัสดี จดหมาย", ["tis-620", "utf-8"]),
    ("こんにちは 世界 手紙 カタカナ", ["iso-2022-jp", "shift_jis", "euc-jp", "utf-8"]),
    ("你好 世界 信件 明天", ["gb2312", "gbk", "gb18030", "hz", "big5", "utf-8"]),
    ("안녕하세요 세계 편지", ["euc-kr", "iso-2022-kr", "utf-8"]),
    ("नमस्ते दुनिया पत्र", ["utf-8", "utf-7"]),
    ("😀 👩‍👩‍👧 𝄞 🇫🇷 ✉️", ["utf-8", "utf-7"]),
]
CORPORA = ["data/mime4j/*/*.msg", "data/cpython/*.txt"]

# Why the two projects read some of the test messages in another way. Each line
# is a file, a part and what differs there: a line that is no longer needed is
# an error. The random messages have no exception.
EXPLAINED = {
    "The name of an address is only in a comment, as in `ana@example.org (Ana)`. RFC 5322, 3.4 tells of this old"
    " form. Python gives no name.": """
        mimetools-testmsgs/german.msg message from
        mimetools-testmsgs/not-mime.msg message from
        mimetools-testmsgs/ak-0696.msg message.2.1 from
        mimetools-testmsgs/mp-msg-rfc822.msg message.2.1 from
        cpython/msg_01.txt message from
        cpython/msg_02.txt message.3.1.1 from
        cpython/msg_02.txt message.3.2.1 from
        cpython/msg_02.txt message.3.3.1 from
        cpython/msg_02.txt message.3.4.1 from
        cpython/msg_02.txt message.3.5.1 from
        cpython/msg_03.txt message from
        cpython/msg_04.txt message from
        cpython/msg_06.txt message from
        cpython/msg_06.txt message.1 from
        cpython/msg_14.txt message from
        cpython/msg_20.txt message from
        cpython/msg_27.txt message from, to
        cpython/msg_29.txt message from
        cpython/msg_44.txt message from
    """,
    "Two delimiters follow each other. There is an empty part between them (RFC 2046, 5.1.1: a part can be without"
    " header and without text). Python takes them as one.": """
        mimetools-testmsgs/2002_06_12_doublebound.msg message number of parts
        mimetools-testmsgs/double-bound.msg message number of parts
        cpython/msg_37.txt message number of parts
    """,
    "The first delimiter is followed at once by the last one. The part between them is empty (RFC 2046, 5.1.1)."
    " Python gives it the text after the multipart.": """
        testmsgs/multipartemptypart.msg message.1 content, text
    """,
    "No line has the boundary, or the lines belong to a multipart around it that has the same one. The part is still a multipart (RFC 2046, 5.1), and it is empty; its text stays in the"
    " preamble. Python makes a text of it.": """
        mimetools-testmsgs/badbound.msg message parts, content
        testmsgs/multipartnopart.msg message parts, content
        testmsgs/missing-boundary.msg message parts, content
        testmsgs/missing-inner-start-boundary.msg message.2 parts, content
        testmsgs/missing-inner-boundary.msg message.2 parts, content
        cpython/msg_15.txt message.1 parts, content
        cpython/msg_17.txt message parts, content
        cpython/msg_31.txt message parts, content
        cpython/msg_39.txt message.1.1 parts, content
        cpython/msg_42.txt message.2.1 parts, content
    """,
    "The parameter boundary ends with spaces, which RFC 2046, 5.1.1 forbids. It also says that spaces at the end of"
    " a delimiter were added on the way and do not count, so a line without them is a delimiter too.": """
        testmsgs/weird-boundary.msg message number of parts
        testmsgs/very-long-boundary.msg message number of parts
        testmsgs/very-very-long-boundary.msg message number of parts
    """,
    "More text follows the boundary on its line. A reader must only look at the start of the line (RFC 2046, 5.1.1)."
    " Python wants nothing else there.": """
        testmsgs/ending-boundaries.msg message parts, content
    """,
    "A multipart or a message is in base64. RFC 2045, 6.4 forbids that, and programs do it: the parts are read."
    " Python leaves the base64 as a text.": """
        mimetools-testmsgs/multi-2gifs-base64.msg message.1 parts, type, from, to, date, subject, content, text
        testmsgs/base64encoded-rfc822message.msg message.1 content, text
        testmsgs/base64encoded-rfc822message-nested.msg message.1 parts, type, subject, content, text
        testmsgs/bad-newlines-multiple-parts-base64.msg message.1 parts, type, content, text
    """,
    "Spaces before the colon of a field are an old form that a program must read (RFC 5322, 4.5). Python ends the"
    " header there.": """
        testmsgs/obsolete.msg message date, subject, content, text
    """,
    "The last delimiter is missing. The line end that belongs to a delimiter (RFC 2046, 5.1.1) is then not there"
    " either, and the text keeps its last line end. Python takes one away.": """
        mimetools-testmsgs/jt-0498.msg message.2.1 content, text
        mimetools-testmsgs/multi-bad.msg message.1 content, text
    """,
    "Spaces at the end of a line of quoted-printable were added on the way, and must go (RFC 2045, 6.7, rule 3)."
    " Python keeps them at the end of the text.": """
        cpython/msg_15.txt message.2 content, text
    """,
    "Bytes that are not ASCII are in a text that says us-ascii. They are read as windows-1252. Python puts a mark"
    " for each one.": """
        mimetools-testmsgs/infinite.msg message text
    """,
    "The name of a file is an encoded word without quotes. RFC 2047, 5 forbids that, and programs do it. Python gives"
    " no name.": """
        mimetools-testmsgs/russian.msg message name
        testmsgs/russian-headers.msg message name
    """,
    "The name of a file has backslashes before letters, and encoded words inside. The backslashes of a path of"
    " Windows stay, and the encoded words are read. Python drops the first and reads only a part of the others.": """
        mimetools-testmsgs/multi-2evil.msg message.2 name
    """,
    "The address is `<>`. Python gives the angle brackets.": """
        cpython/msg_43.txt message from
    """,
    "A message/delivery-status is a list of fields (RFC 3464, 2.1), and a message/external-body has only a header"
    " (RFC 2046, 5.2.3). Here both have contents like any other type. Python makes messages of them.": """
        cpython/msg_16.txt message.2 number of parts
        cpython/msg_36.txt message.2.1 number of parts
        cpython/msg_36.txt message.2.2 number of parts
        cpython/msg_43.txt message.2 number of parts
    """,
}


# What a message has. EmailDescriber does the same in Pharo.


def describe(part, is_message=False):
    found = {"type": part.get_content_type()}
    if is_message:
        found["fields"] = describe_fields(part)
    name = file_name(part)
    if name:
        found["name"] = name
    if part.is_multipart():
        inside = part.get_content_maintype() == "message"
        found["parts"] = [describe(each, inside) for each in part.get_payload()]
        return found
    content = part.get_payload(decode=True) or b""
    found["content"] = base64.b64encode(content).decode()
    if part.get_content_maintype() == "text":
        found["text"] = decode(content, part.get_content_charset("us-ascii"))
    return found


def describe_fields(message):
    found = {}
    if message["subject"] is not None:
        found["subject"] = clean(str(message["subject"]))
    for name in ("from", "to", "cc"):
        fields = message.get_all(name, [])
        if fields:
            found[name] = [describe_group(group) for field in fields for group in field.groups]
    if message["date"] is not None:
        found["date"] = seconds(message["date"].datetime)
    return found


def describe_group(group):
    addresses = [[clean(each.display_name), clean(each.addr_spec)] for each in group.addresses]
    if group.display_name is None and len(addresses) == 1:
        return addresses[0]
    return [clean(group.display_name or ""), addresses]


def clean(text):
    """Python leaves UTF-8 in a header as it is: one half of a surrogate pair for each byte (RFC 6532)."""
    return text.encode("utf-8", "surrogateescape").decode("utf-8", "replace")


def seconds(moment):
    if moment is None:
        return None
    if moment.tzinfo is None:
        moment = moment.replace(tzinfo=datetime.timezone.utc)
    return int(moment.timestamp())


def file_name(part):
    for field, parameter in (("content-disposition", "filename"), ("content-type", "name")):
        value = part[field]
        if value is not None and value.params.get(parameter):
            return clean(value.params[parameter])
    return None


def decode(content, charset):
    try:
        text = content.decode(charset, "replace")
    except LookupError:
        text = content.decode("us-ascii", "replace")
    return same_lines(text)


def same_lines(text):
    return text.replace("\r\n", "\n").replace("\r", "\n")


def read(data):
    return describe(message_from_bytes(data, policy=READING), True)


def defects(data):
    """What is not right in the message, for Python.

    It does not know that a header can be in UTF-8 (RFC 6532), so what it says of the bytes of such a field does not
    count. In a field that is ASCII, the same defect is a letter that was cut between two encoded words.
    """
    found = []
    for part in message_from_bytes(data, policy=READING).walk():
        found += [type(defect).__name__ for defect in part.defects]
        for (_, raw), value in zip(part.raw_items(), part.values()):
            names = [type(defect).__name__ for defect in value.defects]
            found += [name for name in names if raw.isascii() or name != "UndecodableBytesDefect"]
    return found


# Random messages, and what each one must have.


class Writer:
    def __init__(self, seed):
        self.random = random.Random(seed)
        self.boundaries = []

    def words(self, least, most, script=None):
        words, _ = script or self.random.choice(SCRIPTS)
        words = words.split()
        return " ".join(self.random.choice(words) for _ in range(self.random.randint(least, most)))

    def text(self, script):
        lines = []
        for _ in range(self.random.randint(0, 8)):
            kind = self.random.randrange(8)
            line = self.words(1, 40 if kind == 0 else 12, script)
            if kind == 1:
                line = self.random.choice(["--", "-- ", "From ", ".", "=", " ", "--=="]) + line
            elif kind == 2:
                line += self.random.choice([" ", "=", "\t", "=20", " ."])
            elif kind == 3:
                line = ""
            elif kind == 4 and self.boundaries:
                line += " --" + self.random.choice(self.boundaries)
            lines.append(line)
        return "".join(line + "\n" for line in lines)

    def address(self):
        name = self.random.choice(["", self.words(1, 3), 'Ana "the first" Li', "Li, Ana", "Ana (home)"])
        local = self.random.choice(["ana", "bo.li", "c+list", "d_e-f"])
        domain = self.random.choice(["example.org", "example.com", "mail.example.org"])
        return Address(name, local, domain), [name, f"{local}@{domain}"]

    def addresses(self):
        pairs = [self.address() for _ in range(self.random.randint(1, 5))]
        values, found = [each[0] for each in pairs], [each[1] for each in pairs]
        if self.random.randrange(8) == 0:
            pairs = [self.address() for _ in range(self.random.randint(0, 3))]
            name = self.words(1, 2, SCRIPTS[0])
            values.append(Group(name, tuple(each[0] for each in pairs)))
            found.append([name, [each[1] for each in pairs]])
        return values, found

    def leaf(self, in_message):
        part = EmailMessage(policy=self.policy)
        named = not in_message and self.random.randrange(3) > 0
        if self.random.randrange(3) == 0:
            size = self.random.choice([0, 1, 2, 3, 56, 57, 58, 500, 3000])
            content = self.random.randbytes(size)
            kind = self.random.choice(["application/octet-stream", "image/png", "audio/ogg"])
            part.set_content(content, *kind.split("/"))
            found = {"type": kind, "content": base64.b64encode(content).decode()}
        else:
            script = self.random.choice(SCRIPTS)
            text = self.text(script)
            charset = self.random.choice(script[1])
            subtype = self.random.choice(["plain", "plain", "html", "csv"])
            transfer = self.random.choice([None, None, "base64", "quoted-printable"])
            part.set_content(text, subtype=subtype, charset=charset, cte=transfer)
            found = {"type": "text/" + subtype, "text": text or "\n"}
        if named:
            name = self.words(1, 8) + self.random.choice([".txt", ".tar.gz", "", "; x=1.txt", '"q".txt', "%41.txt"])
            part.add_header("Content-Disposition", self.random.choice(["attachment", "inline"]), filename=name)
            found["name"] = name
        return part, found

    def part(self, depth, in_message=False):
        kind = self.random.randrange(10)
        if depth == 0 or kind < 5:
            return self.leaf(in_message)
        part = EmailMessage(policy=self.policy)
        if kind == 5 and not in_message:
            message, found = self.message(depth - 1)
            part.set_content(message)
            return part, {"type": "message/rfc822", "parts": [found]}
        subtype = self.random.choice(["mixed", "alternative", "related", "parallel"])
        boundary = f"part-{len(self.boundaries) + 1}"
        self.boundaries.append(boundary)
        pairs = [self.part(depth - 1) for _ in range(self.random.randint(1, 4))]
        part["Content-Type"] = "multipart/" + subtype
        part.set_boundary(boundary)
        part.set_payload([each[0] for each in pairs])
        return part, {"type": "multipart/" + subtype, "parts": [each[1] for each in pairs]}

    def message(self, depth):
        message, found = self.part(depth, True)
        fields = {}
        if self.random.randrange(20):
            subject = self.words(1, 25)
            message["Subject"] = fields["subject"] = subject
        for name in ("From", "To", "Cc"):
            if name == "From" or self.random.randrange(2):
                values, fields[name.lower()] = self.addresses()
                message[name] = values
                if name == "From" and len(values) > 1:
                    message["Sender"] = values[0]
        zone = datetime.timezone(datetime.timedelta(minutes=self.random.randrange(-12 * 60, 14 * 60, 15)))
        moment = datetime.datetime.fromtimestamp(self.random.randrange(0, 4_000_000_000), zone)
        message["Date"] = moment
        fields["date"] = seconds(moment)
        if "MIME-Version" not in message:
            message["MIME-Version"] = "1.0"
        return message, {**found, "fields": fields}

    def write(self):
        self.boundaries.clear()
        self.policy = self.random.choice([policy.SMTP, policy.default, policy.SMTPUTF8])
        message, found = self.message(self.random.randint(0, 4))
        return message.as_bytes(), found


def write(directory, count, seed):
    writer = Writer(seed)
    lost = collections.Counter()
    with open(directory / "python-written.jsonl", "w", encoding="utf-8") as lines:
        written = 0
        while written < count:
            try:
                data, found = writer.write()
            except Exception as error:
                lost[f"Python cannot write it: {type(error).__name__}"] += 1
                continue
            wrong = [difference[0] for difference in compare(found, read(data))] or defects(data)
            if wrong:
                lost[f"Python reads them in another way: {wrong[0]}"] += 1
                continue
            written += 1
            line = {"name": f"python {written}", "message": base64.b64encode(data).decode(), "found": found}
            lines.write(json.dumps(line, ensure_ascii=False) + "\n")
    print(f"{written} messages written with the seed {seed}.")
    for reason, times in lost.most_common():
        print(f"  {times} others are left out. {reason}")


# Comparing.


def compare(expected, actual, place="message"):
    """Give a kind, a place and the two values, for each difference.

    The writers do not say the bytes of a text, so only the text is compared then.
    """
    for key in actual.keys() - expected.keys() - {"content"}:
        yield key, place, None, actual[key]
    for key, value in expected.items():
        other = actual.get(key)
        if key == "parts":
            if len(value) != len(other or []):
                yield "number of parts", place, len(value), len(other or [])
            else:
                for index, (one, two) in enumerate(zip(value, other), 1):
                    yield from compare(one, two, f"{place}.{index}")
        elif key == "fields":
            yield from compare(value, other or {}, place)
        elif value != other:
            yield key, place, value, other


def lines_of(path):
    with open(path, encoding="utf-8") as lines:
        for line in lines:
            yield json.loads(line)


def differences(directory, results):
    """Give the name of a message and a difference, for all messages in the results of Pharo."""
    written = {line["name"]: line["found"] for line in lines_of(directory / "python-written.jsonl")}
    counts = collections.Counter()
    for line in lines_of(results / "pharo-read.jsonl"):
        name = line["name"]
        if not line["same"]:
            yield name, ("other bytes when it is written again", "message", None, None)
        if name in written:
            counts["written by Python and read by Pharo"] += 1
            expected = written[name]
            if line["faults"]:
                yield name, ("faults", "message", [], line["faults"])
        else:
            counts["test messages read by both"] += 1
            path = next(path for pattern in CORPORA for path in ROOT.glob(pattern) if path.match(name))
            expected = read(path.read_bytes())
        for difference in compare(expected, line["found"]):
            yield name, difference
    for line in lines_of(results / "pharo-written.jsonl"):
        counts["written by Pharo and read by Python"] += 1
        data = base64.b64decode(line["message"])
        if found := defects(data):
            yield line["name"], ("defects", "message", [], found)
        for difference in compare(line["found"], read(data)):
            yield line["name"], difference
    print(", ".join(f"{count} {kind}" for kind, count in counts.items()))


def explained_differences():
    for lines in EXPLAINED.values():
        for line in lines.strip().splitlines():
            name, place, kinds = line.split(None, 2)
            for kind in kinds.split(", "):
                yield name, place, kind


def check(directory):
    explained = set(explained_differences())
    used = set()
    unexplained = 0
    for name, (kind, place, expected, actual) in differences(directory, directory):
        if (name, place, kind) in explained:
            used.add((name, place, kind))
            continue
        unexplained += 1
        if unexplained <= 50:
            print(f"{name}, {place}, {kind}:\n  {str(expected)[:300]!r}\n  {str(actual)[:300]!r}")
    for unused in sorted(explained - used):
        print("No longer a difference:", *unused)
    print(f"{len(used)} differences with a reason, {unexplained} without")
    right = not unexplained and explained == used
    planted = [path for path in sorted(directory.iterdir()) if path.is_dir()]
    if not planted:
        print("There is no planted fault")
    for path in planted:
        found = [name for name, (kind, place, *_) in differences(directory, path) if (name, place, kind) not in explained]
        print(f"The planted fault {path.name} is " + (f"found in {len(set(found))} messages" if found else "NOT FOUND"))
        right = right and bool(found)
    return 0 if right and planted else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("step", choices=["write", "check"])
    parser.add_argument("directory", type=pathlib.Path)
    parser.add_argument("--count", type=int, default=5000)
    parser.add_argument("--seed", type=int, default=112)
    options = parser.parse_args()
    warnings.simplefilter("ignore")
    if options.step == "write":
        options.directory.mkdir(parents=True, exist_ok=True)
        write(options.directory, options.count, options.seed)
        return 0
    return check(options.directory)


if __name__ == "__main__":
    sys.exit(main())
