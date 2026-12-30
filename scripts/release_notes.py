#!/usr/bin/env python3
"""The "What's new" part of a release, from RELEASE_NOTES.md.

    release_notes.py RELEASE_NOTES.md <the same file at the previous release>

Prints what is new since the previous release: every paragraph or list entry
that was not in the file then, under its heading. Nothing new: nothing printed.
So the file does not have to be emptied for the next release to start clean.

In the file: comments (<!-- ... -->) are for the writer and never posted, and
everything below a line that reads "<!-- NOT IN THIS RELEASE -->" waits.
"""
import re
import sys

HOLD = re.compile(r"^\s*<!--\s*NOT IN THIS RELEASE\s*-->\s*$", re.I | re.M)
LIMIT = 100000  # GitHub refuses a release body over 125,000 characters


def posted(text):
    text = text.lstrip("\ufeff").replace("\r\n", "\n")
    held = HOLD.search(text)
    if held:
        text = text[: held.start()]
    return re.sub(r"<!--.*?-->", "", text, flags=re.S)


def entries(text):
    """(headings above it, the entry's lines) for each list entry / paragraph."""
    out, heads, entry = [], [], []

    def close():
        if entry:
            out.append((tuple(heads), list(entry)))
            entry.clear()

    for line in posted(text).split("\n"):
        head = re.match(r"^(#+)\s+\S", line)
        if head:
            close()
            depth = len(head.group(1))
            heads[:] = [h for h in heads if h[0] < depth] + [(depth, line.rstrip())]
        elif not line.strip():
            close()
        elif re.match(r"^[-*]\s+", line):
            close()
            entry.append(line.rstrip())
        else:
            entry.append(line.rstrip())
    close()
    return out


def key(entry):
    return re.sub(r"\s+", " ", " ".join(entry)).strip().lower()


def fresh(now, before):
    seen = {key(e) for _, e in entries(before)}
    out, shown = [], ()
    for heads, entry in entries(now):
        if key(entry) in seen:
            continue
        heads = tuple(h for h in heads if h[0] > 1)  # the file's own title stays out
        if heads != shown:
            for i, h in enumerate(heads):
                if i >= len(shown) or shown[: i + 1] != heads[: i + 1]:
                    out += ["", h[1], ""]
            shown = heads
        elif not re.match(r"^[-*]\s", entry[0]):
            out.append("")
        out += entry
    text = re.sub(r"\n{3,}", "\n\n", "\n".join(out)).strip()
    if len(text) > LIMIT:
        text = text[:LIMIT].rsplit("\n", 1)[0] + "\n\n(shortened)"
    return text


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    text = fresh(read(sys.argv[1]), read(sys.argv[2]) if len(sys.argv) > 2 else "")
    if text:
        print(text)
