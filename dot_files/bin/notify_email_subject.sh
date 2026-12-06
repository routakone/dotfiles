#!/bin/sh
# Shows a mail as a desktop notification. Run from ~/.forward, with the account
# whose mails tell of the events of the system, see admin_notify.sh:
#   notify_email_subject.sh ADMIN_USER < mail
# When nothing can show the notification of such a mail, as when the user is
# not logged in, it is kept. mail-notify.service shows the kept ones with
#   notify_email_subject.sh --pending
set -eu
#exec 2>&1
trap 'err=$?; if [ $err -gt 0 ]; then echo error $err; fi' 0

# Not from the environment: postfix does not run this with that of the session.
uid=$(id -u)
export XDG_RUNTIME_DIR="/run/user/$uid"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
pending_dir=$HOME/.local/state/mail-notify
pending=$pending_dir/pending

# $1 is the name of the application
notify() {
  [ -S "$XDG_RUNTIME_DIR/bus" ] || return 1
  notify-send -a "$@"
}

keep() {
  mkdir -p "$pending_dir"
  printf '%s\t%s\n' "$(date '+%b %e %H:%M')" "$1" >> "$pending"
  # With no user manager there is nothing to start: it starts at the login.
  if [ -S "$XDG_RUNTIME_DIR/bus" ]; then
    systemctl --user start --no-block mail-notify.service || true
  fi
}

show_pending() {
  taken=$pending.taken

  # what a run that was killed took and did not show
  if [ -e "$taken" ]; then
    cat "$taken" >> "$pending"
    rm -- "$taken"
  fi
  [ -s "$pending" ] || return 0
  # Until something is there to show notifications, e.g. the window manager.
  gdbus wait --session org.freedesktop.Notifications
  while [ -s "$pending" ]; do
    # What comes while these are shown goes to a new file.
    mv -- "$pending" "$taken"
    count=$(wc -l < "$taken")
    # the body is markup
    body=$(tail -n 10 "$taken" | tr '\t' ' ' | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g')
    if [ "$count" -gt 10 ]; then
      body="...
$body"
    fi
    if ! notify "System watch" -u critical -- "Missed system events: $count" "$body
See journal for details"; then
      cat "$taken" >> "$pending"
      rm -- "$taken"
      return 1
    fi
    rm -- "$taken"
  done
}

if [ "${1-}" = --pending ]; then
  show_pending
  exit
fi

admin_user=$1
admin_uid=$(id -u -- "$admin_user" 2> /dev/null) || admin_uid=

# Only the headers. All of the mail is read: postfix is not to see a broken pipe.
headers=$(awk '/^$/ { body = 1 } !body')
subject=$(printf '%s\n' "$headers" | sed -n 's/^Subject: //p' | head -n 1)
# The uid of a sender that used sendmail on this machine. Postfix adds its
# Received header above everything that came with the mail, so the first one is
# not something the sender wrote, as the From header is.
sender_uid=$(printf '%s\n' "$headers" | grep -m 1 '^Received:' |
  sed -n 's/^Received: by [^ ]* ([^(),]*, from userid \([0-9][0-9]*\))$/\1/p')

if [ -n "$admin_uid" ] && [ "$sender_uid" = "$admin_uid" ]; then
  if [ "${subject#Critical event: }" != "$subject" ]; then
    summary=${subject#Critical event: }
    notify "System watch" -u critical -t 10000 -- "$summary" 'See journal for details' || keep "$summary"
  else
    summary=${subject:-Root got mail}
    notify "System watch" -u critical -- "$summary" || keep "$summary"
  fi
else
  # Said to be a mail: the subject is whatever the sender wrote, and is not to
  # pass for an event of the system.
  notify Mail -- "New mail${subject:+: $subject}" || true
fi
