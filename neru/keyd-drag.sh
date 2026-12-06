#!/usr/bin/env bash
# Called by neru's on_mode_enter / on_mode_exit hooks.
# While neru is in "mouse" mode, Shift switches keyd to its [mdrag] layer, where L is a
# real left mouse button and no Shift reaches apps (Brave won't drag tabs with Shift down):
# pressed while the key is held, released when you let go (hold to drag).
# In every other mode (and idle), Shift+L is a normal capital L again.
# Needs the user to be in the "keyd" group (sg works without re-login).

[ "${1:-}" = exit ] && sleep 0.15   # let neru finish leaving the mode first

KEYD="$(command -v keyd.rvaiya || command -v keyd)" || exit 0
NERU="$(command -v neru || echo "$HOME/.local/bin/neru")"

mode="$("$NERU" status 2>/dev/null | awk -F': *' '/^ *Mode:/{print $2; exit}')"

if [ "$mode" = mouse ]; then
  sg keyd -c "$KEYD bind 'main.leftshift = layer(mdrag)' 'main.rightshift = layer(mdrag)'" >/dev/null 2>&1
else
  sg keyd -c "$KEYD bind reset" >/dev/null 2>&1
fi
exit 0
