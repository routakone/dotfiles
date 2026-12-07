#!/bin/sh
# Shows a mail as a desktop notification. Run from ~/.forward.
set -eu
#exec 2>&1
# shellcheck disable=SC2154 # err is set in the trap itself
trap 'err=$?; if [ $err -gt 0 ]; then echo error $err; fi' 0

# Only the headers. All of the mail is read: postfix is not to see a broken pipe.
headers=$(awk '/^$/ { body = 1 } !body')
subject=$(printf '%s\n' "$headers" | sed -n 's/^Subject: //p' | head -n 1)

# Not from the environment: postfix does not run this with that of the session.
bus=/run/user/$(id -u)/bus
# nobody to show it to when the user is not logged in
[ -S "$bus" ] || exit 0
# Said to be a mail: the subject is whatever the sender wrote, and is not to
# pass for something else.
DBUS_SESSION_BUS_ADDRESS=unix:path=$bus notify-send -a Mail -- "New mail${subject:+: $subject}" || true
