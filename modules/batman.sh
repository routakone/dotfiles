#!/bin/bash
# sourced by init.sh, see run_modules in lib/install.sh

install_module() {
  for f in "$L_GIT_ROOT"/data/bat-extras/src/*; do
    # an unmatched glob would be linked as "*"
    [ -e "$f" ] || error "data/bat-extras is not checked out, run install.sh"
    out=${f##*/}
    Lln "$f" "$L_USER_BINARIES/${out%.sh}"
  done
}
