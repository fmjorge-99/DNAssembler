#!/usr/bin/env bash
#
# macOS launcher. Double-click in Finder.
#
# If double-clicking does nothing, open Terminal and run this file with bash:
#     bash DNAssembler.command
# That works whatever the file's permissions are, and it repairs them so the
# double-click works from then on.
#
SCRIPT="$0"
case "$SCRIPT" in /*) ;; *) SCRIPT="$PWD/$SCRIPT" ;; esac
HERE="$(dirname "$SCRIPT")"
SELF="$(basename "$SCRIPT")"
cd "$HERE" || exit 1

# The distribution keeps the machinery in files/ so that opening the folder
# shows what to run rather than what the tool is made of. The working tree
# has app.py at the top level. Both are handled here; User/ stays where it
# is and the application finds it either way.
APPDIR="$HERE"
[ -f "$HERE/files/app.py" ] && APPDIR="$HERE/files"

if [ ! -f "$APPDIR/app.py" ]; then
  printf '\n  [X] app.py was not found beside this launcher, nor in files/.\n'
  printf '      The folder looks incomplete: copy the whole distribution,\n'
  printf '      not just this file.\n\n'
  printf '  Press return to close.'
  read -r _
  exit 1
fi

printf '\n'
printf '  ================================================================\n'
printf '     DNAssembler\n'
printf '     Assembly and annotation of plasmids, amplicons\n'
printf '     and prokaryotic genomes, and metagenomic surveys\n'
printf '  ================================================================\n\n'

fail() { printf '\n  [X] %s\n\n' "$1"; printf '  Press return to close.'; read -r _; exit 1; }

# ------------------------------------------------- make this copy runnable --
# Neither the executable bit nor the absence of a quarantine flag survives the
# trip to a Mac: a USB stick formatted exFAT or FAT32 stores no Unix
# permissions at all, and a folder that arrived over the network or in a zip is
# quarantined by Gatekeeper. Both are repaired here, once, so the next
# double-click works without anyone having to know about chmod.
if [ ! -x "$SELF" ] || [ -n "$(xattr -p com.apple.quarantine "$SELF" 2>/dev/null)" ]; then
  chmod +x "$SELF" 2>/dev/null
  chmod +x "$APPDIR"/setup/*.sh 2>/dev/null
  xattr -cr . 2>/dev/null

  if [ -x "$SELF" ]; then
    printf '  [i] Permissions repaired. From now on you can just double-click\n'
    printf '      DNAssembler.command in Finder.\n\n'
  else
    printf '  [!] This folder is on a volume that cannot store permissions,\n'
    printf '      which is normal for a USB stick formatted exFAT or FAT32.\n'
    printf '      Everything below will still run, but Finder will not be able\n'
    printf '      to launch this file by double-click while it lives here.\n'
    printf '      Copy the folder to the Mac itself, for example to the Desktop,\n'
    printf '      and run it once from there to fix that permanently.\n\n'
  fi
fi

# --------------------------------------------------------------- find python --
PY=""
for candidate in python3 python3.12 python3.11 python3.10; do
  if command -v "$candidate" >/dev/null 2>&1; then PY="$(command -v "$candidate")"; break; fi
done
[ -n "$PY" ] || PY="$(ls -1 "$HOME"/miniforge3/bin/python3 2>/dev/null | head -1)"

if [ -z "$PY" ]; then
  fail "Python 3 was not found.
      Install it with:  brew install python
      or from https://www.python.org/downloads/macos/
      then run this again."
fi

PYVER="$("$PY" -c 'import sys; print("%d.%d" % sys.version_info[:2])')"
case "$PYVER" in
  3.9|3.10|3.11|3.12|3.13) : ;;
  *) fail "Python $PYVER is too old. Version 3.9 or newer is required." ;;
esac
printf '  [i] Python %s: %s\n' "$PYVER" "$PY"

# ------------------------------------------------------- python packages ------
if ! "$PY" -c 'import streamlit, plotly, pandas, numpy, Bio' >/dev/null 2>&1; then
  printf '  [i] Installing the Python packages this tool needs (one time)...\n\n'
  "$PY" -m pip install --quiet --upgrade pip 2>/dev/null
  if ! "$PY" -m pip install --quiet streamlit plotly matplotlib pandas numpy biopython; then
    # Apple's system Python and Homebrew Python refuse global installs
    printf '  [i] Retrying with --user ...\n'
    "$PY" -m pip install --quiet --user streamlit plotly matplotlib pandas numpy biopython || \
      fail "Package installation failed. Try by hand:
      $PY -m pip install --user streamlit plotly matplotlib pandas numpy biopython"
  fi
  printf '  [i] Python packages installed.\n'
else
  printf '  [i] Python packages OK.\n'
fi

# --------------------------------------------------- bioinformatics toolchain -
if [ ! -x "$HOME/miniforge3/envs/ngsasm/bin/minimap2" ] && ! command -v minimap2 >/dev/null 2>&1; then
  printf '\n  [!] The bioinformatics toolchain is not installed yet.\n'
  printf '      One-time setup: downloads minimap2, flye, racon, samtools,\n'
  printf '      BLAST and pLannotate into ~/miniforge3 (about 3 GB, 10-20 min).\n'
  printf '      Nothing outside ~/miniforge3 is touched.\n\n'
  printf '      Run the setup now? [Y/n] '
  read -r DOSETUP
  case "$DOSETUP" in
    n|N)
      printf '\n      Skipped. The interface will open but assembly will fail\n'
      printf '      until you run:  bash files/setup/setup_macos.sh\n\n' ;;
    *)
      printf '\n  [i] Installing. Leave this window open...\n\n'
      bash "$APPDIR/setup/setup_macos.sh" || fail "Setup failed. Scroll up for the reason, or run:
      bash files/setup/setup_macos.sh"
      printf '\n  [i] Toolchain installed.\n' ;;
  esac
else
  printf '  [i] Bioinformatics toolchain OK.\n'
fi

# ------------------------------------------------------------------ launch ----
PORT=8501
while lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; do
  PORT=$((PORT + 1))
  [ "$PORT" -gt 8530 ] && fail "No free port between 8501 and 8530."
done

printf '\n  [i] Starting the interface at http://localhost:%s\n' "$PORT"
printf '      Leave this window open while you work.\n'
printf '      Close it, or press Ctrl+C, to stop.\n\n'

( sleep 3; open "http://localhost:$PORT" ) &
cd "$APPDIR" || exit 1
"$PY" -m streamlit run app.py \
  --server.port "$PORT" --server.headless true --browser.gatherUsageStats false

printf '\n  [i] Stopped. Press return to close.'
read -r _
