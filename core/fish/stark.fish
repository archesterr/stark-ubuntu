# Stark for fish. Installed as ~/.config/fish/conf.d/stark.fish
# Off: `jarvis off` (reactions) / `jarvis anim off` (opening animation) / set -U STARK_BANNER 0 (no banner).
status is-interactive; or exit
function stark; ~/.local/share/stark/stark $argv; end
function jarvis; ~/.local/share/stark/stark $argv; end
function __stark_on; test -z "$STARK_OFF"; and not test -e (set -q XDG_CONFIG_HOME; and echo $XDG_CONFIG_HOME; or echo ~/.config)/stark/off; end

# colors: ls, grep, man/less, fzf, sudo, and fish's own syntax colors (this session only, your saved ones stay)
set -gx LS_COLORS (sh -c '. ~/.local/share/stark/stark-env.sh; printf %s "$LS_COLORS"')
set -gx GREP_COLORS 'mt=1;38;2;238;186;64:fn=38;2;235;171;23:ln=38;2;206;25;38:bn=38;2;206;25;38:se=38;2;164;20;30'
set -q SUDO_PROMPT; or set -gx SUDO_PROMPT (printf '\e[38;2;240;191;78m◆ Authorization required, sir. Password for %%p: \e[0m')
set -gx LESS_TERMCAP_mb (printf '\e[1;38;2;238;186;64m'); set -gx LESS_TERMCAP_md (printf '\e[1;38;2;238;186;64m'); set -gx LESS_TERMCAP_me (printf '\e[0m')
set -gx LESS_TERMCAP_so (printf '\e[38;2;8;10;12;48;2;235;171;23m'); set -gx LESS_TERMCAP_se (printf '\e[0m')
set -gx LESS_TERMCAP_us (printf '\e[4;38;2;231;207;152m'); set -gx LESS_TERMCAP_ue (printf '\e[0m')
string match -q '*eeba40*' -- "$FZF_DEFAULT_OPTS"; or set -gx FZF_DEFAULT_OPTS "$FZF_DEFAULT_OPTS --color=bg:-1,fg:#d2cdc3,hl:#eeba40,fg+:#eddbb0,bg+:#881119,hl+:#f0bf4e,info:#ebab17,prompt:#eeba40,pointer:#eeba40,marker:#f0c153,spinner:#ce1926,header:#dc1b28,border:#a4141e"
set -g fish_color_command eeba40; set -g fish_color_keyword ebab17; set -g fish_color_quote f0bf4e
set -g fish_color_redirection f0c153; set -g fish_color_end ce1926; set -g fish_color_error 7a8390 --underline
set -g fish_color_param d2cdc3; set -g fish_color_option f0c153; set -g fish_color_comment 555c65
set -g fish_color_operator e7cf98; set -g fish_color_escape e7cf98; set -g fish_color_autosuggestion 555c65
set -g fish_color_valid_path --underline; set -g fish_color_cwd e7cf98; set -g fish_color_user eeba40
set -g fish_color_host ebab17; set -g fish_color_search_match --background=881119; set -g fish_color_selection --background=a4141e
set -g fish_pager_color_prefix eeba40; set -g fish_pager_color_completion d2cdc3; set -g fish_pager_color_description 6a737f
set -g fish_color_status f0bf4e

# unknown command: Stark's line, then fish's / Ubuntu's own handler
functions -q __stark_orig_cnf; or functions -q fish_command_not_found; and functions -c fish_command_not_found __stark_orig_cnf
function fish_command_not_found
    __stark_on; and isatty stderr; and stark react notfound $argv[1]
    functions -q __stark_orig_cnf; and __stark_orig_cnf $argv; or printf '%s: command not found\n' $argv[1] >&2
end
function __stark_preexec --on-event fish_preexec
    __stark_on; and isatty stdout; or return
    string match -qr '^(git push|ssh |kubectl delete|rm -rf|rm -fr)' -- $argv[1]; and stark react pre $argv[1]
end
function __stark_postexec --on-event fish_postexec
    set -l rc $status
    __stark_on; and isatty stdout; or return
    if test $rc -ge 2; and not contains $rc 127 130 141 148
        stark react fail $rc (math -s0 $CMD_DURATION / 1000) $argv[1]
    else if test $rc -eq 0; and test "$CMD_DURATION" -ge 15000
        stark react done (math -s0 $CMD_DURATION / 1000) $argv[1]
    else if test $rc -ne 0; and test $rc -ne 130; and test "$CMD_DURATION" -ge 60000
        stark react fail $rc (math -s0 $CMD_DURATION / 1000) $argv[1]
    end
end

# the banner replaces fish's greeting
set -g fish_greeting
test "$STARK_BANNER" != 0; and isatty stdout; and stark banner
