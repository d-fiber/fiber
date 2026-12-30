#!/usr/bin/env python3
"""Fails when a tracked file, or its path, names a private repository of d-fiber.

The names are kept as SHA-256 digests, so this public repository never spells
them. A word of a file is lower-cased and split on `_`; every run of
consecutive parts is checked, so `fiber_x_test` is checked as `fiber_x` too.
A name that is also a common word is only checked after `d-fiber/`. The
public packages of PUBLIC extend a private name and are left out.

To add a name, append the digest that this prints:

    printf '%s' 'fiber_x' | shasum -a 256
    printf '%s' 'd-fiber/x' | shasum -a 256
"""

import hashlib
import re
import subprocess
import sys

PRIVATE = {
    "1748293787a04c9274e30db3e91c7a4d3e56da4c372d8c9ec81e06af5a149c50",
    "3e5c2fecf59dc55961feb2701211cc0b76a9e8290acbfdb0bd33f96586a2bced",
    "646994a1230ffacf992892833a8bcb0f72b2fb85f09e5df4dfe1b800ae243036",
    "7f5e21bb562695877b634d6eb339e2fc14ad84fff0fe2a1727135069f052e692",
    "33a75a1a1f7eb7904252c06743c550376aa0a8160ff9a4f70c1d8359119f1b02",
    "3a02c0062965a5282392ad2caad7e2f9ca10326c101138dc3ba19f702f618199",
    "6995afd28d97726d109bbcf3fcfc8658b408c167810f157bacd2cea734c93328",
    "518213141fc2bda43fdc46dea73c69c616835bfefc63f7e8dea6ad6a61b3a7bb",
    "ded2d06577abec1200450627c1753ae9d4c15676f99800bb8fddcdc4c4def65d",
    "9e3b041fcb4350ff139ca2c3c36ed327376dd8190e771588239a8807ae40c6f7",
    "5605da874b3dd061e3fd6cf6d691cebb756ae1fcfa687301624c18458e9c01f7",
    "5cc54eff95dc45f8fe7c52338f6528be12de40c04ce0a8d66c9061055e8d1cba",
    "d791c5d91500c248aedcf65065fb7191ee40559f3f347e3b61d1050c59816594",
    "2bfbd9af66c0bb3f04dea17d82c653e3b3ea18c1076b89dacd9cef170e164d80",
    "b0222872860ac64ed94d0e1c0a0b0e7fb039ffdb95a7fbeaec4d88c614c879b2",
    "f15cb75deffba4ec02fbe59872bf67c7c930ed3ba817a56ff766b98d879cfee1",
}

PUBLIC = ["fiber_opaldb_dart", "fiber_scribe_services", "fiber_scribe_backend"]

WORD = re.compile(r"[a-z0-9_]+")
QUALIFIED = re.compile(r"d-fiber/([a-z0-9_.-]+)")


def digest(text):
    return hashlib.sha256(text.encode()).hexdigest()


def candidates(line):
    lowered = line.lower()
    for name in PUBLIC:
        lowered = re.sub(r"(?<![a-z0-9_])" + name + r"(?![a-z0-9_])", " ", lowered)
    for match in QUALIFIED.finditer(lowered):
        name = match.group(1).rstrip(".")
        if name.endswith(".git"):
            name = name[: -len(".git")]
        yield "d-fiber/" + name
    for word in WORD.findall(lowered):
        parts = [part for part in word.split("_") if part]
        for start in range(len(parts)):
            for end in range(start + 1, len(parts) + 1):
                yield "_".join(parts[start:end])


def findings(path, text):
    for number, line in enumerate(text.splitlines(), start=1):
        for candidate in set(candidates(line)):
            if digest(candidate) in PRIVATE:
                yield f"{path}:{number}: names a private repository"
                break


def main():
    listed = subprocess.run(["git", "ls-files", "-z"], capture_output=True, check=True).stdout
    paths = [path for path in listed.decode().split("\0") if path]
    found = []
    for path in paths:
        if any(True for _ in findings(path, path)):
            found.append(f"{path}: its path names a private repository")
        try:
            with open(path, "rb") as file:
                data = file.read()
        except OSError:
            continue
        if b"\0" in data:
            continue
        found.extend(findings(path, data.decode("utf-8", "replace")))
    for line in found:
        print(line, file=sys.stderr)
    if found:
        print(f"{len(found)} line(s) name a private repository.", file=sys.stderr)
        return 1
    print(f"No private repository is named in the {len(paths)} tracked files.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
