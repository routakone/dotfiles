autoload -Uz zargs
compdef _precommand an

zman() {
  cman $1 zshall
}

autoload -Uz tetris

# mess -- switch to current mess folder, creating it if needed
# 17may2008  +chris+
mess() {
  # %G and not %Y: the year the week belongs to, 2026/53 on 1 Jan 2027
  local dir=~/mess/$(date +%G/%V)
  [[ -d $dir ]] || {
    mkdir -p $dir
    ln -sfn $dir ~/mess/current
    echo "Created $dir."
  }
  cd ~/mess/current
}
hash -d mess=~/mess/current

#complete from tmux buffer
_tmux_pane_words() {
  local expl
  local -a w
  if [[ -z "$TMUX_PANE" ]]; then
    _message "not running inside tmux!"
    return 1
  fi
  w=( ${(u)=$(tmux capture-pane \; show-buffer \; delete-buffer)} )
  _wanted values expl 'words from current tmux pane' compadd -a w
}

zle -C tmux-pane-words-prefix   complete-word _generic
#zle -C tmux-pane-words-anywhere complete-word _generic
bindkey '^XS' tmux-pane-words-prefix
#bindkey '^Xt' tmux-pane-words-prefix
#TODO: pointless with complete inword? ( 21-Feb-2013, John Doe )
#bindkey '^X^X' tmux-pane-words-anywhere
zstyle ':completion:tmux-pane-words-(prefix|anywhere):*' completer _tmux_pane_words
zstyle ':completion:tmux-pane-words-(prefix|anywhere):*' ignore-line current
#zstyle ':completion:tmux-pane-words-anywhere:*' matcher-list 'b:=* m:{A-Za-z}={a-zA-Z}'



move() {
  emulate  -L  zsh
  local src=$1 dst=$2
  if [ -d $src ]; then
    if [ -d $dst ]; then
      src=${src%/}
    else
      src=${src%/}/
    fi
  fi
  rsync -Pha --remove-source-files $src $dst
  # N: a directory without subdirectories must not stop at "no matches found"
  if [ -d $src ]; then
    rmdir $src/**/*(N/od) $src
  fi
}



# hooks

