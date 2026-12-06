#!/bin/sh
# Run from the ~/.forward of the account that gets the mail of root:
#   admin_notify.sh LISTENER... < mail
# Tells the listeners that a mail came, and of a mail of sec the kind of the
# event. Nothing else of the mail: it quotes the journal, which the listeners
# may not be allowed to read. The subject of a mail of sec is the desc of its
# rule, which for the same reason must not have anything of the logged line.
set -eu
#exec 2>&1

trap 'err=$?; if [ $err -gt 0 ]; then echo error $err; fi' 0

# Only the headers. All of the mail is read: postfix is not to see a broken pipe.
headers=$(awk '/^$/ { body = 1 } !body')
subject=$(printf '%s\n' "$headers" | sed -n 's/^Subject: //p' | head -n 1)
# Postfix adds its Received header above everything that came with the mail, so
# the first one is not something the sender wrote, as the From header is.
received=$(printf '%s\n' "$headers" | grep -m 1 '^Received:' || true)
# the uid of a sender that used sendmail on this machine
sender_uid=$(printf '%s\n' "$received" | sed -n 's/^Received: by [^ ]* ([^(),]*, from userid \([0-9][0-9]*\))$/\1/p')

if printf '%s\n' "$received" | grep -q '^Received: by [^ ]* ([^(),]*)$'; then
  # Made by postfix itself, like the bounce of a mail sent below. Telling of
  # those could go on for ever.
  :
elif [ "$sender_uid" = 0 ] && [ "${subject#sec: }" != "$subject" ]; then
  echo "Subject: Critical event: ${subject#sec: }" | sendmail "$@"
else
  echo "Subject: root got mail" | sendmail "$@"
fi
