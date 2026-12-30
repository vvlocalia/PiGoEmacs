#!/usr/bin/env bash
#
# xhost-help.sh -- remind the X display owner to grant the PiGo agent
# (user "clawd") access to the X display.
#
# Installed as an LXQT autostart entry (see xhost-help.desktop); it runs at
# the start of every user's LXQT session.  The PiGo agent runs Emacs as user
# "clawd", but the X display (:0) is owned by the logged-in user (e.g.
# "rootlub").  Once per boot the display owner must run:
#
#     xhost +SI:localuser:clawd
#
# This script pops a terminal with those instructions and offers to run the
# command for them (it runs as the display owner, so no sudo is needed).
# If clawd already has access, the script exits silently -- no popup.

set -u
TARGET_USER="clawd"
PIGO_DIR="/home/${TARGET_USER}/PiGo"
XHOST_CMD="xhost +SI:localuser:${TARGET_USER}"
SCRIPT="$(readlink -f "$0" 2>/dev/null || printf '%s' "$0")"

# Nothing to do if access is already granted.  xhost prints lines like
# "SI:localuser:clawd" (colon-separated); accept colon or slash to be safe.
if xhost 2>/dev/null | grep -Eq "localuser[:/]${TARGET_USER}"; then
    exit 0
fi

# Autostart runs without a terminal: open qterminal to show the help.
# Inside qterminal there IS a tty, so we fall through to the help below.
if [ ! -t 1 ]; then
    exec qterminal -e "$SCRIPT"
fi

cat <<EOF

  === X access for the PiGo agent (${TARGET_USER}) ===

  This session owns the X display, but the PiGo agent runs Emacs as
  user "${TARGET_USER}".  To let it draw on screen, grant it access
  once per boot:

      ${XHOST_CMD}

  Then start the agent Emacs:

      sudo -u ${TARGET_USER} DISPLAY=:0 emacs

  (Inside Emacs:  M-x agent-shell-pi-start-agent)

EOF

printf '  Run "%s" now? [y/N] ' "$XHOST_CMD"
read -r ans
case "$ans" in
    [yY]|[yY][eE][sS])
        if $XHOST_CMD; then
            echo "  OK -- ${TARGET_USER} can now access the X display."
            echo ""
            echo "  Start the agent Emacs with:"
            echo ""
            echo "      sudo -u ${TARGET_USER} DISPLAY=:0 emacs"
            echo ""
            printf '  Start it now from this window? [y/N] '
            read -r ans2
            case "$ans2" in
                [yY]|[yY][eE][sS])
                    echo "  Launching Emacs as ${TARGET_USER} (keeps running if you close this)..."
                    # Start Emacs with cwd = PiGo so the agent workspace is the
                    # default directory (no need to navigate there afterwards).
                    setsid sudo -u ${TARGET_USER} DISPLAY=:0 \
                        bash -c "cd ${PIGO_DIR} && exec emacs" >/dev/null 2>&1 &
                    ;;
            esac
        else
            echo "  Failed.  Run it manually from a terminal."
        fi
        ;;
    *)
        echo "  Skipped.  Run it manually when needed:  ${XHOST_CMD}"
        ;;
esac

printf '\n  Press Enter to close this window.'
read -r