load_hooks() {
  autoload -Uz add-zsh-hook

  function -set-tab-and-window-title() {
    emulate -L zsh
    # The text is a directory, a branch or a command, and none of it is to be
    # expanded: print -P would run a $(command) or `command` in it, since
    # PROMPT_SUBST is set, and expand its % sequences. A control character in
    # it would end the escape sequence and start one of its own.
    local title=${1//[[:cntrl:]]/}
    print -rn -- $'\e]0;'"$title"$'\a'
    if [ -n "$TMUX" ]; then
      print -rn -- $'\ek'"$title"$'\e\\'
    fi
  }

  # Executed before displaying prompt.
  function -update-window-title-precmd() {
    emulate -L zsh
    # Show $PWD (for context) followed by the branch, which is the second
    # format of vcs_info in prompt.zsh, or by the shell outside a repository.
    -set-tab-and-window-title "$(basename $PWD) > ${vcs_info_msg_1_:-zsh}"
  }
  # Added to precmd below, after the hook that runs vcs_info.

  # Executed before executing a command: $2 is one-line (truncated) version of
  # the command.
  function -update-window-title-preexec() {
    emulate -L zsh
    setopt EXTENDED_GLOB

    # Skip ENV=settings, sudo, ssh; show first distinctive word of command;
    # mostly stolen from:
    #   https://github.com/robbyrussell/oh-my-zsh/blob/master/lib/termsupport.zsh
    local TRIMMED="${2[(wr)^(*=*|mosh|ssh|sudo|an|-*)]}"
    # Show $PWD (for context) followed by the running command.
    -set-tab-and-window-title "$(basename $PWD) > $TRIMMED"
  }
  add-zsh-hook preexec -update-window-title-preexec

  # -g: without it the type would last only until this function returns, and
  # the elapsed time would be in whole seconds
  typeset -gF SECONDS
  function -record-start-time() {
    emulate -L zsh
    ZSH_START_TIME=${ZSH_START_TIME:-$SECONDS}
  }
  add-zsh-hook preexec -record-start-time

  function -report-start-time() {
    emulate -L zsh
    if [ $ZSH_START_TIME ]; then
      local DELTA=$(($SECONDS - $ZSH_START_TIME))
      local DAYS=$((~~($DELTA / 86400)))
      local HOURS=$((~~(($DELTA - $DAYS * 86400) / 3600)))
      local MINUTES=$((~~(($DELTA - $DAYS * 86400 - $HOURS * 3600) / 60)))
      local SECS=$(($DELTA - $DAYS * 86400 - $HOURS * 3600 - $MINUTES * 60))
      local ELAPSED=''
      test "$DAYS" != '0' && ELAPSED="${DAYS}d"
      test "$HOURS" != '0' && ELAPSED="${ELAPSED}${HOURS}h"
      test "$MINUTES" != '0' && ELAPSED="${ELAPSED}${MINUTES}m"
      if [ "$ELAPSED" = '' ]; then
        SECS="$(print -f "%.2f" $SECS)s"
      elif [ "$DAYS" != '0' ]; then
        SECS=''
      else
        SECS="$((~~$SECS))s"
      fi
      ELAPSED="${ELAPSED}${SECS}"
      RPROMPT="%F{cyan}%{$__WINCENT[ITALIC_ON]%}${ELAPSED}%{$__WINCENT[ITALIC_OFF]%}%f $RPROMPT_BASE"
      unset ZSH_START_TIME
    else
      RPROMPT="$RPROMPT_BASE"
    fi
  }
  add-zsh-hook precmd -report-start-time

  #add-zsh-hook precmd bounce

  function -auto-ls-after-cd() {
    emulate -L zsh
    # Only in response to a user-initiated `cd`, not indirectly (eg. via another
    # function).
    # cd is a function (aliases.zsh), which adds one more shfunc level, and
    # z and zi of zoxide add three: z, __zoxide_z, __zoxide_cd.
    if [[ $ZSH_EVAL_CONTEXT == toplevel:shfunc ||
          ( $ZSH_EVAL_CONTEXT == toplevel:shfunc:shfunc && $funcstack[2] == cd ) ||
          ( $ZSH_EVAL_CONTEXT == toplevel:shfunc:shfunc:shfunc:shfunc &&
            $funcstack[2] == __zoxide_cd && $funcstack[4] == (z|zi) ) ]]; then
      ls -a
    fi
  }
  add-zsh-hook chpwd -auto-ls-after-cd

  # Remember each command we run.
  function -record-command() {
    __WINCENT[LAST_COMMAND]="$2"
  }
  add-zsh-hook preexec -record-command

  # Update vcs_info after every command. Any of them may have changed the
  # state, and the first word does not tell which: an git pull, nvim, make.
  function -maybe-show-vcs-info() {
    local LAST="$__WINCENT[LAST_COMMAND]"

    # In case user just hit enter, overwrite LAST_COMMAND, because preexec
    # won't run and it will otherwise linger.
    __WINCENT[LAST_COMMAND]="<unset>"

    if [[ $PWD != $__WINCENT[VCS_PWD] ]]; then
      # First prompt, or the directory changed by whatever means.
      __WINCENT[VCS_PWD]=$PWD
      vcs_info
      return
    fi

    # Nothing ran: the user just hit enter.
    [[ $LAST == "<unset>" ]] || vcs_info
  }
  add-zsh-hook precmd -maybe-show-vcs-info
  add-zsh-hook precmd -update-window-title-precmd
}
if [ "$TERM" != linux ]; then
  load_hooks
fi

# adds `cdr` command for navigating to recent directories
autoload -Uz chpwd_recent_dirs cdr add-zsh-hook
add-zsh-hook chpwd chpwd_recent_dirs

# enable menu-style completion for cdr
zstyle ':completion:*:*:cdr:*:*' menu selection

# fall through to cd if cdr is passed a non-recent dir as an argument
zstyle ':chpwd:*' recent-dirs-default true

# z goes to the most used directory that has the given words in its path, and
# zi asks with fzf. After compinit, for the completion of z.
if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
fi
