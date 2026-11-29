#!/bin/sh

install_module() {
  # mpv.conf includes the host-specific local.conf, and mpv complains on every
  # start if the file is missing
  local "conf=$L_XDG_CONFIG/mpv/local.conf"
  [ -e "$conf" ] || : > "$conf"
}
