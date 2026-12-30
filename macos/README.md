# macOS appearance watcher

Automatically syncs app config files to the current macOS appearance (Light/Dark).
Runs as a per-user `launchd` agent — set-and-forget after install.

## What gets synced

| App        | Mechanism                                              | How                                                       |
|------------|--------------------------------------------------------|-----------------------------------------------------------|
| kubecolor  | This script seds `~/.kube/color.yaml`                  | `preset: light` ↔ `preset: dark`                          |
| tmux       | This script runs `tmux source-file`                    | tmux's own `if-shell` picks `latte`/`mocha` on re-source  |
| sofka      | This script writes `~/.config/sofka/conf.d/90-appearance.toml` | `[skin] name = "catppuccin-latte"` ↔ `-mocha`     |
| k9s        | `K9S_SKIN` env var set in `zsh/.zshrc.d/appearance.zsh`| Each new shell exports the right value at startup         |
| Ghostty    | Native dual-theme directive                            | `theme = light:catppuccin-latte,dark:catppuccin-mocha`    |

Ghostty and k9s don't need the watcher script — Ghostty switches itself; k9s is
driven by an env var evaluated per shell. The script only handles the things
that genuinely need a per-toggle file rewrite (kubecolor) or a signal (tmux).

**k9s caveat:** the env var is fixed at shell startup, so if you toggle
appearance and then run `k9s` from a shell that was already open, you'll get
the previous mode's skin. Open a new shell tab after toggling — or
`source ~/.zshrc.d/appearance.zsh && k9s` in the existing shell.

## How it works

```
.GlobalPreferences.plist changes ──► launchd WatchPaths trigger ──┐
                                                                  ├─► apply-appearance.sh
launchd StartInterval (every 10s) ────────────────────────────────┘     │
                                                                        ▼
                                                          detect current mode
                                                          (defaults read -g AppleInterfaceStyle)
                                                                        │
                                                       if mode changed since last run
                                                                        │
                                                              ┌─────────┴────────┐
                                                              ▼                  ▼
                                                       sed kubecolor    tmux source-file
```

Two trigger sources for robustness:

- **WatchPaths** on `~/Library/Preferences/.GlobalPreferences.plist` — fires
  near-instantly when macOS writes appearance changes.
- **StartInterval=10** — polls every 10 seconds as a fallback in case
  `cfprefsd` doesn't flush the watched plist on every change.

The script is idempotent: it stores the last applied mode in
`~/.cache/appearance-watcher.last` and exits immediately if the current mode
matches. Both triggers can fire many times — only an actual change does work
and adds a log entry.

## Files

- `apply-appearance.sh` — the sync script
- `cz.stibi.appearance.plist` — the launchd agent definition
- `README.md` — this file

The plist is symlinked into `~/Library/LaunchAgents/` so dotfile edits flow
through. Re-load is only needed when the **plist itself** is edited; edits to
the shell script take effect on the next trigger.

## Install (one-time)

```sh
ln -sfn ~/dev/moje/dotfiles/macos/cz.stibi.appearance.plist \
        ~/Library/LaunchAgents/cz.stibi.appearance.plist
launchctl load ~/Library/LaunchAgents/cz.stibi.appearance.plist
```

## Manage

```sh
# Is it loaded?
launchctl list | grep cz.stibi.appearance
# Output is "PID  exit  label". PID = "-" means it's loaded but not currently
# running (expected — the script is short-lived). exit "0" = last run OK.

# Detailed state
launchctl print "gui/$UID/cz.stibi.appearance"

# View log (always-on append)
tail -f /tmp/appearance-watcher.log

# Stop (unload)
launchctl unload ~/Library/LaunchAgents/cz.stibi.appearance.plist

# Start (load)
launchctl load ~/Library/LaunchAgents/cz.stibi.appearance.plist

# Restart (after editing the plist itself)
launchctl unload ~/Library/LaunchAgents/cz.stibi.appearance.plist && \
launchctl load   ~/Library/LaunchAgents/cz.stibi.appearance.plist

# Force-run the script manually (e.g., after editing it)
~/dev/moje/dotfiles/macos/apply-appearance.sh

# Force-run ignoring the cached "no change" guard
rm -f ~/.cache/appearance-watcher.last && \
~/dev/moje/dotfiles/macos/apply-appearance.sh
```

