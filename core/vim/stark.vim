" Stark colors for vim - uses the terminal's Stark palette (cterm 0-15)
set background=dark
hi clear
if exists("syntax_on") | syntax reset | endif
let g:colors_name = "stark"
set notermguicolors

hi Normal       ctermfg=7    ctermbg=NONE
hi Comment      ctermfg=8    cterm=italic
hi Constant     ctermfg=11
hi String       ctermfg=10
hi Identifier   ctermfg=14
hi Function     ctermfg=11   cterm=bold
hi Statement    ctermfg=2    cterm=bold
hi Type         ctermfg=3
hi PreProc      ctermfg=6
hi Special      ctermfg=13
hi Error        ctermfg=15   ctermbg=1
hi Todo         ctermfg=0    ctermbg=11
hi LineNr       ctermfg=8
hi CursorLineNr ctermfg=11   cterm=bold
hi CursorLine   ctermbg=0    cterm=NONE
hi Visual       ctermfg=0    ctermbg=3
hi Search       ctermfg=0    ctermbg=11
hi StatusLine   ctermfg=0    ctermbg=2    cterm=bold
hi StatusLineNC ctermfg=7    ctermbg=8    cterm=NONE
hi VertSplit    ctermfg=8    ctermbg=NONE cterm=NONE
hi Pmenu        ctermfg=7    ctermbg=8
hi PmenuSel     ctermfg=0    ctermbg=3
hi MatchParen   ctermfg=11   ctermbg=NONE cterm=bold,underline
