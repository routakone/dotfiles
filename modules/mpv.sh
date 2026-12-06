#!/bin/bash
# sourced by init.sh, see run_modules in lib/install.sh

install_module() {
  # mpv.conf includes the host-specific local.conf, and mpv complains on every
  # start if the file is missing
  local "conf=$L_XDG_CONFIG/mpv/local.conf"
  # the directory comes from the linking of dot_files, when that has files for it
  mkdir -p -- "${conf%/*}"
  [ -e "$conf" ] || : > "$conf"
}
