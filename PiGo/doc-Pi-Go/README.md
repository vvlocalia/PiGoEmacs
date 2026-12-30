# doc-Pi-Go — PiG Agent Environment Documentation

**Agent instructions**: [AGENTS.md](../../AGENTS.md) — read this first.

## Vision

**VM = seed, not server.** Template for local, private, economical AI work.
Copied and used asynchronously. All instances share the same architecture.

- **rootlub** = dev branch (design, iteration)
- **rootshare** = release branch (stable version, generic admin)
- **clawd** = agent sandbox (no sudo, works autonomously)

**Emacs + org-mode** = unified architecture (code + docs + interaction).
Not just an interface — an environment where the filesystem becomes a network,
where every operation can become a function.

**Git** = review and revert infrastructure (not traditional collaboration).
User keeps total control.

## Architecture

```
PiGo/
├── AGENT.md              # Minimal agent instructions (to be placed elsewhere)
├── doc-Pi-Go/            # Documentation (this folder)
│   ├── README.md         # ← you are here
│   ├── NOTE-pig-emacs.md # Complete guide: agent-shell + pig-acp
│   ├── HELP-PIG-INSTALL-EXTENSIONS.md  # PiG docs, extensions, llama.cpp config
│   └── RAPPORT-PI-SEARXNG.md
├── DEV/                  # Each project in its own folder
│   ├── emacs-agent-shell/ # Emacs agent-shell project
│   ├── pi-vvsearxng/     # pi-searxng extension
│   ├── sync-vm-users/    # Multi-user git workflow (has ROADMAP.md and HISTORY.md)
│   └── ...
└── exported-sessions/    # Exported sessions
```

**Key principles:**
- Each project lives in `DEV/`
- Always work in `PiGo/`
- Documentation is at the root (`doc-Pi-Go/`)
- Each project has `ROADMAP.md` and `HISTORY.md` (minimal, update existing files rather than creating new ones)

## Contents

| File | Subject |
|---|---|
| [README.md](README.md) | **Read first** — vision and architecture |
| [NOTE-pig-emacs.md](NOTE-pig-emacs.md) | **Complete guide** agent-shell + pig-acp: installation, config, multi-user, debug |
| [HELP-PIG-INSTALL-EXTENSIONS.md](HELP-PIG-INSTALL-EXTENSIONS.md) | PiG documentation paths + summary (packages, extensions, runtime, llama.cpp config) |
| [RAPPORT-PI-SEARXNG.md](RAPPORT-PI-SEARXNG.md) | Detailed report: config bugs found and fixed with `pi-searxng` |

## Session TL;DR (December 2026)

1. `pi-searxng` v1.0.4 installed → 3 tools: `web_search`, `fetch_content`, `get_search_results`.
2. Config bugs fixed: SearXNG port (8080→8888), JSON format (403).
3. **Auth/model fix**: `defaultProvider` + `defaultModel` in `settings.json`.
4. **ACP/agent-shell fix**: `PI_PROVIDER` + `PI_MODEL` via environment + `:default-model-id`.
5. **Multi-user**: `xhost +SI:localuser:clawd && sudo -u clawd DISPLAY=:0 emacs`.
6. **Gitea installed**: http://localhost:3000 (optional, for visual review).
7. **Git infrastructure**: bare repo at `/var/lib/git/pig-shared.git`, PiGo initialized.

## Next steps

- [ ] Git workflow (review mechanism)
- [ ] **Priority: find markdown→org converter** — Emacs has built-in `pandoc` or `org-md-export` packages; links make user work much easier (Karpathy paradigm)
- [ ] Org-mode integration with agent-shell — explore using org-mode in agent-shell buffer instead of markdown
- [ ] Test hyperlinks `[[~/doc-pi-go/]]` in agent-shell buffer (at minimum)
- [ ] Define "common architecture" (folder structure, templates)
- [ ] Observe sessions → derive guidelines → agent system prompt
