# -*- coding: utf-8 -*-
import os
import sys
ROOT = "C:/Users/Salar_vljd/Desktop/1/Test-P1"
from dputils import git, git_tracked, git_untracked_notignored, read_lines, write_file
def write_01a():
    ls = sorted(git_tracked())
    un = sorted(git_untracked_notignored())
    out = []
    out.append("TRACKED FILES (" + str(len(ls)) + ")")
    out.append("=" * 40)
    out += ls
    out.append("")
    out.append("UNTRACKED NOT-IGNORED FILES (" + str(len(un)) + ")")
    out.append("=" * 40)
    out += un
    out_path = "C:/Users/Salar_vljd/Desktop/1/Test-P1/docs/cleanup/raw/01a-tracked-files.txt"
    write_file(out_path, chr(10).join(out))

write_01a()
