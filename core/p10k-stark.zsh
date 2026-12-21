# Stark overrides for Powerlevel10k - sourced after ~/.p10k.zsh
# Force every segment color to the Stark greens first, so no stock red/yellow/blue is left.
for _p in ${(M)${(k)parameters}:#POWERLEVEL9K_*FOREGROUND}; do typeset -g $_p='#f0bf4e'; done
for _p in ${(M)${(k)parameters}:#POWERLEVEL9K_*BACKGROUND}; do typeset -g $_p='#881119'; done
unset _p

typeset -g POWERLEVEL9K_OS_ICON_FOREGROUND='#e7cf98'
typeset -g POWERLEVEL9K_DIR_FOREGROUND='#f0bf4e'
typeset -g POWERLEVEL9K_DIR_ANCHOR_FOREGROUND='#e7cf98'
typeset -g POWERLEVEL9K_DIR_SHORTENED_FOREGROUND='#ce1926'
typeset -g POWERLEVEL9K_VCS_CLEAN_FOREGROUND='#f0c153'
typeset -g POWERLEVEL9K_VCS_MODIFIED_FOREGROUND='#e7cf98'
typeset -g POWERLEVEL9K_VCS_UNTRACKED_FOREGROUND='#ebab17'
typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND='#f0bf4e'
typeset -g POWERLEVEL9K_PROMPT_CHAR_ERROR_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND='#eeba40'
typeset -g POWERLEVEL9K_STATUS_ERROR_FOREGROUND='#eeba40'
typeset -g POWERLEVEL9K_KUBECONTEXT_DEFAULT_FOREGROUND='#6a737f'
typeset -g POWERLEVEL9K_TIME_FOREGROUND='#6d7683'
(( ${+functions[p10k]} )) && p10k reload 2>/dev/null
