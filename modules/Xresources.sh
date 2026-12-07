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
  if [ -n "${DISPLAY:-}" ]; then
    xrdb -merge -nocpp "$xres"
  else
    msg "no DISPLAY, skipping xrdb -merge"
  fi
}
