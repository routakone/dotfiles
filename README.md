All my home configurations.

# Dependencies

In arch linux, ensure all dependencies are installed by
```
cd pacman/myhome
makepkg --syncdeps --install
```

# Installation

Setup `options` first. Then

```
gpg --receive-keys 0x8DFE60B7327D52D6
```

Then trust and sign the key or just trust it ultimately. Afterwards:

```
git pull --verify-signatures
git clone https://github.com/user827/vimfiles vim
./install.sh
./init.sh
```

The `vim` checkout is required: `lib/install.sh` and `remove_submodule.sh` are
symlinks into it.

- For unattended installation, export `BATCH` with a value.

- zsh is used as the default shell. Use `chsh -s $(which zsh)` to change it.

# Update

Run `updatedots`. Use `--no-verify` to skip the signature check and `--force` to
overwrite existing files without asking.

# Manual setup

- Set nerd console fonts

- Enable tray icons:
```
gnome-extensions enable appindicatorsupport@rgcjonas.gmail.com
```

## For vim
- for blink.nvim: an cargo build --release --target-dir target
- for treesitter: :lua require'nvim-treesitter'.install { 'vim', 'regex', 'lua', 'bash', 'markdown', 'markdown_inline' }

# TODO

- shlib: `waitpid` in `/usr/lib/shlib/utils.sh`, used by `myx` and `mystartx`,
  mishandles a `wait` that a trapped signal interrupts. The retry is
  `wait "$pid" || _RET=$?`, so when the child then exits with 0, `_RET` keeps
  the interrupted value (128 or more). Under `sh` the next round returns 127 and
  logs an error; under `bash` the loop never ends and floods the journal with
  "wait returned 138". Reset `_RET` to 0 before each retry.
