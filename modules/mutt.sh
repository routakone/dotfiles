#!/bin/bash
# sourced by init.sh, see run_modules in lib/install.sh

install_module() {
  [ -d "$L_HOME"/Mail ] || mkdir -m 700 "$L_HOME"/Mail
  #[ -f "$L_HOME"/.mutt/norepo/mutt_provider ] || ln -s ../local "$L_HOME"/.mutt/norepo/mutt_provider
}
