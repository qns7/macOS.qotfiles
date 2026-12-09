#!/usr/bin/env python3
# skhd_bindings.py <skhd folder> — print every binding as one line:
#   file | hotkey | app (or -) | command        (comments stripped, modifiers sorted)
# Used by `tests/run.sh --skhd` to compare old and new bindings exactly.
import sys,os,re
def strip_comment(s):
    q=None; out=''
    for i,c in enumerate(s):
        if q:
            if c==q: q=None
        elif c in '"\'': q=c
        elif c=='#' and (i==0 or s[i-1].isspace()): break
        out+=c
    return out.strip()
def norm_key(k):
    k=k.strip()
    if ' - ' in k or k.endswith('-') or re.search(r'\s-\s',k):
        mods,key=k.rsplit('-',1); m='+'.join(sorted(x.strip() for x in mods.split('+') if x.strip()))
        return f"{m} - {key.strip()}"
    return k
d=sys.argv[1]
for f in sorted(os.listdir(d)):
    block=None
    for raw in open(os.path.join(d,f)):
        s=raw.strip()
        if not s or s.startswith('#'): continue
        if block:
            if s.startswith(']'): block=None; continue
            m=re.match(r'^("[^"]*"|\*)\s*(:|~)\s*(.*)$',s)
            if m: print(f"{f} | {block} | {m.group(1)} | {m.group(2)} {strip_comment(m.group(3))}".rstrip()); continue
            print("UNPARSED",f,s); continue
        if s.startswith('.'): print(f"{f} | {strip_comment(s)}"); continue
        m=re.match(r'^(.+?)\s*\[\s*(#.*)?$',s)
        if m and ':' not in m.group(1): block=norm_key(m.group(1)); continue
        m=re.match(r'^(.+?)\s:\s?(.*)$',s)
        if m: print(f"{f} | {norm_key(m.group(1))} | - | {strip_comment(m.group(2))}"); continue
        if s.startswith('"') or s.startswith('.blacklist') : print(f"{f} | {s}"); continue
        print("UNPARSED",f,s)
