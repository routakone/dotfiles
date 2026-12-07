#!/bin/bash
# sourced by init.sh, see run_modules in lib/install.sh

install_module() {
  # Ubuntu does not use cpp
  # shellcheck disable=SC2154 # modbase is of init.sh
  xresgen=$modbase/Xresources/Xresources
  xres=$L_GEN_DIR/home/Xresources
  # Generate aside and rename: ~/.Xresources is a link to $xres, so a failing cpp
  # would otherwise empty it. Not in home/, where a leftover would get linked.
  xrestmp=$L_GEN_DIR/Xresources.tmp
  if ! cpp -P "$xresgen" > "$xrestmp"; then
    rm -f -- "$xrestmp"
    return 1
  fi
  mv -f -- "$xrestmp" "$xres"
  # The file is what the module is for: a login loads it, in xinitrc or in the
  # Xsession of gdm. The merge is only for the programs started later in the
  # session that is running now, so a merge that cannot be done is told and is
  # not a failure. After su or sudo DISPLAY is still set but the server refuses
  # another user, and over ssh the display is that of the machine at the other
  # end, whose resources are not ours to change.
  if [ -z "${DISPLAY:-}" ]; then
    msg "no DISPLAY, skipping xrdb -merge"
  elif [ -n "${SSH_CONNECTION:-}" ]; then
    msg "over ssh, skipping xrdb -merge"
  elif ! err=$(xrdb -merge -nocpp "$xres" 2>&1); then
    # the last line: the ones before it are of the X library
    msg "skipping xrdb -merge: ${err##*$'\n'}"
  fi
}
