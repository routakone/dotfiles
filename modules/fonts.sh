#!/bin/bash
# sourced by init.sh, see run_modules in lib/install.sh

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
      # only tell: installing packages is the job of pacman/myhome, which
      # depends on this one
      warn 'Terminal font Noto Color Emoji is missing, install noto-fonts-emoji'
      ;;
  esac
}
