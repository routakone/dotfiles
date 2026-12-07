#!/bin/bash
# sourced by init.sh, see run_modules in lib/install.sh

#Systemd files cannot be symlinked
install_module() {
  # shellcheck disable=SC2154 # modbase is of init.sh
  confpath=$modbase/systemd
  # The copies made on the previous run. A link shows where it came from, a copy
  # does not, so this is how the copy of a removed unit is found.
  local list=$L_GEN_DIR/systemd.installed installed=() old

  mkdir -p "$L_XDG_CONFIG/systemd/user/"

  cd "$confpath" || return
  for f in * user/* user/*/*; do
    if [ ! -f "$f" ] && [ ! -h "$f" ]; then
      continue
    fi
    case "$f" in
      *.sh)
        dst="$L_XDG_CONFIG/systemd/$f"
        Lln "$f" "$dst"
        ;;
      *.in)
        if [ -h "$f" ]; then
          error "assertion error: $f cannot be a link"
        fi
        local dst="$L_XDG_CONFIG/systemd/${f%.in}"
        installed+=("${f%.in}")
        local dstdir="${dst%/*}"
        [ -d "$dstdir" ] || mkdir -v "$dstdir"
        Ltmp
        local tmpdst=$_RET
        sed -e "s,@startups@,$L_XDG_CONFIG/systemd,g" \
          "$f" > "$tmpdst"
        install_file "$tmpdst" "$dst"
        rm -- "$tmpdst"
	;;
      *)
        local dst="$L_XDG_CONFIG/systemd/$f"
        installed+=("$f")
        local dstdir="${dst%/*}"
        [ -d "$dstdir" ] || mkdir -v "$dstdir"
        install_file "$f" "$dst"
	;;
    esac
  done

  if [ -e "$list" ]; then
    while IFS= read -r old; do
      dst=$L_XDG_CONFIG/systemd/$old
      if [ -h "$dst" ] || [ -f "$dst" ]; then
        msg "Removing, no longer here: $dst"
        rm -- "$dst"
      fi
    done < <(comm -23 <(sort -- "$list") <(printf '%s\n' "${installed[@]}" | sort))
  fi
  printf '%s\n' "${installed[@]}" > "$list"

  if [ -n "${XDG_RUNTIME_DIR:-}" ] || [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]
  then
    systemctl --user daemon-reload
  else
    msg "no user session, skipping systemctl --user daemon-reload"
  fi
}
