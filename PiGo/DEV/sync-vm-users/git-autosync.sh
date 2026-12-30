#!/bin/bash
# Auto-commit + push changes in PiGo and Emacs config repos.
# Usage: git-autosync.sh ["custom message"]
# Designed to be run by the agent (end of task) or by a systemd timer.
msg="${1:-auto: $(date '+%Y-%m-%d %H:%M')}"

for repo in /home/clawd/PiGo /home/clawd/.emacs.d; do
    cd "$repo" || continue
    git add -A
    if git diff --cached --quiet; then
        echo "[$repo] nothing to commit"
        continue
    fi
    git commit -q -m "$msg"
    git push -q origin main 2>/dev/null || echo "[$repo] push origin failed (no remote?)"
    git remote | grep -q gitea && git push -q gitea main 2>/dev/null
    echo "[$repo] committed: $msg"
done