## Adding another app

Edit `apply-appearance.sh`. The pattern is: detect the current `$mode`
(`light`/`dark`), then `sed` the relevant file. Example skeleton:

```sh
some_config="$HOME/.config/foo/config"
if [[ -f "$some_config" ]]; then
    if [[ "$mode" == dark ]]; then
        sed -i '' -E 's/^theme:[[:space:]]+light$/theme: dark/' "$some_config"
    else
        sed -i '' -E 's/^theme:[[:space:]]+dark$/theme: light/' "$some_config"
    fi
fi
```

If the app needs to be signalled to reload, add it at the bottom (see the tmux
block for an example).

No need to reload launchd — script edits take effect on the next trigger.

## Troubleshooting

**Nothing in the log after a toggle.**
The script only logs when mode actually changed. Check the cached value:
```sh
cat ~/.cache/appearance-watcher.last        # last-applied mode
defaults read -g AppleInterfaceStyle 2>&1    # "Dark" or error (= Light)
```
If they match, the script correctly did nothing. If they differ, the agent
isn't being triggered — check `launchctl list | grep appearance` and the log
file for errors.

**Agent shows last exit code != 0.**
Run the script by hand to see the error: `~/dev/moje/dotfiles/macos/apply-appearance.sh`

**Agent missing from `launchctl list`.**
The symlink or `launchctl load` step was skipped — see Install above.

**k9s shows the wrong skin.**
The skin is driven by `K9S_SKIN`, which is fixed at *shell* startup. If you
launched the shell before toggling appearance, the env var is stale. Open a
new shell tab and relaunch k9s, or `source ~/.zshrc.d/appearance.zsh` first.
Verify with `echo $K9S_SKIN`.

---

# hunk review tunnel

`cz.stibi.hunk-tunnel.plist` is a second, unrelated launchd agent. It keeps an
SSH forward of `localhost:47657` to zase-prace open, so hunk browser reviews
started on the VM (`hw`, `hws`, `hwu`, `hwb`, `hwc`, `hwo` from
`zsh-linux-zase-prace-vm/.zshrc.d/65-hunk.zsh`) open here by pasting the URL
they print. hunk serves reviews on the VM's loopback only, and the forward
uses the same port on both ends, so that URL works unchanged.

## Install (one-time)

Add a host entry to `~/.ssh/config` (not in this repo). `HostName` is whatever
name reaches the VM from this Mac:

```
Host zase-prace-hunk
    HostName doma-zase-prace
    LocalForward 127.0.0.1:47657 127.0.0.1:47657
    ExitOnForwardFailure yes   # exit, and let launchd retry, if the port is taken
    ServerAliveInterval 30     # notice a dead connection within ~90 s
    ServerAliveCountMax 3
    BatchMode yes              # never wait on a prompt nobody can answer
```

Authentication must work without interaction. launchd jobs do not inherit
`SSH_AUTH_SOCK` from your shell, so with the 1Password SSH agent add its
`IdentityAgent` line to this entry. Accept the host key once by hand
(`ssh zase-prace-hunk true`), since `BatchMode` refuses unknown hosts.

```sh
ln -sfn ~/dev/moje/dotfiles/macos/cz.stibi.hunk-tunnel.plist \
        ~/Library/LaunchAgents/cz.stibi.hunk-tunnel.plist
launchctl load ~/Library/LaunchAgents/cz.stibi.hunk-tunnel.plist
```

## Check

```sh
launchctl list | grep cz.stibi.hunk-tunnel   # a PID means ssh is up
nc -z 127.0.0.1 47657 && echo forwarded      # something answers locally
tail /tmp/hunk-tunnel.log                    # ssh's errors, if it keeps restarting
```

The forward is up even when no review is running; the page only loads while a
review on the VM is serving. An ad-hoc `ssh -L 47657:...` at the same time
fails with "Address already in use", because this agent already holds the port.
