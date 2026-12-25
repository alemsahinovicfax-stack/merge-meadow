"""Resolve conflict hunks of one file with a Python function: python resolve_custom.py <file> <module_func>
The function is looked up in resolvers.py as RESOLVERS[<key>] and gets (index, ours, theirs) as
strings (\n newlines, no trailing CR) and returns the replacement text. Keeps BOM and CRLF."""
import re
import sys
import importlib.util

path, key = sys.argv[1], sys.argv[2]
spec = importlib.util.spec_from_file_location("resolvers", __file__.replace("resolve_custom.py", "resolvers.py"))
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
fn = mod.RESOLVERS[key]

raw = open(path, "rb").read()
bom = raw.startswith(b"\xef\xbb\xbf")
s = raw.decode("utf-8-sig")
crlf = "\r\n" in s
s = s.replace("\r\n", "\n")
pat = re.compile(r"<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n", re.S)
count = [0]


def sub(m):
    i = count[0]
    count[0] += 1
    return fn(i, m.group(1), m.group(2))


s = pat.sub(sub, s)
assert "<<<<<<< " not in s and ">>>>>>> " not in s, "unresolved markers left"
if crlf:
    s = s.replace("\n", "\r\n")
out = s.encode("utf-8")
if bom:
    out = b"\xef\xbb\xbf" + out
open(path, "wb").write(out)
print(path, count[0], "hunks")
