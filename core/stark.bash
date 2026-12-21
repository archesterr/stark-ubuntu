# Stark for bash. ~/.bashrc sources this.
# Off: `jarvis off` (reactions) / `jarvis anim off` (opening animation) / STARK_BANNER=0 (no banner) / STARK_PROMPT=0 (keep your prompt).
case $- in *i*) ;; *) return 0 ;; esac
. ~/.local/share/stark/stark-env.sh
_STARK_OFF_FILE=${XDG_CONFIG_HOME:-$HOME/.config}/stark/off
_stark_on() { [[ -z ${STARK_OFF:-} && ! -e $_STARK_OFF_FILE ]]; }

# unknown command: Stark's line, then Ubuntu's own handler (apt suggestions)
if declare -F command_not_found_handle >/dev/null && ! declare -F _stark_orig_cnf >/dev/null; then
  eval "_stark_orig_cnf()$(declare -f command_not_found_handle | tail -n +2)"
fi
command_not_found_handle() {
  _stark_on && [[ -t 2 ]] && stark react notfound "$1"
  if declare -F _stark_orig_cnf >/dev/null; then _stark_orig_cnf "$@"; else printf '%s: command not found\n' "$1" >&2; fi
  return 127
}

# before / after each command (works alongside bash-preexec, starship and friends)
_stark_t0= _stark_ran= _stark_ready= _stark_cmd=
_stark_preexec() {
  _stark_on || return 0
  _stark_cmd=$1 _stark_t0=$SECONDS _stark_ran=1
  [[ -t 1 ]] && case $1 in "git push"*|ssh\ *|"kubectl delete"*|"rm -rf"*|"rm -fr"*) stark react pre "$1" ;; esac
}
_stark_precmd() {
  local rc=$?                                 # first statement: the next PROMPT_COMMAND parts still see the exit status
  if [[ -n $_stark_ran && -t 1 ]] && _stark_on; then
    local dt=$(( SECONDS - ${_stark_t0:-$SECONDS} ))
    if (( rc >= 2 && rc != 127 && rc != 130 && rc != 141 && rc != 148 )); then stark react fail $rc $dt "$_stark_cmd"
    elif (( rc == 0 && dt >= 15 )); then stark react done $dt "$_stark_cmd"
    elif (( rc != 0 && rc != 130 && dt >= 60 )); then stark react fail $rc $dt "$_stark_cmd"; fi
  fi
  _stark_ran=
  return $rc
}
if [[ -n ${bash_preexec_imported:-}${__bp_imported:-} ]]; then          # bash-preexec is loaded: use its hooks
  preexec_functions+=(_stark_preexec); _stark_ready=; precmd_functions=(_stark_precmd "${precmd_functions[@]}")
else
  _stark_debug() {                                                        # first command after a prompt = the user's command
    [[ -n $_stark_ready && -z ${COMP_LINE:-} ]] || return 0
    _stark_ready=
    [[ $BASH_COMMAND == _stark_* ]] && return 0                             # empty Enter: only the prompt hooks ran
    _stark_preexec "$BASH_COMMAND"
  }
  _stark_arm() { _stark_ready=1; }
  [[ -z $(trap -p DEBUG) ]] && trap '_stark_debug' DEBUG                  # never replace someone else's DEBUG trap
  if [[ $(declare -p PROMPT_COMMAND 2>/dev/null) == "declare -a"* ]]; then PROMPT_COMMAND=(_stark_precmd "${PROMPT_COMMAND[@]}" _stark_arm)
  else PROMPT_COMMAND="_stark_precmd${PROMPT_COMMAND:+;$PROMPT_COMMAND};_stark_arm"; fi
fi

# gold prompt, only if you still have Ubuntu's default one (user@host:dir$)
if [[ ${STARK_PROMPT:-1} != 0 && $PS1 == *'\u@\h'* ]]; then
  _stark_git() { local b; b=$(git symbolic-ref --short HEAD 2>/dev/null) && printf ' \001\033[38;2;235;171;23m\002 %s' "$b"; }
  PS1='\[\033[38;2;206;25;38m\]╭─\[\033[1;38;2;238;186;64m\]◆ \u\[\033[0;38;2;79;85;94m\] in \[\033[38;2;231;207;152m\]\w$(_stark_git)\n\[\033[38;2;206;25;38m\]╰─\[\033[38;2;238;186;64m\]❯\[\033[0m\] '
fi
bind 'set colored-stats on' 2>/dev/null; bind 'set colored-completion-prefix on' 2>/dev/null

[[ ${STARK_BANNER:-1} != 0 && -t 1 ]] && stark banner
