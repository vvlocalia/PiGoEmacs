# QUICKSTART — PiGo VM environment

## 1. After each reboot (as rootlub, in the LXQt session)

```bash
xhost +SI:localuser:clawd        # grant clawd access to the X display
```

Tip — add to `~rootlub/.bash_aliases` (or `~/.bashrc`):

```bash
alias xhost-clawd='xhost +SI:localuser:clawd'
alias emacs-clawd='sudo -u clawd DISPLAY=:0 emacs'
alias ec-clawd='sudo -u clawd DISPLAY=:0 emacsclient -c'
```

Then simply: `xhost-clawd` once, and `emacs-clawd` (or `ec-clawd` if a daemon runs).

## 2. Start Emacs as clawd

```bash
sudo -u clawd DISPLAY=:0 emacs
```

(With daemon mode: `sudo -u clawd DISPLAY=:0 emacs --daemon &` once, then
`sudo -u clawd DISPLAY=:0 emacsclient -c` for frames.)

### Optional : automate the reboot routine with the xhost helper

Instead of running these commands after each reboot, a small helper can run at LXQt session start. `xhost-help.sh` checks whether `clawd` already has X access; if not, it opens a terminal window that offers to run the `xhost` command — and optionally to start Emacs as `clawd` (with `PiGo` as working directory).

Install once, as a sudoer (e.g. `rootlub`), from the release folder :

```bash
sudo install -m 0755 vm-seed/xhost-help.sh      /usr/local/bin/xhost-help.sh
sudo install -m 0644 vm-seed/xhost-help.desktop /etc/xdg/autostart/xhost-help.desktop
```

Uninstall : `sudo rm -f /usr/local/bin/xhost-help.sh /etc/xdg/autostart/xhost-help.desktop`

Source : [vm-seed/xhost-help.sh](vm-seed/xhost-help.sh) — autostart entry : [vm-seed/xhost-help.desktop](vm-seed/xhost-help.desktop)

## 3. Sessions live in the project directory

PiG stores sessions per working directory
(`~/.pig/agent/sessions/<path-with-slashes-as-dashes>/`).
**To see your past sessions, Emacs must be started with `PiGo` as the
project** — i.e. work in `/home/clawd/PiGo/`.
If Emacs opens elsewhere, `M-x project-open` or restart with the right cwd.

## 4. Start the agent

In Emacs: `M-x agent-shell-pi-start-agent`
- Working directory: `/home/clawd/PiGo/`
- Model: set in `post-init.el` (`:default-model-id`)

## 5. Agent-shell key bindings (essentials)

| Key | Action |
|---|---|
| `RET` | insert newline in prompt (custom) |
| `S-RET` | execute/submit prompt (custom) |
| `C-c C-v` | switch model (completion list) |
| `C-c C-m` | switch session mode |
| `C-c C-c` | interrupt agent |
| `C-c C-r` | run code block at point in qterminal (custom) |
| `TAB` / `n` / `p` | next/previous item |
| `C-p i` | dired PiGo (global, custom) |
| click model name in header | model menu |

## 6. Git snapshots

```bash
DEV/sync-vm-users/git-autosync.sh ["message"]
```

Pushes to both remotes (local bare repo + Gitea mirror at
http://localhost:3000/rootshare/pig-shared).

## 7. Web search : the SearXNG extension

PiG can search the web through a local SearXNG instance, via an extension providing three tools : `web_search`, `fetch_content`, `get_search_results`.

Two install options :

- **Bare extension** — `pig install npm:pi-searxng`. The tools are active automatically in every session.
- **Our fork `pi-vvsearxng`** — same three tools, but registered **inactive by default** (`defaultActive: false`), with user-only commands `/searxng-on`, `/searxng-off`, `/searxng` to activate them **manually, per session**. This avoids loading web tools automatically in every session (under agent-shell/ACP, a mid-session activation is not reliably transmitted to the model and can cause freezes — see the report). The fork is installed from its local directory (a path entry under `packages` in `~/.pig/agent/settings.json`).

In both cases you also need :

1. the SearXNG service **running** (manual start ; listens on `http://localhost:8888`),
2. the package config `~/.pi/searxng.json` pointing to it : `{ "searxngUrl": "http://localhost:8888" }`.

Details, bugs found and fixed, service start and activation procedure : [PiGo/doc-Pi-Go/RAPPORT-PI-SEARXNG.md](PiGo/doc-Pi-Go/RAPPORT-PI-SEARXNG.md)

## 8. Documentation map

- [PiGo/doc-Pi-Go/README.md](PiGo/doc-Pi-Go/README.md) — vision and architecture
- [PiGo/doc-Pi-Go/NOTE-pig-emacs.md](PiGo/doc-Pi-Go/NOTE-pig-emacs.md) — Emacs + pig-acp setup
- [PiGo/doc-Pi-Go/HELP-PIG-INSTALL-EXTENSIONS.md](PiGo/doc-Pi-Go/HELP-PIG-INSTALL-EXTENSIONS.md) — PiG documentation + llama.cpp config
- [AGENTS.md](AGENTS.md) — agent instructions
