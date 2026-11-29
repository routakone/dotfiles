#!/bin/sh

install_module() {
  fc_list=$(fc-list)
  # kitty does not recommend font patching
  #case "$fc_list" in
  #  *'SauceCodePro Nerd Font Mono'*)
  #    ;;
  #  *)
  #    if command -v pacman > /dev/null; then
  #      sudo pacman -S ttf-sourcecodepro-nerd
  #    else
  #      log warn 'Terminal font SauceCodePro Nerd Font Mono is missing'
  #    fi
  #    ;;
  #esac
  case "$fc_list" in
    *'Noto Color Emoji'*)
      ;;
    *)
      # pacman asks for confirmation, so not in an unattended run
      if [ -z "${BATCH:-}" ] && command -v pacman > /dev/null; then
        sudo pacman -S noto-fonts-emoji
      else
        log warn 'Terminal font Noto Font Emoji is missing'
      fi
      ;;
  esac
}
