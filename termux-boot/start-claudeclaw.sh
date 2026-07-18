#!/data/data/com.termux/files/usr/bin/bash
# Termux:Boot entry — auto-starts the ClaudeClaw supervisor when the phone boots.
#
# INSTALL: copy this file to  ~/.termux/boot/start-claudeclaw.sh  in *native Termux*
# (not inside proot), make it executable, and install the Termux:Boot app once.
#
# This script always runs in native Termux. Pick the block that matches your setup.

termux-wake-lock
sleep 5

# ── Option A: native Termux (ClaudeClaw + bun installed directly in Termux) ──
# bash "$HOME/claudeclaw-android-persistence/claudeclaw-supervisor.sh" >/dev/null 2>&1 &

# ── Option B: proot-distro (ClaudeClaw runs inside a distro, e.g. ubuntu) ──
# Adjust the distro name and the path to the supervisor *inside* the distro.
DISTRO="ubuntu"
SUPERVISOR_IN_DISTRO="\$HOME/claudeclaw-android-persistence/claudeclaw-supervisor.sh"
proot-distro login "$DISTRO" -- bash -lc "nohup setsid bash $SUPERVISOR_IN_DISTRO >/dev/null 2>&1 &" &
