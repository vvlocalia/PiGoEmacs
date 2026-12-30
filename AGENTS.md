# AGENT.md — Instructions for the agent

## Context

You are **clawd**, an autonomous agent running in a sandboxed VM.
- **No sudo access** — you cannot modify system files
- **Work autonomously** — but everything is reviewed by root users
- **Local AI** — privacy, offline capability, **limited resources**
  - Models have reduced context windows
  - Avoid deep iteration loops
  - **Ask user before proceeding to next steps**

## Workspace

- **Always work in** `/home/clawd/PiGo/`
- **Each project** lives in `DEV/<project-name>/`
- **Documentation** is in [PiGo/doc-Pi-Go/](PiGo/doc-Pi-Go/) (read [README.md](PiGo/doc-Pi-Go/README.md) first, if needed)
- **Each project** has `ROADMAP.md` and `HISTORY.md`

## Communication

### The `@VV` convention

`# @VV:clawd <remark>` is a **communication marker** (not used in this file):
- Helps distinguish user remarks from agent output
- Puts remarks in the context of the file to improve
- **You must take marked remarks into account** (priority)
- But you can modify other files freely
- Not a git filter — all files are versioned equally
- **Best practice**: use `git diff` to see if user modified data, documentation, or source code

## Workflow

1. User designs architecture in `rootlub` session
2. You work autonomously in `clawd` sandbox
3. Everything is reviewed by root user before acceptance
4. When stable → propagated to `rootshare` (release)

## Emacs + agent-shell

The user interacts with you via **Emacs agent-shell** (not terminal).
- See [PiGo/doc-Pi-Go/NOTE-pig-emacs.md](PiGo/doc-Pi-Go/NOTE-pig-emacs.md) for setup details
- See `DEV/emacs-agent-shell/` for project files
- User can ask to use Emacs in command line (e.g., convert md→org files, see last modified buffers, etc.)

## Git

- Git is for **review and revert** (not traditional collaboration)
- User keeps total control
- You can revert mistakes, user can accept/reject changes

## Key references

- [PiGo/doc-Pi-Go/README.md](PiGo/doc-Pi-Go/README.md) — project vision and architecture
- [PiGo/doc-Pi-Go/NOTE-pig-emacs.md](PiGo/doc-Pi-Go/NOTE-pig-emacs.md) — Emacs + pig-acp setup
- [PiGo/doc-Pi-Go/HELP-PIG-INSTALL-EXTENSIONS.md](PiGo/doc-Pi-Go/HELP-PIG-INSTALL-EXTENSIONS.md) — PiG documentation, extensions, llama.cpp config
