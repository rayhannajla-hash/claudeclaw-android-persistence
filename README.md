# ClaudeClaw Android Persistence

Keep your [ClaudeClaw](https://github.com/moazbuilds/claudeclaw) daemon **alive on Android** — running through screen-off, deep-sleep (Doze), out-of-memory kills, and reboots.

> By default, Termux-based daemons get frozen the moment the phone screen turns off, and die on reboot. These two small scripts fix that.

## The problem

ClaudeClaw runs great in Termux — until you lock your phone. Android's Doze / deep-sleep freezes background CPU, so the daemon stops responding (or the OOM killer reaps it). After a reboot, it's gone entirely. You end up babysitting a terminal that has to stay open and awake.

## The fix

Two pieces:

1. **`claudeclaw-supervisor.sh`** — a tiny watchdog that:
   - grabs a **Termux wake-lock** so the CPU keeps running with the screen off,
   - **auto-restarts** the daemon if it ever dies (polls every 30s),
   - is a **singleton** (won't spawn duplicates).
2. **`termux-boot/start-claudeclaw.sh`** — a **Termux:Boot** hook that launches the supervisor automatically when the phone powers on.

Result: lock your phone, reboot it — ClaudeClaw just keeps running.

## Requirements

- [Termux](https://f-droid.org/packages/com.termux/) (F-Droid build)
- [Termux:API](https://f-droid.org/packages/com.termux.api/) + `pkg install termux-api` — for `termux-wake-lock`
- [Termux:Boot](https://f-droid.org/packages/com.termux.boot/) — for auto-start on reboot (open it once after install)
- ClaudeClaw installed, plus `bun` on your `PATH`

Works for **native Termux** installs and **proot-distro** installs (Ubuntu, etc.).

## Setup

```bash
git clone https://github.com/rayhannajla-hash/claudeclaw-android-persistence.git ~/claudeclaw-android-persistence
chmod +x ~/claudeclaw-android-persistence/claudeclaw-supervisor.sh
```

### 1. Start the supervisor

```bash
# runs where ClaudeClaw runs (native Termux, or inside your proot-distro)
nohup setsid bash ~/claudeclaw-android-persistence/claudeclaw-supervisor.sh >/dev/null 2>&1 &
```

Override paths if your layout differs:

```bash
CLAUDECLAW_PROJECT="$HOME/my-claudeclaw" \
CLAUDECLAW_ENTRY="$HOME/.claude/plugins/cache/claudeclaw/claudeclaw/1.0.40/src/index.ts" \
  bash ~/claudeclaw-android-persistence/claudeclaw-supervisor.sh
```

The entry path is **auto-detected** (newest installed version) if you don't set it.

### 2. Auto-start on boot (optional but recommended)

Install the **Termux:Boot** app, then in **native Termux**:

```bash
mkdir -p ~/.termux/boot
cp ~/claudeclaw-android-persistence/termux-boot/start-claudeclaw.sh ~/.termux/boot/
chmod +x ~/.termux/boot/start-claudeclaw.sh
```

Open `~/.termux/boot/start-claudeclaw.sh` and **uncomment the block that matches your setup**:
- **Option A** — native Termux install.
- **Option B** — proot-distro install (set your `DISTRO` name and the supervisor path inside the distro).

Reboot to test.

## How it works

`termux-wake-lock` tells Android to keep the CPU running, so Doze can't freeze the process. The supervisor loop checks every 30s whether the daemon process (`... /src/index.ts start`) is alive and relaunches it with `bun run` if not. `flock` guarantees only one supervisor runs. Termux:Boot re-runs the whole thing after a reboot.

## Verify

```bash
# supervisor + daemon should both show up
pgrep -af "claudeclaw-supervisor|index.ts start"
# supervisor log
tail -f "$HOME/claudeclaw-project/.claude/claudeclaw/logs/supervisor.log"
```

Lock the phone for a while, come back — the daemon should still be responding.

## Troubleshooting

- **`termux-wake-lock: not found`** → install Termux:API app **and** `pkg install termux-api`.
- **Daemon not restarting** → check `supervisor.log`; make sure `bun` is on `PATH` (`export PATH="$HOME/.bun/bin:$PATH"`).
- **Doesn't start on boot** → open the **Termux:Boot** app once (Android won't run boot hooks until it's been launched), and confirm the script is in **native** `~/.termux/boot/`, not inside proot.
- **Entry not found** → set `CLAUDECLAW_ENTRY` to your `<plugin>/src/index.ts`.

## Notes

- Wake-lock keeps the CPU awake, which uses a bit more battery. That's the trade-off for an always-on daemon. Release it anytime with `termux-wake-unlock`.
- Not affiliated with the upstream ClaudeClaw project — just an Android persistence helper for it.

## License

MIT © Rayhan Najla
