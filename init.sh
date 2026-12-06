#!/bin/bash
set -eu

cd "$(dirname "$0")"
if [ ! -e lib/install.sh ]; then
  echo "init.sh: lib/install.sh is a link into the vimfiles checkout, which is missing." >&2
  echo "Clone it to $PWD/vim, see README.md." >&2
  exit 1
fi
if [ ! -e options ]; then
  echo "init.sh: options is missing. Copy options.template to it and edit." >&2
  exit 1
fi
. ./options
export L_GIT_ROOT="$PWD"
export L_LIB_PATH="$L_GIT_ROOT"/lib

# Require full paths
export L_HOME="$HOME"
export L_XDG_CONFIG="${XDG_CONFIG_HOME:=$HOME/.config}"
export L_XDG_DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
export L_GEN_DIR="$L_GIT_ROOT"/dots_gen
L_USER_BINARIES="$(systemd-path user-binaries)"
export L_USER_BINARIES
modbase="$L_GIT_ROOT"/modules


# shellcheck source=lib/install.sh
. "$L_LIB_PATH/install.sh"
# vimfiles is a checkout of its own and is not updated together with this one
is_func report_errors || error "vim/ is older than this checkout, update it: git -C vim pull"
report_errors

OPT_FORCE=false
dotargs=()
for arg; do
  case "$arg" in
    --force)
      OPT_FORCE=true
      dotargs=(--force)
      ;;
    *)
      error "unknown argument: $arg (usage: init.sh [--force])"
      ;;
  esac
done

log notice "(Re)Initializing $(basename "$PWD") with:"
msg "HOME=$L_HOME"
msg "XDG_CONFIG_DIR=$L_XDG_CONFIG"
msg "XDG_DATA_DIR=$L_XDG_DATA"
[ -n "${BATCH:-}" ] || read -rp"press key to continue" ans

msg "Linking dots"
for f in "$L_GIT_ROOT"/dots/*; do Lln "$f" "$L_HOME/.${f##*/}"; done
#for e in "$L_GIT_ROOT"/xdg_config/*; do Lln "$e" "$L_XDG_CONFIG/.${e##*/}"; done

bash "$L_LIB_PATH"/dot_files.sh "${dotargs[@]}" "$L_GIT_ROOT"/dot_files

for dir in bin home home_nodot xdg_config xdg_data; do
  mkdir -p "$L_GEN_DIR"/"$dir"
done


msg "Installing modules"
run_modules "$modbase" install_module

debug=
case $- in
  *x* ) debug=true ;;
esac
#A way to handle overwrite policy with ln.
bash ${debug:+-x} "$L_LIB_PATH"/dot_files.sh "${dotargs[@]}" "$L_GIT_ROOT"/dots_gen

[ -z "$g_failed_modules" ] || error "failed modules: $g_failed_modules"
