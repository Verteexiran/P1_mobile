# -*- coding: utf-8 -*-
import os
import subprocess
ROOT = "C:/Users/Salar_vljd/Desktop/1/Test-P1"
def git(*args):
    return subprocess.run(["git"] + list(args), cwd=ROOT, capture_output=True, text=True).stdout
def read_lines(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read().splitlines()
def write_file(path, text):
    with open(path, "w", encoding="utf-8", newline=chr(10)) as f:
        f.write(text)
def git_tracked():
    return git("ls-files").splitlines()
def git_untracked_notignored():
    return git("ls-files", "--others", "--exclude-standard").splitlines()
def ensure_dir(path):
    os.makedirs(path, exist_ok=True)
