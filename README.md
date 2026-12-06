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

# Notifications of system events

With [arch-setup](https://github.com/routakone/arch-setup) sec mails the errors
of the journal to root. The `mailforward` module writes a `~/.forward` that
tells the users of them on the desktop, without what the journal says: a user
may not be allowed to read it.

- Alias root to an account of its own in `/etc/postfix/aliases` and run
  `postalias` on the file. Postfix does not run the commands of the `.forward`
  of root as root. The mails stay in the mailbox of that account.
- In the `options` of every user set `mail_admin_user` to that account, and in
  its own `options` also `mail_listeners` to the users to tell. Run
  `updatedots` as each.

The `.forward` of the account runs `admin_notify.sh`, which mails the listeners
a subject and nothing else: the kind of the event, which is the `desc` of the
sec rule. So keep the logged line out of `desc`. The `.forward` of a listener
runs `notify_email_subject.sh`, which shows the subject as a critical
notification. Any other mail is shown as `New mail: <subject>`.

Who sent a mail is read from the `Received` header that postfix adds, which
has the uid of the sender, and not from `From`, which the sender writes.

A notification that nothing can show, as when the user is not logged in, is
kept in `~/.local/state/mail-notify/pending`. `mail-notify.service` shows the
kept ones together once something shows notifications: it starts at the login
and when one is kept.

# Manual setup

- Set nerd console fonts

- Enable tray icons:
```
gnome-extensions enable appindicatorsupport@rgcjonas.gmail.com
```
