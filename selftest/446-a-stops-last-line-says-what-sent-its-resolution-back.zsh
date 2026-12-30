# A stop sending its staged resolution back says why in the trailer, as a caller's filter keeps no
# line above it, and no conflict just met carries such an ending:
# • Markers left in it, or a file mode it changes
# • Lines of a later commit it takes in, that commit named and how many more
_ST_SCENARIO "\e[1;96m[446] a stop's last line says what sent its resolution back\e[0m"
local SB_X SB_L SB_WT SB_ANY="then 'git edit --continue' or 'git edit --abort'"
# Commits <line>... as `f`
_S446_C () {
	# Args: <subject> <line>...
	print -l -- "${@:2}" > f && git add f && git commit -qm "$1"
}
export GIT_EDIT_NO_SELF_RESOLVE=1
_ST_PZ_NEW sb
git config rerere.enabled false
_S446_C "SB base" a b c d && _S446_C "SB X" a b2 c d && SB_X=$(git rev-parse HEAD)
_S446_C "SB L" a b2 l1 c d && SB_L=$(git rev-parse --short=7 HEAD)
_S446_C "SB M" a b2 l1 l2 c d
print -l a b3 l1 l2 c d > f && git add f
_ST_RUN --amend-into="$SB_X" -- f
SB_WT=$(_ST_PZ_WT)
_ST_EQ "a conflict just met ends on its commands" "${${OUT##*$'\n'}##*; }" "$SB_ANY"
git -C "${SB_WT:-$ST_NO_WT}" add f
_ST_RUN --continue
_ST_OUT_HAS "markers staged with it are named last" "^git-edit: conflict – resolve in $SB_WT (f); $SB_ANY – the resolution still holds conflict markers$"
_ST_RESOLVE "${SB_WT:-$ST_NO_WT}" f "$(print -l a b3 c d)"
git -C "${SB_WT:-$ST_NO_WT}" update-index --chmod=+x f
_ST_RUN --continue
_ST_OUT_HAS "a mode it changes too" "$SB_ANY – the resolution changes a file mode$"
git -C "${SB_WT:-$ST_NO_WT}" update-index --chmod=-x f
_ST_RESOLVE "${SB_WT:-$ST_NO_WT}" f "$(print -l a b3 l1 c d)"
_ST_RUN --continue
_ST_OUT_HAS "a later commit's line it takes in" "$SB_ANY – the resolution takes in what $SB_L changes, 'git edit --continue' again keeps it$"
_ST_RESOLVE "${SB_WT:-$ST_NO_WT}" f "$(print -l a b3 l1 l2 c d)"
_ST_RUN --continue
_ST_OUT_HAS "and how many more commits' lines" "takes in what $SB_L changes and 1 more, 'git edit"
_ST_RUN --abort
git restore --staged f && git checkout -q -- f
unset GIT_EDIT_NO_SELF_RESOLVE
