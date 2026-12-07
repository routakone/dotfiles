#!/bin/bash
set -eu

# shellcheck source=install.sh
. "$L_LIB_PATH/install.sh"

# The base directories are not created without telling
make_basedir() {
  [ -d "$1" ] && return 0
  msg "Creating $1"
  [ -n "${BATCH:-}" ] || read -rp"press key to continue" _
  mkdir -p -- "$1"
}

get_installpath() {
  local conffile="$1"
  case "$conffile" in
    "$myroot"/home/*)
      installpath=$L_HOME/.${conffile#"$myroot/home/"}
      ;;
    "$myroot"/home_nodot/*)
      installpath=$L_HOME/${conffile#"$myroot/home_nodot/"}
      ;;
    "$myroot"/xdg_config/*)
      installpath=$L_XDG_CONFIG/${conffile#"$myroot/xdg_config/"}
      make_basedir "$L_XDG_CONFIG"
      ;;
    "$myroot"/bin/*)
      installpath=$L_USER_BINARIES/${conffile#"$myroot/bin/"}
      ;;
    "$myroot"/xdg_data/*)
      installpath=$L_XDG_DATA/${conffile#"$myroot/xdg_data/"}
      make_basedir "$L_XDG_DATA"
      ;;
    *)
      error "unknown path: $conffile"
      ;;
  esac
  if [ "$islinkdir" = 1 ]; then
    installpath=${installpath%.linkdir}
  fi
}

# read by confirm of install.sh
# shellcheck disable=SC2034
OPT_FORCE=false
if [ "$1" = --force ]; then
  # shellcheck disable=SC2034
  OPT_FORCE=true
  shift
fi

# NOTE this file is linked to multiple locations
myroot=$1
myroot=$(cd "$myroot" && pwd)



exec 3<&0
for dir in \
  "$myroot"/bin \
  "$myroot"/home \
  "$myroot"/home_nodot \
  "$myroot"/xdg_config \
  "$myroot"/xdg_data
do
  [ -d "$dir" ] || { log info "$dir does not exist"; continue; }

  #TODO only skip chmod of type f
  find "$dir" -mindepth 1 \( -type d -name '*.linkdir' -prune -print \) -o -print | while read -r conffile; do
    #TODO might need
    [ "${conffile##*/}" = .gitignore ] && continue
    islinkdir=0
    case "$conffile" in *.linkdir) islinkdir=1 ;; esac

    get_installpath "$conffile" <&3

    if [ -d "$conffile" ] && [ ! -h "$conffile" ] && [ "$islinkdir" = 0 ]; then
      if [ -h "$installpath" ]; then
        if ! confirm "remove link '$installpath'?" <&3; then
          warn "skipping $installpath"
          continue
        fi
        rm -- "$installpath"
      fi
      [ -d "$installpath" ] || mkdir "$installpath"
    else
      installdir=${installpath%/*}
      [ -d "$installdir" ] || mkdir -p "$installdir" || { warn "skipping $installpath"; continue; }
      Lln "$conffile" "$installpath" <&3
    fi
  done

  basedir=${dir##*/}
  [ -f "$myroot/${basedir}"_perms.sh ] && sh "$myroot/${basedir}"_perms.sh "$L_HOME"
done
#TODO others too
exit 0
