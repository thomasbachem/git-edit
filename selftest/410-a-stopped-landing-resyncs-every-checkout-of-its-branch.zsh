# A branch checked out twice (`git worktree add -f`) has both checkouts' index entries re-synced
# however its landing stops once the branch moved, so a peer's plain commit in either takes nothing
# back – a `reference-transaction` hook holds the move open for the stop:
# • A second signal stopping the run there puts in place what its hold re-synced in each, named
# • A SIGKILL there leaves both index locks and copies – the next run breaks and removes them,
#   re-syncing and naming both, one in the other checkout with nothing stranded broken all the same
# • A lock naming no holder there keeps that re-sync owed, named with its step, until it is free
_ST_SCENARIO "\e[1;96m[410] a stopped landing re-syncs every checkout of its branch\e[0m"
local SR_TW SR_X SR_P SR_GD SR_TGD
local -i SR_I

# Makes repo `pz-sr<name>` with `x.txt` to drop, `main` checked out twice, and the hook holding the
# move of `main` open once armed – `$TMP/sr-in` made, `$TMP/sr-go` waited for, `$TMP/sr-out` after
_P410_REPO () {
	# Args: <name>
	_ST_PZ_NEW "sr$1"
	_ST_PZ_C base.txt base "SR base"
	_ST_PZ_C x.txt x "SR x"
	SR_X=$(git rev-parse HEAD)
	_ST_PZ_C o.txt o "SR o"
	SR_TW=$TMP/sr-tw$1
	rm -rf "${TMP:?}/sr-tw$1"
	git worktree add -q -f "$SR_TW" main
	SR_GD=$(git rev-parse --path-format=absolute --git-dir)
	SR_TGD=$(git -C "$SR_TW" rev-parse --path-format=absolute --git-dir)
	mkdir -p "$SR_GD/hooks"
	{
		print -r -- '#!/bin/sh'
		print -r -- '[ "$1" = committed ] || exit 0'
		print -r -- "grep -q ' refs/heads/main\$' || exit 0"
		print -r -- "[ -e ${(q)TMP}/sr-arm ] || exit 0"
		print -r -- "rm -f ${(q)TMP}/sr-arm; : > ${(q)TMP}/sr-in; ${(q)TMP}/st-hold ${(q)TMP}/sr-go; : > ${(q)TMP}/sr-out"
	} > "$SR_GD/hooks/reference-transaction"
	chmod +x "$SR_GD/hooks/reference-transaction"
	rm -f "$TMP/sr-in" "$TMP/sr-go" "$TMP/sr-out"
	: > "$TMP/sr-arm"
}
# Drops `x.txt` in the background, sending <signal>... once its move is held open, then lets it go
_P410_STOP () {
	# Args: <signal>...
	local S
	GIT_EDIT_ACTOR=A GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" -d "$SR_X" </dev/null >"$TMP/sr-run" 2>&1 &
	SR_P=$!
	SR_I=0; until [ -e "$TMP/sr-in" ] || ! kill -0 $SR_P 2>/dev/null || (( ++SR_I > 1200 )); do sleep 0.1; done
	for S in "$@"; do kill -$S $SR_P; done
	: > "$TMP/sr-go"
	wait $SR_P
	RC=$?
	SR_I=0; until [ -e "$TMP/sr-out" ] || (( ++SR_I > 1200 )); do sleep 0.1; done
	OUT=$(<"$TMP/sr-run")
}
# Checks both indexes stage nothing, hold no lock and no run's copy, and a peer's plain commit
# in the other checkout takes its own staging alone, what was dropped staying dropped
_P410_CLEAN () {
	# Args: <what stopped>
	local -a LEFT
	LEFT=("$SR_GD"/index.lock(N) "$SR_GD"/index.git-edit.*(N) "$SR_TGD"/index.lock(N) "$SR_TGD"/index.git-edit.*(N))
	_ST_EQ "${1}: both checkouts stage nothing, no lock or copy left" \
		"$(git diff --cached --name-only HEAD):$(git -C "$SR_TW" diff --cached --name-only HEAD):${#LEFT}" "::0"
	print -r -- peer > "$SR_TW/p.txt" && git -C "$SR_TW" add p.txt && git -C "$SR_TW" commit -qm "SR peer"
	_ST_EQ "${1}: a peer's plain commit in the other checkout takes its own staging alone" \
		"$(git diff-tree --no-commit-id --name-status -r main | tr '\t\n' ' ;'):$(git cat-file -e main:x.txt 2>/dev/null && echo back)" "A p.txt;:"
}

