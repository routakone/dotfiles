typeset -A __WINCENT

__WINCENT[ITALIC_ON]=$'\e[3m'
__WINCENT[ITALIC_OFF]=$'\e[23m'

load_prompt() {
  # from wincent
  # http://zsh.sourceforge.net/Doc/Release/User-Contributions.html
  autoload -Uz vcs_info
  zstyle ':vcs_info:*' enable git
  zstyle ':vcs_info:*' check-for-changes true
  zstyle ':vcs_info:*' stagedstr "%F{green}●%f" # default 'S'
  zstyle ':vcs_info:*' unstagedstr "%F{red}●%f" # default 'U'
  zstyle ':vcs_info:*' use-simple true
  zstyle ':vcs_info:git+set-message:*' hooks git-untracked
  # The first format is for the prompt, the second (vcs_info_msg_1_) for the
  # window title, see commands.zsh.
  zstyle ':vcs_info:git*:*' formats '[%b%m%c%u] ' '%b' # default ' (%s)-[%b]%c%u-'
  zstyle ':vcs_info:git*:*' actionformats '[%b|%a%m%c%u] ' '%b|%a' # default ' (%s)-[%b|%a]%c%u-'

  function +vi-git-untracked() {
    emulate -L zsh
    if [[ -n $(git ls-files --exclude-standard --others 2> /dev/null) ]]; then
      hook_com[unstaged]+="%F{blue}●%f"
    fi
  }

  RPROMPT_BASE="\${vcs_info_msg_0_}"
  setopt PROMPT_SUBST

  # Anonymous function to avoid leaking variables.
  function () {
    # Check for tmux by looking at $TERM, because $TMUX won't be propagated to any
    # nested sudo shells but $TERM will.
    local TMUXING=$([[ "$TERM" =~ "tmux" ]] && echo tmux)
    if [ -n "$TMUXING" -a -n "$TMUX" ]; then
      # In a a tmux session created in a non-root or root shell.
      local LVL=$(($SHLVL - 1))
    else
      # Either in a root shell created inside a non-root tmux session,
      # or not in a tmux session.
      local LVL=$SHLVL
    fi
    if [[ $EUID -ne 0 ]]; then
      if [[ -n $SUDO_USER ]]; then
        local SUFFIX='%F{yellow}%n%f '$(printf '\u276f%.0s%%f' {1..$LVL})
      else
        local SUFFIX='%f'$(printf '\u276f%.0s%%f' {1..$LVL})
      fi
    else
      local SUFFIX=$(printf '%%%%%%F{red}%.0s%%f' {1..$LVL})
    fi
    # Tells the terminal where a prompt starts (OSC 133): "prefix b" of
    # tmux.conf goes back by these, and kitty has its own keys for them.
    local MARK=$'%{\e]133;A\a%}'
    PS1="${MARK}%F{green}${SSH_TTY:+%n@%m}%f%B${SSH_TTY:+:}%b%F{blue}%B%~%b%F{yellow}%B%(1j.*.)%(?..!)%b%f %B${SUFFIX}%b "
    if [[ -n "$TMUXING" ]]; then
      # Outside tmux, ZLE_RPROMPT_INDENT ends up eating the space after PS1, and
      # prompt still gets corrupted even if we add an extra space to compensate.
      ZLE_RPROMPT_INDENT=0
    fi
  }

  # TODO ignored
  #export RPROMPT=$RPROMPT_BASE
  SPROMPT="zsh: correct %F{red}'%R'%f to %F{red}'%r'%f [%B%Uy%u%bes, %B%Un%u%bo, %B%Ue%u%bdit, %B%Ua%u%bbort]? "

  # TODO
  #function zle-line-init zle-keymap-select {
  #  RPROMPT_BASE="${${KEYMAP/vicmd/-- NORMAL --}/(main|viins)/}"
  #  #RPS2=$RPS1
  #  zle reset-prompt
  #}

  #zle -N zle-line-init
  #zle -N zle-keymap-select
}

if [ "$TERM" != linux ]; then
  load_prompt
fi
