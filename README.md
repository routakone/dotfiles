All my home configurations.

# Dependencies

In arch linux the dependencies are those of the package in `pacman/myhome`.
Install [shlib](https://github.com/routakone/shlib),
[network-hardening](https://github.com/routakone/network-hardening) and
[yay](https://aur.archlinux.org/packages/yay) first. Some of the others are in
the AUR, so build with yay, which fetches them:

```
cd pacman/myhome
yay --build -i .
```

# Installation

Setup `options` first. Then

```
gpg --receive-keys D47AF080A89B17BA083053B68DFE60B7327D52D6
```

Then trust and sign the key or just trust it ultimately. Afterwards, with this
checkout in `~/dotfiles`:

```
git verify-commit HEAD
dot_files/bin/updatedots
```

It clones [vimfiles](https://github.com/routakone/vimfiles) to `vim` and sets up
both. The `vim` checkout is required: `lib/install.sh`, `install.sh` and the
submodule scripts are symlinks into it. Its setup also builds blink.cmp and
installs the treesitter parsers, so it needs cargo, tree-sitter and network
access.

- For unattended installation, export `BATCH` with a value.

- zsh is used as the default shell. Use `chsh -s $(which zsh)` to change it.

# Update

Run `updatedots`. Use `--no-verify` to skip the signature check and `--force` to
overwrite existing files without asking.

A setup that fails in some module still does the rest, names the failed modules
at the end and exits with an error.

After an update that removed a submodule, `./cleanup.sh` removes what git leaves
of it: its directory, its section in `.git/config` and its clone in
`.git/modules`. It asks about each.

# Checks

`make check` runs shellcheck on the shell scripts, parses the zsh, python and
lua files, loads the configuration of tmux into a server of its own and
compares `.SRCINFO` with its `PKGBUILD`. See `scripts/check.sh`.

It is also the `pre-commit` hook of `scripts/hooks`, which `init.sh` takes into
use, so a commit is not made when a check fails. `git commit --no-verify` makes
one without it.

# Modules

What linking does not cover is done by `modules/<name>.sh`: each defines
`install_module`, which `init.sh` runs after linking `dots` and `dot_files`, in
the order of the names. How a module is run is told at `run_modules` in
`lib/install.sh`. A module can count on

- the `L_*` variables and `modbase` of `init.sh` and the variables of `options`
- the functions of `lib/install.sh`, e.g. `Lln`, `install_file`, `msg`, `error`
- the files of `dot_files` being linked already

A file written under `dots_gen` is linked like the ones in `dot_files`. Write it
on every run: one that no module wrote is removed as left over.

# Notifications

The `mailforward` module writes a `~/.forward` that keeps the mail of the user
and shows each as a desktop notification, `New mail: <subject>`. The user
timers mail when they fail.

The errors of the system are told of by `syswatch` of
[arch-setup](https://github.com/routakone/arch-setup): on the desktop as
notifications, and in tmux the status line has the number of the events not
seen yet as `!<number>`. `syswatch` prints them.

# Manual setup

- Enable tray icons:
```
gnome-extensions enable appindicatorsupport@rgcjonas.gmail.com
```
