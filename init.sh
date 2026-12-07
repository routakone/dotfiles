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

# Remove the links into this checkout whose target is gone, that is, what was
# removed or renamed here. Looks where the links are made file by file. Of the
# home directory that is its top level and the directories that have files
# here: all of it would take too long. Those directories are written down, and
# the next run looks into the ones of this run too: without that a directory
# removed from home/ would keep its links, as ~/.byobu did.
prune_stale_links() {
  local root d link tops=() list=$L_GEN_DIR/home.linked
  root=$(readlink -m -- "$L_GIT_ROOT")
  for d in "$L_GIT_ROOT"/dot_files/home/*/ "$L_GEN_DIR"/home/*/; do
    [ -d "$d" ] || continue
    d=${d%/}
    tops+=("$L_HOME/.${d##*/}")
  done
  for d in "$L_GIT_ROOT"/dot_files/home_nodot/*/ "$L_GEN_DIR"/home_nodot/*/; do
    [ -d "$d" ] || continue
    d=${d%/}
    tops+=("$L_HOME/${d##*/}")
  done
  {
    find "$L_HOME" -maxdepth 1 -xtype l -print0
    # sort -u: a directory is in both lists unless it was added or removed
    {
      printf '%s\n' "$L_XDG_CONFIG" "$L_XDG_DATA" "$L_USER_BINARIES" "${tops[@]}"
      [ ! -e "$list" ] || cat -- "$list"
    } | sort -u | while IFS= read -r d; do
      [ -d "$d" ] || continue
      # The image layers of podman are most of the files under the data
      # directory and no link is made into them. -type l first, as it is
      # answered from the directory entry: -xtype alone stats every file.
      find "$d" -xdev -path "$L_XDG_DATA/containers" -prune -o \
        -type l -xtype l -print0 2> /dev/null || true
    done
  } | while IFS= read -r -d '' link; do
    case "$(readlink -m -- "$link")" in
      "$root"/*)
        # found twice, where one of the directories is inside another
        [ -h "$link" ] || continue
        msg "Removing stale link: $link"
        rm -- "$link"
        ;;
    esac
  done
  if [ ${#tops[@]} -gt 0 ]; then
    printf '%s\n' "${tops[@]}" > "$list"
  else
    : > "$list"
  fi
}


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
gen_start=$(date +%s)
run_modules "$modbase" install_module

# A generated file that no module wrote on this run is left from a module that is
# gone or no longer generates it. A failed module did not get to write its
# files, so then nothing can be told apart.
if [ -z "$g_failed_modules" ]; then
  # the loop reads the pipe, so keep the terminal for the question
  exec 3<&0
  find "$L_GEN_DIR" -mindepth 2 ! -type d ! -newermt "@$((gen_start - 1))" -print0 |
    while IFS= read -r -d '' f; do
      if confirm "remove stale generated file '$f'?" <&3; then
        msg "Removing: $f"
        rm -- "$f"
      fi
    done
  exec 3<&-
fi

debug=
case $- in
  *x* ) debug=true ;;
esac
#A way to handle overwrite policy with ln.
bash ${debug:+-x} "$L_LIB_PATH"/dot_files.sh "${dotargs[@]}" "$L_GIT_ROOT"/dots_gen

prune_stale_links

# The hooks of scripts/hooks, e.g. "make check" before a commit. Those of
# .git/hooks are not in the repository, so they would be on one machine only.
if [ -e "$L_GIT_ROOT"/.git ]; then
  git -C "$L_GIT_ROOT" config core.hooksPath scripts/hooks
fi

[ -z "$g_failed_modules" ] || error "failed modules: $g_failed_modules"
