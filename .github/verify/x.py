"""Print the n-th fenced code block after a heading, exactly as the README has it."""
import re, sys
s = open(sys.argv[1], encoding="utf-8").read()
i = s.index("\n" + sys.argv[2])
out = []
cur = None
for line in s[i:].splitlines():
    m = re.match(r"^( *)```(\w*)\s*$", line)
    if m and cur is None: cur, ind = [], len(m[1])
    elif m: out.append("\n".join(l[ind:] for l in cur)); cur = None
    elif cur is not None: cur.append(line)
sys.stdout.reconfigure(encoding="utf-8", newline="\n")
print(out[int(sys.argv[3])])
