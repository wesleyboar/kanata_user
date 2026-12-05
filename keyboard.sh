#!/usr/bin/env bash
set -euo pipefail

# Resolve symlinks (e.g. the repo-root link to this script) so it works from anywhere.
SOURCE="${BASH_SOURCE[0]}"
while [[ -L "$SOURCE" ]]; do
  LINK_DIR="$(cd -- "$(dirname -- "$SOURCE")" && pwd)"
  SOURCE="$(readlink "$SOURCE")"
  [[ "$SOURCE" == /* ]] || SOURCE="$LINK_DIR/$SOURCE"
done
readonly ROOT="$(cd -- "$(dirname -- "$SOURCE")" && pwd)"

readonly VHID_LABEL='com.wesleyboar.kanata-vhid'
readonly KANATA_LABEL='com.wesleyboar.kanata'
readonly VHID_PLIST='/Library/LaunchDaemons/com.wesleyboar.kanata-vhid.plist'
readonly KANATA_PLIST='/Library/LaunchDaemons/com.wesleyboar.kanata.plist'

usage() {
  printf 'Usage: %s {start|stop|restart|status}\n' "${0##*/}" >&2
}

loaded() {
  sudo launchctl print "system/$1" >/dev/null 2>&1
}

start_service() {
  local label="$1" plist="$2"
  if loaded "$label"; then
    sudo launchctl kickstart -k "system/$label"
  else
    sudo launchctl bootstrap system "$plist"
  fi
}

stop_service() {
  local label="$1"
  if loaded "$label"; then
    sudo launchctl bootout "system/$label"
  fi
}

start_all() {
  start_service "$VHID_LABEL" "$VHID_PLIST"
  start_service "$KANATA_LABEL" "$KANATA_PLIST"
}

stop_all() {
  stop_service "$KANATA_LABEL"
  stop_service "$VHID_LABEL"
}

status_all() {
  local label
  for label in "$VHID_LABEL" "$KANATA_LABEL"; do
    printf '\n--- %s ---\n' "$label"
    if loaded "$label"; then
      sudo launchctl print "system/$label"
    else
      printf 'not loaded\n'
    fi
  done
}

if (( $# == 0 )); then
  printf 'Kanata action [start/stop/restart/status] (default: restart): '
  if ! read -r action; then
    printf '\nNo action selected.\n' >&2
    exit 2
  fi
  action="${action:-restart}"
elif (( $# == 1 )); then
  action="$1"
else
  usage
  exit 2
fi

case "$action" in
  start) start_all ;;
  stop) stop_all ;;
  restart) stop_all; start_all ;;
  status) status_all ;;
  *) usage; exit 2 ;;
esac
