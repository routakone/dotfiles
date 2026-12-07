#!/bin/bash
# Checks the files of this repository: "make check".
#
# By its first line or its name, a file goes to shellcheck, or to the parser of
# zsh, python or lua. None of those is run. The configuration of tmux is: it
# is loaded into a tmux server started for that. Also checked: that .SRCINFO
# is the one of PKGBUILD.
# The links, which are files of the vimfiles checkout and of the submodules,
# are left to their own repositories.
#
# A check whose program is missing is skipped, and said to be.
set -eu

cd "$(dirname "$0")"/..

failed=0
skipped=

have() {
  if command -v "$1" > /dev/null; then
    return 0
  fi
  case " $skipped " in
    *" $1 "*) ;;
    *) skipped="${skipped:+$skipped }$1" ;;
  esac
  return 1
}

fail() {
  echo "check: $1" >&2
  failed=$((failed + 1))
}

sh_files=() zsh_files=() py_files=() lua_files=() tmux_files=()
while read -r mode _ _ f; do
  # not the links and not the submodules
  [ "$mode" = 100644 ] || [ "$mode" = 100755 ] || continue
  # removed, and the removal not committed yet
  [ -f "$f" ] || continue
  first=
  IFS= read -r first < "$f" || true
  case "$first" in
    '#!'*zsh*) zsh_files+=("$f") ;;
    '#!'*python*) py_files+=("$f") ;;
    '#!'*sh*) sh_files+=("$f") ;;
    *)
      case "$f" in
        *.zsh|dots/zshrc|dots/zprofile|dots/zlogin) zsh_files+=("$f") ;;
        *.lua) lua_files+=("$f") ;;
        dots/tmux.conf|dots/tmux/*.conf) tmux_files+=("$f") ;;
      esac
      ;;
  esac
done < <(git ls-files -s)

if have shellcheck; then
  # -x: read what a script sources, where it is found. SC1091: what is not
  # found is not here to check, as shlib and the options of init.sh.
  shellcheck -x -e SC1091 "${sh_files[@]}" || fail "shellcheck"
fi

if have zsh; then
  for f in "${zsh_files[@]}"; do
    zsh -n "$f" || fail "zsh -n $f"
  done
fi

if have python3; then
  for f in "${py_files[@]}"; do
    # only parsed: compiling would write a cache beside the file
    python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read(), sys.argv[1])' "$f" ||
      fail "python $f"
  done
fi

if have luac; then
  for f in "${lua_files[@]}"; do
    luac -p "$f" || fail "luac -p $f"
  done
fi

if have tmux; then
  # Loaded, and not only parsed as source-file -n would: tmux tells of an
  # option or a value it does not know only when it sets it. Into a server of
  # its own, which has neither the configuration nor the sessions of the user.
  socket=check-$$
  tmux -L "$socket" -f /dev/null new-session -d 'sleep 600'
  for f in "${tmux_files[@]}"; do
    tmux -L "$socket" source-file "$f" || fail "tmux source-file $f"
  done
  tmux -L "$socket" kill-server
fi

if have makepkg; then
  for f in pacman/*/PKGBUILD; do
    dir=${f%/*}
    (cd "$dir" && makepkg --printsrcinfo | diff -u .SRCINFO -) ||
      fail "$dir/.SRCINFO is not that of its PKGBUILD: makepkg --printsrcinfo > .SRCINFO"
  done
fi

count=$((${#sh_files[@]} + ${#zsh_files[@]} + ${#py_files[@]} + ${#lua_files[@]} + ${#tmux_files[@]}))
[ -z "$skipped" ] || echo "check: skipped, not installed: $skipped" >&2
if [ "$failed" != 0 ]; then
  echo "check: $failed of the checks failed" >&2
  exit 1
fi
echo "check: $count files ok"
