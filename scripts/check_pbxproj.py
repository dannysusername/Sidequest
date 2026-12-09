"""Parses an old-style (OpenStep) plist and checks every object reference resolves."""
import re
import sys

text = open(sys.argv[1]).read()
text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
text = re.sub(r"^//.*$", "", text, flags=re.M)
pos = 0


def skip():
    global pos
    while pos < len(text) and text[pos].isspace():
        pos += 1


def value():
    global pos
    skip()
    c = text[pos]
    if c == "{":
        pos += 1
        d = {}
        while True:
            skip()
            if text[pos] == "}":
                pos += 1
                return d
            k = value()
            skip()
            assert text[pos] == "=", f"expected = at {pos}: {text[pos-40:pos+40]!r}"
            pos += 1
            d[k] = value()
            skip()
            assert text[pos] == ";", f"expected ; at {pos}: {text[pos-40:pos+40]!r}"
            pos += 1
    if c == "(":
        pos += 1
        arr = []
        while True:
            skip()
            if text[pos] == ")":
                pos += 1
                return arr
            arr.append(value())
            skip()
            if text[pos] == ",":
                pos += 1
    if c == '"':
        pos += 1
        out = []
        while text[pos] != '"':
            if text[pos] == "\\":
                pos += 1
            out.append(text[pos])
            pos += 1
        pos += 1
        return "".join(out)
    m = re.compile(r"[A-Za-z0-9_$./\-+]+").match(text, pos)
    assert m, f"bad token at {pos}: {text[pos:pos+40]!r}"
    pos = m.end()
    return m.group()


root = value()
objs = root["objects"]
ids = set(objs)
missing = []


def walk(v, where):
    if isinstance(v, dict):
        for k, x in v.items():
            walk(x, where + "." + k)
    elif isinstance(v, list):
        for x in v:
            walk(x, where)
    elif isinstance(v, str) and re.fullmatch(r"[0-9A-F]{24}", v) and v not in ids:
        missing.append((where, v))


walk(objs, "objects")
assert root["rootObject"] in ids
print("objects:", len(objs), "missing refs:", missing)
isas = {}
for o in objs.values():
    isas[o["isa"]] = isas.get(o["isa"], 0) + 1
print(isas)
