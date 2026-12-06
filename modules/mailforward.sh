#!/bin/bash
# sourced by init.sh, see run_modules in lib/install.sh

install_module() {
  local "confpath=$modbase/mailforward" admin
  if [ "${skip_mailforward:-}" = 1 ]; then
    warn skipping
    return 0
  fi

  admin=$mail_admin_user

  if [ "$USER" = "$admin" ]; then
    if [ -z "${mail_listeners:-}" ]; then
      log error "mail_listeners is not set in options"
      return 1
    fi
    prepare_gen "$confpath/forward.admin" "$L_HOME/.forward" 644 \
      -e "s,@home@,$HOME,g" \
      -e "s,@user@,$USER,g" \
      -e "s,@mail_listeners@,$mail_listeners,g"
  else
    prepare_gen "$confpath/forward" "$L_HOME/.forward" 644 \
      -e "s,@home@,$HOME,g" \
      -e "s,@user@,$USER,g" \
      -e "s,@admin@,$admin,g"
  fi
}