# A second signal in the move's hook stops the run – its hold's copies put in place in both
_P410_REPO 2
_P410_STOP INT TERM
_ST_EQ "a second signal as the move commits stops the run, the branch moved" \
	"$(( RC == 130 || RC == 143 )):$(git log -1 --format=%s main)" "1:SR o"
_ST_OUT_HAS "naming each checkout's entry re-synced" \
	"^git-edit: error – stopped by SIG.* – index entries re-synced to it: x\\.txt – also checked out at .*/sr-tw2, index entries re-synced there: x\\.txt\$"
_P410_CLEAN "stopped by a second signal"

# A SIGKILL there leaves both locks naming the dead run, each copy beside them
_P410_REPO 9
_P410_STOP KILL
_ST_EQ "a run SIGKILLed as its move commits leaves both index locks naming it, x.txt staged in both" \
	"$(sed 's/ .*//' "$SR_GD/index.lock" 2>/dev/null):$(sed 's/ .*//' "$SR_TGD/index.lock" 2>/dev/null):$([ -e "$SR_TGD/index.git-edit.${SR_P}" ] && echo copy):$(git diff --cached --name-only HEAD):$(git -C "$SR_TW" diff --cached --name-only HEAD)" \
	"${SR_P}:${SR_P}:copy:x.txt:x.txt"
_ST_RUN --status
_ST_OUT_HAS "the next run re-syncs and names each checkout's entry" \
	"journaled from the reflog: drop ${SR_X:0:7} by A (.*) – index entries re-synced to it: x\\.txt – also checked out at .*/sr-tw9, index entries re-synced there: x\\.txt\$"
_P410_CLEAN "SIGKILLed"

# Nothing stranded in the other checkout, a peer's staging there, its dead lock goes all the same
_P410_REPO k
print -r -- peer-x > "$SR_TW/x.txt" && git -C "$SR_TW" add x.txt
_P410_STOP KILL
_ST_RUN --status
_ST_OUT_HAS "the next run re-syncs the first checkout's entry" "journaled from the reflog: .* – index entries re-synced to it: x\\.txt\$"
_ST_EQ "the other checkout's dead lock broken, the peer's staging there kept" \
	"$([ -e "$SR_TGD/index.lock" ] && echo locked):$(git -C "$SR_TW" diff --cached --name-only HEAD):$(git -C "$SR_TW" show :x.txt)" ":x.txt:peer-x"

# A lock naming no holder in the other checkout stays, that re-sync owed till it is free
_P410_REPO l
_P410_STOP KILL
: > "$SR_TGD/index.lock"
_ST_RUN --status
_ST_OUT_HAS "a lock naming no holder there keeps its entry, named with its step" \
	"– also checked out at .*/sr-twl, index locked, so still staged as before it: x\\.txt – once it is free, re-sync each still so: cd .*sr-twl.* && git diff-index --cached --exit-code --name-only [0-9a-f]\{12\} -- x\\.txt && git restore --staged -- x\\.txt$"
_ST_EQ "that lock left, x.txt staged there still, the first checkout re-synced" \
	"$([ -e "$SR_TGD/index.lock" ] && echo locked):$(git -C "$SR_TW" diff --cached --name-only HEAD):$(git diff --cached --name-only HEAD)" "locked:x.txt:"
rm -f "$SR_TGD/index.lock" "$SR_TGD"/index.git-edit.*(N)
_ST_RUN --status
_ST_OUT_HAS "once it is free, the next run re-syncs it" \
	"stopped before re-syncing the index: drop ${SR_X:0:7} by A (.*) – also checked out at .*/sr-twl, index entries re-synced there: x\\.txt\$"
_P410_CLEAN "a lock held there"
cd "$TMP/repo"
