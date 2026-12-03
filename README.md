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
git clone https://github.com/routakone/vimfiles vim
./install.sh
./init.sh
vim/install.sh
vim/init.sh
```

The `vim` checkout is required: `lib/install.sh` and `remove_submodule.sh` are
symlinks into it. `vim/init.sh` also builds blink.cmp and installs the
treesitter parsers, so it needs cargo and network access.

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
