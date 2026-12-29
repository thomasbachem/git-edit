# The commits below its fork a land names as held in no form are those the target dropped:
# • One amended there, reworded too, or squashed there, isn't – told by author, date and
#   subject, or by the first two where no other commit below the fork shares them, or its change
# • One dropped beside another of its author and date is, as a script makes several in a second
# • So is an empty one, whose change any tip would seem to hold
# • A land with nothing of its own ends its trailer on how many stay out, below a `--base` as well
_ST_SCENARIO "\e[1;96m[443] a land names only what the target dropped\e[0m"
local LG_D
# Commits <content> to <path> on the date given
_S443_C () {
	# Args: <minute> <path> <content> <subject>
	GIT_AUTHOR_DATE="2026-01-02 03:$1:00 +0000" _ST_PZ_C "${@[2,-1]}"
}
_S443_AT () { git log -1 --format=%H --grep="^$1"; }
# Folds <content> into the commit <subject>
_S443_FOLD () {
	# Args: <subject> <path> <content>
	print -r -- "$3" > "$2"
	_ST_RUN --amend-into="$(_S443_AT "$1")" --whole -- "$2"
}

_ST_PZ_NEW lg-kinds
_S443_C 01 a 1 "LG base"
_S443_C 02 b 1 "LG amended"
_S443_C 03 c 1 "LG renamed"
_S443_C 04 d 1 "LG dropped" && LG_D=$(git rev-parse --short HEAD)
_S443_C 05 e 1 "LG taker"
_S443_C 06 e 2 "fixup! LG taker"
_S443_C 07 h 1 "LG stays"
git branch same && git checkout -q -b topic && _S443_C 08 t 1 "LG own" && git checkout -q main
_S443_FOLD "LG amended" b 2
_S443_FOLD "LG renamed" c 2
_ST_RUN -M --text "LG under another name" "$(_S443_AT "LG renamed")"
_ST_RUN -s=auto "$(_S443_AT "fixup! LG taker")"
_ST_RUN -d "$(_S443_AT "LG dropped")"
_ST_EQ "the target amended, renamed, squashed and dropped" "$RC:$(git log --format=%s | tr '\n' '|')" \
	"0:LG stays|LG taker|LG under another name|LG amended|LG base|"
_ST_RUN --land=topic --dry-run
_ST_OUT_HAS "a land counts the dropped" '^1 commit(s) below it main holds in no form now – they stay out:$'
_ST_OUT_HAS "naming it" "^  $LG_D LG dropped$"
_ST_OUT_LACKS "none amended or renamed there" '^  [0-9a-f]* LG \(amended\|renamed\)$'
_ST_RUN --land=same
_ST_EQ "a branch with nothing of its own lands nothing" "$RC:$(git log -1 --format=%s)" "0:LG stays"
_ST_OUT_HAS "its trailer telling what stays out" \
	'^git-edit: ok – refs/heads/main unchanged, nothing to land – 1 commit(s) main dropped stay out$'
_ST_RUN --land=same --base="$(git rev-parse same)"
_ST_OUT_HAS "as it does below a --base" 'unchanged, nothing to land – 1 commit(s) below --base stay out$'

_ST_PZ_NEW lg-kept
_S443_C 01 a 1 "LG base"
_S443_C 02 b 1 "LG amended"
_S443_C 03 h 1 "LG stays"
git branch same
_S443_FOLD "LG amended" b 2
_ST_RUN --land=same
_ST_OUT_HAS "where the target dropped none, the trailer tells of none" '^git-edit: ok – refs/heads/main unchanged, nothing to land$'
_ST_OUT_LACKS "nor any line" 'holds in no form'

_ST_PZ_NEW lg-second
_S443_C 01 a 1 "LG base"
_S443_C 02 b 1 "LG amended"
_S443_C 02 d 1 "LG dropped" && LG_D=$(git rev-parse --short HEAD)
_S443_C 02 h 1 "LG stays"
git branch same
_S443_FOLD "LG amended" b 2
_ST_RUN -d "$(_S443_AT "LG dropped")"
_ST_RUN --land=same
_ST_OUT_HAS "one dropped among commits of one second is named" "^  $LG_D LG dropped$"
_ST_OUT_HAS "alone" 'nothing to land – 1 commit(s) main dropped stay out$'

_ST_PZ_NEW lg-empty
_S443_C 01 a 1 "LG base"
GIT_AUTHOR_DATE="2026-01-02 03:02:00 +0000" git commit -q --allow-empty -m "LG marker" && LG_D=$(git rev-parse --short HEAD)
_S443_C 03 h 1 "LG stays"
git branch same
_ST_RUN -d "$(_S443_AT "LG marker")"
_ST_RUN --land=same
_ST_OUT_HAS "an empty one dropped is named" "^  $LG_D LG marker$"
_ST_OUT_HAS "and counted" 'nothing to land – 1 commit(s) main dropped stay out$'
unfunction _S443_C _S443_AT _S443_FOLD
cd "$TMP/repo"
