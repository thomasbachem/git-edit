# A fold dissolving against another session's landing tells a stale copy from a revert
# meant by the checkout's sync record – a file brought past the landing names `--base` alone,
# one its sync left unbrought the update alone, and one no mark covers both, the update first
_ST_SCENARIO "\e[1;96m[314] a dissolve against a landing reads the checkout's sync record\e[0m"
local SR_T SR_P

# Makes repo <name> with `f` of twenty lines committed by `sr-me`, as `SR_T`, then another session
# changing its line 12, then line 2 – the caller's uncommitted <line 12>, where given, beside them
_SR_HIST () {
	# Args: <repo name> [<line 12>]
	_ST_PZ_NEW "$1"
	print base > README && git add README && git commit -qm "SR base"
	print -l l{1..20} > f
	GIT_EDIT_ACTOR=sr-me _ST_RUN --commit --text "SR add f" -- f
	SR_T=$(git rev-parse HEAD)
	[ -n "$2" ] && print -l l{1..11} "$2" l{13..20} > f
	print -l l{1..11} P12 l{13..20} > "$TMP/sr-put"
	GIT_EDIT_ACTOR=sr-peer _ST_RUN --commit --text "SR peer 12" --put f="$TMP/sr-put"
	print -l l1 P2 l{3..11} P12 l{13..20} > "$TMP/sr-put"
	GIT_EDIT_ACTOR=sr-peer _ST_RUN --commit --text "SR peer 2" --put f="$TMP/sr-put"
	SR_P=$(git rev-parse HEAD)
}
# Folds `f` whole into `SR_T`, holding line 2 as it was before the landing and a change of line 20
_SR_FOLD () {
	print -l l{1..11} P12 l{13..19} L20 > f
	GIT_EDIT_ACTOR=sr-me _ST_RUN --amend-into="$SR_T" --whole -- f
}

# Brought along, line 2 put back by hand is an edit
_SR_HIST sr-brought
_SR_FOLD
_ST_EQ "a copy brought past the landing reverting its line refuses" "$RC:$(git rev-parse HEAD)" "1:$SR_P"
_ST_OUT_HAS "naming the commit under --base" \
	"^  ${SR_P:0:7} (SR peer 2) is another session's landing, so taking its lines back is yours to mean"
_ST_OUT_LACKS "never the update of a copy brought along" 'predates'

# Left unbrought by a sync its own line 12 conflicted with, the copy predates both landings
_SR_HIST sr-unbrought M12
_ST_EQ "the sync left the conflicting file unbrought" "$(cut -f2 .git/git-edit-unbrought 2>/dev/null)" "f"
_SR_FOLD
_ST_EQ "a copy its sync left unbrought refuses" "$RC:$(git rev-parse HEAD)" "1:$SR_P"
_ST_OUT_HAS "naming its update" "^  Your copy of f predates ${SR_P:0:7} (SR peer 2), another session's landing – bring it up to date"
_ST_OUT_LACKS "never the removal as meant" 'is yours to mean'

# A switch away and back leaves no mark to read, so nothing tells
_SR_HIST sr-unmarked
git checkout -q -b sr-side && git checkout -q main
_SR_FOLD
_ST_EQ "a copy no mark covers refuses" "$RC:$(git rev-parse HEAD)" "1:$SR_P"
_ST_EQ "naming both, the update first" "$(print -r -- "$OUT" | grep -e '^  Your copy of f' -e "^  ${SR_P:0:7} (SR peer 2) is" | cut -c3-6)" \
	"$(print -l "Your" "${SR_P:0:4}")"
unfunction _SR_HIST _SR_FOLD
cd "$TMP/repo"
