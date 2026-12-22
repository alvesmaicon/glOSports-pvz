#!/bin/sh
# Starts the game with the player's own files, HOME/pvz/main.pak and HOME/pvz/properties; saves stay in
# HOME/.config/pvz. Log: HOME/logs/pvz.log.
HOME=${HOME:-/home/player}
DATA=$HOME/pvz
CONF=$HOME/.config/pvz
LOG=$HOME/logs/pvz.log
APP=$(cd "$(dirname "$0")" && pwd)

mkdir -p "$CONF" "$HOME/logs"
[ -f "$DATA/main.pak" ] && [ -d "$DATA/properties" ] || { echo "no main.pak and properties/ in $DATA" > "$LOG"; exit 1; }

# the engine's switch for a console's buttons
export IS_PORTMASTER=1
exec "$APP/pvz-portable" -resdir="$DATA" -savedir="$CONF" > "$LOG" 2>&1
