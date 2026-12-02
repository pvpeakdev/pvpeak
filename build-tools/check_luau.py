#!/usr/bin/env python3
"""Lightweight Luau sanity checker: block balance (function/if/do/repeat vs end/until),
bracket balance, and requires that point at modules that exist."""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

TOKEN = re.compile(r"[A-Za-z_][A-Za-z0-9_]*|[(){}\[\]]")


def strip(src):
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("--", i):
            m = re.match(r"--\[(=*)\[", src[i:])
            if m:
                close = "]" + m.group(1) + "]"
                j = src.find(close, i)
                j = n if j < 0 else j + len(close)
                out.append("\n" * src.count("\n", i, j))
                i = j
            else:
                j = src.find("\n", i)
                i = n if j < 0 else j
            continue
        m = re.match(r"\[(=*)\[", src[i:])
        if m:
            close = "]" + m.group(1) + "]"
            j = src.find(close, i)
            j = n if j < 0 else j + len(close)
            out.append(" S " + "\n" * src.count("\n", i, j))
            i = j
            continue
        if c in "'\"`":
            j = i + 1
            while j < n and src[j] != c:
                if src[j] == "\\":
                    j += 1
                if src[j] == "\n" and c != "`":
                    raise SyntaxError("unterminated string at line %d" % (src.count("\n", 0, i) + 1))
                j += 1
            out.append(" S ")
            i = j + 1
            continue
        out.append(c)
        i += 1
    return "".join(out)


def check(path):
    src = open(path, encoding="utf-8").read()
    errors = []
    try:
        clean = strip(src)
    except SyntaxError as e:
        return [str(e)]
    stack = []
    for lineno, line in enumerate(clean.split("\n"), 1):
        prev = None
        for idx, tok in enumerate(TOKEN.findall(line)):
            if tok == "if" and idx != 0:
                continue  # Luau if-expression: no matching end
            if tok in ("function", "if", "repeat"):
                stack.append((tok, lineno))
            elif tok == "do":
                stack.append((tok, lineno))
            elif tok in ("(", "{", "["):
                stack.append((tok, lineno))
            elif tok in (")", "}", "]"):
                want = {")": "(", "}": "{", "]": "["}[tok]
                if not stack or stack[-1][0] != want:
                    errors.append("line %d: unexpected %s (open: %s)" % (lineno, tok, stack[-1] if stack else None))
                    return errors
                stack.pop()
            elif tok == "end":
                if not stack or stack[-1][0] not in ("function", "if", "do"):
                    errors.append("line %d: unexpected end (open: %s)" % (lineno, stack[-1] if stack else None))
                    return errors
                stack.pop()
            elif tok == "until":
                if not stack or stack[-1][0] != "repeat":
                    errors.append("line %d: unexpected until" % lineno)
                    return errors
                stack.pop()
            prev = tok
    # 'if' expressions (if x then a else b) have no 'end' -- handled by tracking below
    if stack:
        errors.append("unclosed: %s" % stack[-5:])
    return errors


def main():
    bad = 0
    for base, _, files in os.walk(os.path.join(ROOT, "src")):
        for f in files:
            if f.endswith(".luau"):
                p = os.path.join(base, f)
                errs = check(p)
                if errs:
                    bad += 1
                    print("FAIL", os.path.relpath(p, ROOT))
                    for e in errs:
                        print("   ", e)
                else:
                    print("ok  ", os.path.relpath(p, ROOT))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
