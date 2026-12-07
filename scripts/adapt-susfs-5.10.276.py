#!/usr/bin/env python3
"""Rebase the pinned SUSFS patch onto Lunaris Linux 5.10.276.

Only patch context changes, never the underlying kernel's upstream fixes.
The build script still requires a complete zero-fuzz dry run before applying.
"""
import pathlib
import re
import sys

def replace_once(text, old, new):
    if text.count(old) != 1:
        raise SystemExit(f"Unexpected SUSFS patch context: {old!r}")
    return text.replace(old, new, 1)

source, dest = map(pathlib.Path, sys.argv[1:])
patch = source.read_text()
parts = re.split(r"(?=^diff --git )", patch, flags=re.M)
seen = set()
for i, part in enumerate(parts):
    if part.startswith("diff --git a/fs/namespace.c b/fs/namespace.c\n"):
        # Linux 5.10.276 also clears MNT_UMOUNT when cloning a mount.
        old = " \tmnt->mnt.mnt_flags &= ~(MNT_WRITE_HOLD|MNT_MARKED|MNT_INTERNAL);\n"
        parts[i] = replace_once(part, old, old.replace("MNT_INTERNAL)", "MNT_INTERNAL|MNT_UMOUNT)"))
        seen.add("namespace")
    elif part.startswith("diff --git a/fs/stat.c b/fs/stat.c\n"):
        # Preserve vfs_getattr() failure handling before touching stat fields.
        hunks = re.split(r"(?=^@@ )", part, flags=re.M)
        for j, hunk in enumerate(hunks):
            if hunk.startswith("@@ -190,12 +254,37 @@"):
                anchor = " \terror = vfs_getattr(&path, stat, request_mask, flags);\n"
                hunk = replace_once(hunk, anchor, anchor + " \tif (error)\n \t\tgoto out_path;\n")
                hunks[j] = replace_once(hunk, "@@ -190,12 +254,37 @@", "@@ -190,14 +254,39 @@")
                seen.add("stat")
        parts[i] = "".join(hunks)
if seen != {"namespace", "stat"}:
    raise SystemExit("Expected both pinned SUSFS compatibility hunks")
dest.parent.mkdir(parents=True, exist_ok=True)
dest.write_text("".join(parts))
print("Adjusted two SUSFS context hunks for Linux 5.10.276.")
