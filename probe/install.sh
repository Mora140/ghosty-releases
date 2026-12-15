#!/bin/sh
# Ghostly for a-Shell (free on the App Store). Paste into a-Shell and press Return:
#   curl -fsSL https://raw.githubusercontent.com/Mora140/ghosty-releases/phone-next/probe/install.sh | sh
# It puts Ghostly's installer (ghostly-72259d65802d.zip, checked against SHA256 below) in
# Documents/.ghostly/app and the ghostly command in Documents/bin, where
# a-Shell looks for commands, then starts it. Run it again to update.
#
# a-Shell's sh without -c is dash, so a piped script runs as it is. No exit
# (it could close a-Shell's window), no cd (the terminal would stay where it
# went), no python3 -c (a-Shell joins and splits a command's arguments
# again), no heredoc into cat (cat reads the terminal instead and the line
# hangs). Where raw.githubusercontent.com is blocked, slow, or does not have
# the file yet, the same file comes from jsDelivr (a 404 for a zip it has not
# cached yet moves on to the next copy too); a download that stalls is cut off
# (--max-time, --speed-limit). Every copy is checked against SHA256 before
# anything in it runs.
SHA256=72259d65802dfd91b9cf997987da7ff016aff2ac1da640b8667fe2bb39e87c32
ZIP=ghostly-72259d65802d.zip
BRANCH=phone-next
BASES="https://raw.githubusercontent.com/Mora140/ghosty-releases/$BRANCH https://cdn.jsdelivr.net/gh/Mora140/ghosty-releases@$BRANCH https://fastly.jsdelivr.net/gh/Mora140/ghosty-releases@$BRANCH"

DOCS="$HOME/Documents"
WORK="$DOCS/.ghostly/install"
ok=1
installed=0
if [ "$TERM_PROGRAM" != "a-Shell" ]; then
  echo "Ghostly installs from a-Shell, free on the App Store."
  echo "Open a-Shell and paste this line there."
  ok=0
fi
if [ "$ok" = 1 ]; then
  rm -rf "$WORK"
  if ! mkdir -p "$WORK" "$DOCS/bin" 2>/dev/null; then
    echo "Ghostly can't write in a-Shell's Documents folder."
    ok=0
  fi
fi
if [ "$ok" = 1 ]; then
  printf '%s\n' \
    '# Ghostly'"'"'s install line writes this file with printf (build.py turns each' \
    '# line into one printf argument) and runs it once per download: the copy is' \
    '# checked against the SHA-256 the install line carries, then put in place' \
    '# with the `ghostly` command. Nothing in the download runs before that.' \
    '# Arguments: the download, its SHA-256, the done file, the host it came' \
    '# from, the zip'"'"'s name, Documents.' \
    'import hashlib' \
    'import os' \
    'import sys' \
    '' \
    'COMMAND = """#!/usr/bin/env python3' \
    '# The ghostly command, written by Ghostly'"'"'s install line. a-Shell runs files' \
    '# in Documents/bin through the interpreter their first line names.' \
    'import os' \
    'import sys' \
    '' \
    'ZIP = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), ".ghostly", "app", "%s")' \
    '# a-Shell keeps one Python: modules an earlier run loaded are let go first.' \
    'for name in [m for m in sys.modules if m == "ghostly" or m.startswith("ghostly.")]:' \
    '    del sys.modules[name]' \
    'sys.path[:] = [p for p in sys.path if os.sep + ".ghostly" + os.sep + "app" + os.sep not in p]' \
    'sys.path.insert(0, ZIP)' \
    'from ghostly import main' \
    'sys.exit(main.main(sys.argv[1:]))' \
    '"""' \
    '' \
    '' \
    'def put(target, data, mode):' \
    '    tmp = target + ".tmp"' \
    '    with open(tmp, "wb") as f:' \
    '        f.write(data)' \
    '    os.chmod(tmp, mode)' \
    '    os.replace(tmp, target)' \
    '' \
    '' \
    'def main(path, want, done, base, name, docs):' \
    '    host = base.split("://")[-1].split("/")[0]' \
    '    try:' \
    '        with open(path, "rb") as f:' \
    '            data = f.read()' \
    '    except OSError:' \
    '        data = b""' \
    '    if not data:' \
    '        print("%s sent nothing; trying the next." % host)' \
    '        return' \
    '    if hashlib.sha256(data).hexdigest() != want:' \
    '        print("The copy from %s is not the one this install line carries; trying the next." % host)' \
    '        return' \
    '    app = os.path.join(docs, ".ghostly", "app")' \
    '    bin_dir = os.path.join(docs, "bin")' \
    '    try:' \
    '        os.makedirs(app, exist_ok=True)' \
    '        os.makedirs(bin_dir, exist_ok=True)' \
    '        put(os.path.join(app, name), data, 0o644)' \
    '        put(os.path.join(bin_dir, "ghostly"), (COMMAND % name).encode(), 0o755)' \
    '    except OSError:' \
    '        print("Ghostly can'"'"'t write in a-Shell'"'"'s Documents folder.")' \
    '        open(os.path.join(os.path.dirname(done), "nowrite"), "w").close()' \
    '        return' \
    '    for old in os.listdir(app):' \
    '        if old.startswith("ghostly-") and old.endswith(".zip") and old != name:' \
    '            try:' \
    '                os.remove(os.path.join(app, old))' \
    '            except OSError:' \
    '                pass' \
    '    with open(done, "w") as f:' \
    '        f.write(name)' \
    '    print("Ghostly'"'"'s installer is ready.")' \
    '' \
    '' \
    'main(*sys.argv[1:7])' \
    > "$WORK/check.py"
  echo "Downloading Ghostly's installer..."
  for base in $BASES; do
    if [ ! -f "$WORK/done" ] && [ ! -f "$WORK/nowrite" ]; then
      host="${base#*://}"
      host="${host%%/*}"
      rm -f "$WORK/download.zip"
      curl -fsSL --connect-timeout 20 --max-time 180 --speed-limit 2000 --speed-time 20 \
        -o "$WORK/download.zip" "$base/probe/$ZIP"
      got=$?
      if [ "$got" = 0 ]; then
        python3 "$WORK/check.py" "$WORK/download.zip" "$SHA256" "$WORK/done" "$base" "$ZIP" "$DOCS"
      elif [ "$got" = 23 ]; then
        echo "Ghostly can't write in a-Shell's Documents folder."
        : > "$WORK/nowrite"
      elif [ "$got" = 22 ]; then
        echo "$host does not have this installer yet; trying the next."
      elif [ "$got" = 28 ]; then
        echo "$host is too slow right now; trying the next."
      else
        echo "No answer from $host; trying the next."
      fi
    fi
  done
  if [ -f "$WORK/done" ]; then
    installed=1
    echo "Next time, just type ghostly."
    echo ""
  elif [ -f "$WORK/nowrite" ]; then
    echo "Free some space on this iPhone, then paste the line again."
  else
    echo "Couldn't download Ghostly's installer. Check"
    echo "the internet connection and paste the line again."
  fi
  rm -rf "$WORK"
fi
if [ "$installed" = 1 ]; then
  python3 "$DOCS/bin/ghostly" probe
fi
