#!/bin/bash
# sourced by init.sh, see run_modules in lib/install.sh

# Mail to the user is kept and shown as a desktop notification.
install_module() {
  # shellcheck disable=SC2154 # modbase is of init.sh
  local confpath="$modbase/mailforward"
  if [ "${skip_mailforward:-}" = 1 ]; then
    warn skipping
    return 0
  fi

  prepare_gen "$confpath/forward" "$L_HOME/.forward" 644 \
    -e "s,@home@,$HOME,g" \
    -e "s,@user@,$USER,g"
}
