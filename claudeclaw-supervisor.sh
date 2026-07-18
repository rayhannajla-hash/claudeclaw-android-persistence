#!/usr/bin/env bash
# ClaudeClaw supervisor — keep the daemon alive on Android/Termux.
#
# Solves the classic problem: Termux-based daemons get frozen or killed when the
# phone screen turns off (Android deep-sleep / Doze) or run out of memory.
#
# What it does:
#   1. Acquires a Termux wake-lock so the CPU keeps running with the screen off.
#   2. Restarts the ClaudeClaw daemon automatically if it dies (polls every 30s).
#   3. Singleton: refuses to start a second supervisor (flock).
#
# Run it from wherever ClaudeClaw runs (native Termux, or inside a proot-distro).
# Config via env vars (all optional):
#   CLAUDECLAW_PROJECT  project dir (default: $HOME/claudeclaw-project)
#   CLAUDECLAW_ENTRY    path to <plugin>/src/index.ts (default: auto-detect latest)

set -u
export PATH="$HOME/.bun/bin:$PATH"

PROJECT="${CLAUDECLAW_PROJECT:-$HOME/claudeclaw-project}"

# Auto-detect the installed plugin entry (newest version) unless overridden.
ENTRY="${CLAUDECLAW_ENTRY:-}"
if [ -z "$ENTRY" ]; then
  ENTRY=$(ls -d "$HOME"/.claude/plugins/cache/claudeclaw/claudeclaw/*/src/index.ts 2>/dev/null | sort -V | tail -1)
fi
if [ -z "$ENTRY" ] || [ ! -f "$ENTRY" ]; then
  echo "ERROR: ClaudeClaw entry not found. Set CLAUDECLAW_ENTRY=<plugin>/src/index.ts" >&2
  exit 1
fi

LOGDIR="$PROJECT/.claude/claudeclaw/logs"
mkdir -p "$LOGDIR" || { echo "ERROR: cannot create $LOGDIR" >&2; exit 1; }
LOG="$LOGDIR/daemon.log"
SUPLOG="$LOGDIR/supervisor.log"

WAKELOCK="$(command -v termux-wake-lock || echo /data/data/com.termux/files/usr/bin/termux-wake-lock)"

cd "$PROJECT" || { echo "ERROR: project dir not found: $PROJECT" >&2; exit 1; }

# Keep the CPU awake so screen-off / Doze doesn't freeze the daemon.
"$WAKELOCK" 2>/dev/null || echo "$(date '+%F %T') warn: termux-wake-lock unavailable" >> "$SUPLOG"

# Singleton guard — only one supervisor at a time.
exec 9>"$LOGDIR/supervisor.lock"
if ! flock -n 9; then
  echo "$(date '+%F %T') another supervisor is running -> exiting (pid $$)" >> "$SUPLOG"
  exit 0
fi

echo "$(date '+%F %T') supervisor started (pid $$) entry=$ENTRY" >> "$SUPLOG"

while true; do
  if ! pgrep -f "$ENTRY start" >/dev/null 2>&1; then
    echo "$(date '+%F %T') daemon down -> restarting" >> "$SUPLOG"
    nohup setsid bun run "$ENTRY" start --web >> "$LOG" 2>&1 < /dev/null &
    sleep 8
  fi
  sleep 30
done
