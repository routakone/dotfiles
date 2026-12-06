#!/bin/sh

install_module() {
  # Ubuntu does not use cpp
  xresgen=$modbase/Xresources/Xresources
  xres=$L_GEN_DIR/home/Xresources
  # Generate aside and rename: ~/.Xresources is a link to $xres, so a failing cpp
  # would otherwise empty it. Not in home/, where a leftover would get linked.
  xrestmp=$L_GEN_DIR/Xresources.tmp
  cpp -P "$xresgen" > "$xrestmp"
  mv -f -- "$xrestmp" "$xres"
  if [ -n "${DISPLAY:-}" ]; then
    xrdb -merge -nocpp "$xres"
  else
    echo "skipping xrdb -merge"
  fi
}
