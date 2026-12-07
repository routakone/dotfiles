#!/bin/bash
set -eu

# The right side of the status line of tmux.conf: what is wrong first, in red,
# then what there is to know. Nothing is printed for what has nothing to tell.

# Where the state is read from. Set from outside to try this out.
mdstat=${MYSTATUS_MDSTAT:-/proc/mdstat}
power=${MYSTATUS_POWER:-/sys/class/power_supply}
spool=${MYSTATUS_SPOOL:-/var/spool/mail/$(id -un)}

color() {
  if [ "$1" = b ]; then
    printf %s '#[default]#[fg=black,bold,bg=red]'
  else
    printf %s '#[default] '
  fi
}

_systemctl() {
  local failed_sys failed_user failed
  failed_sys=$(systemctl show -p NFailedUnits | cut -d= -f2)
  failed_user=$(systemctl --user show -p NFailedUnits | cut -d= -f2)
  failed=$(( failed_sys + failed_user ))
  if [ $failed -gt 0 ]; then
    color b r k; printf "%s" "$failed"; color --
  fi
}

# The events of the system not seen yet, see syswatch of arch-setup.
_syswatch() {
  local events
  command -v syswatch > /dev/null || return 0
  events=$(syswatch --count) || return 0
  if [ "$events" -gt 0 ]; then
    color b r k; printf '!%s' "$events"; color --
  fi
}

# An md array with a member missing, and how far a resync or a recovery is.
_raid() {
  local line msg='' p
  [ -r "$mdstat" ] || return 0
  while read -r line; do
    case "$line" in
      *\ blocks\ *\[*_*\])
        [ -n "$msg" ] || msg=RAID
        ;;
      *%*)
        p=${line%%\%*}
        [ -n "$msg" ] || msg=RAID
        msg="$msg,${p##* }%"
        ;;
    esac
  done < "$mdstat"
  if [ -n "$msg" ]; then
    color b r k; printf %s "$msg"; color --
  fi
}

# The packages that the package databases have a newer version of. They are as
# new as the last "pacman -Sy": nothing is fetched here.
_updates() {
  local count cache='' db stale=''
  command -v pacman > /dev/null || return 0
  # Counted again only when a database or the installed packages changed: the
  # status line is drawn every few seconds.
  # Without a runtime directory that can be written to, as after su, it is
  # counted every time.
  if [ -n "${XDG_RUNTIME_DIR:-}" ] && [ -w "$XDG_RUNTIME_DIR" ]; then
    cache=$XDG_RUNTIME_DIR/mystatus-updates
    for db in /var/lib/pacman/sync/*.db /var/lib/pacman/local; do
      [ ! "$db" -nt "$cache" ] || stale=1
    done
  fi
  if [ -z "$cache" ] || [ ! -e "$cache" ] || [ -n "$stale" ]; then
    # pacman fails when there is nothing to upgrade
    count=$(pacman -Qu 2> /dev/null | grep -vc '\[ignored\]$') || true
    # the count is still shown when the write fails, e.g. on a full tmpfs
    [ -z "$cache" ] || printf '%s\n' "$count" 2> /dev/null > "$cache" || true
  else
    read -r count < "$cache" || count=0
  fi
  if [ "${count:-0}" -gt 0 ]; then
    printf '%s! ' "$count"
  fi
}

# Mail that is not read yet: mutt moves the read ones away from the spool.
_mail() {
  if [ -f "$spool" ] && [ -s "$spool" ]; then
    printf '⍌ '
  fi
}

# The logins over ssh. "sshd-session:" since OpenSSH 9.8, "sshd:" before it.
_users() {
  local count
  count=$(pgrep -fc '^sshd(-session)?: [^ ]+@') || return 0
  if [ "$count" -gt 0 ]; then
    # tmux takes a single # for the start of a format
    printf '%s## ' "$count"
  fi
}

# The charge of the batteries of the computer together, and + when charging,
# - when discharging and = otherwise.
_battery() {
  local bat type scope now full capacity status sign='='
  local sum_now=0 sum_full=0 found=''
  for bat in "$power"/*; do
    [ -r "$bat/type" ] || continue
    read -r type < "$bat/type"
    [ "$type" = Battery ] || continue
    # that of a mouse or a keyboard
    scope=
    [ ! -r "$bat/scope" ] || read -r scope < "$bat/scope"
    [ "$scope" != Device ] || continue

    now='' full=''
    if [ -r "$bat/energy_now" ] && [ -r "$bat/energy_full" ]; then
      read -r now < "$bat/energy_now"
      read -r full < "$bat/energy_full"
    elif [ -r "$bat/charge_now" ] && [ -r "$bat/charge_full" ]; then
      read -r now < "$bat/charge_now"
      read -r full < "$bat/charge_full"
    elif [ -r "$bat/capacity" ]; then
      read -r capacity < "$bat/capacity"
      now=$capacity full=100
    fi
    case "$now$full" in
      ''|*[!0-9]*) continue ;;
    esac
    sum_now=$((sum_now + now))
    sum_full=$((sum_full + full))
    found=1

    status=
    [ ! -r "$bat/status" ] || read -r status < "$bat/status"
    case "$status" in
      Charging) sign=+ ;;
      Discharging) sign=- ;;
    esac
  done
  if [ -n "$found" ] && [ "$sum_full" -gt 0 ]; then
    printf '%s%%%s ' "$((100 * sum_now / sum_full))" "$sign"
  fi
}

_systemctl
_syswatch
_raid
_updates
_mail
_users
_battery
