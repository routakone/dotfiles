#!/bin/bash
# sourced by init.sh, see run_modules in lib/install.sh

install_module() {
  local fc_list font pkg
  fc_list=$(fc-list : family)
  # The fonts the terminals end up with, see fontconfig/fonts.conf, and the
  # package of each. No patched Nerd font, which kitty advises against: the
  # plain font, and the symbols from a font of their own.
  # Only tell: installing packages is the job of pacman/myhome, which depends
  # on these.
  while IFS=: read -r font pkg; do
    case "$fc_list" in
      *"$font"*)
        ;;
      *)
        warn "Terminal font $font is missing, install $pkg"
        ;;
    esac
  done <<'EOF'
Noto Sans Mono:noto-fonts
Symbols Nerd Font Mono:ttf-nerd-fonts-symbols-mono
Noto Color Emoji:noto-fonts-emoji
EOF
}
