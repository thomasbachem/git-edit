# A run losing the race to a commit landed inside a range it names, or above the tip it places
# after, re-runs on the commits it saw and places at the top it meant:
# • A dropped, moved or squashed range leaving the winner's commit alone – one end rewritten
# • A move or a commit `--after` the tip, however spelled, landing above the winner's commit
_ST_SCENARIO "\e[1;96m[327] a re-run takes a range as named and the top as the top\e[0m"

# Makes a repo of commits `A` to `D`, each adding its own file, and a gate landing `N`
# (adding `n.txt`) right after <subject> on its first run – on top where none is named
_RT_NEW () {
	# Args: <repo name> [<subject>]
	local S
	_ST_PZ_NEW "$1"
	_ST_PZ_C base.txt base "base"
	for S in A B C D; do
		_ST_PZ_C "${S:l}.txt" "${S:l}" "$S"
	done
	cat > "$TMP/rt-race.sh" <<RACE
#!/bin/sh
[ -e "$TMP/rt-$1.fired" ] && exit 0
: > "$TMP/rt-$1.fired"
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE
cd "$TMP/pz-$1" || exit 1
OLD=\$(git rev-parse refs/heads/main)
AT=\$(git log --format='%H %s' \$OLD | awk '\$2 == "${2:-D}" { print \$1 }')
git worktree add -q --detach "$TMP/rt-$1-peer" \$AT || exit 1
cd "$TMP/rt-$1-peer" && echo n > n.txt && git add n.txt && git commit -qm N || exit 1
[ \$AT = \$OLD ] || git cherry-pick \$AT..\$OLD >/dev/null || exit 1
git update-ref -m "commit: peer" refs/heads/main HEAD \$OLD
RACE
	chmod +x "$TMP/rt-race.sh"
}
# Prints the subjects from the tip down, comma-ended
_RT_LOG () {
	git log --format=%s | tr '\n' ,
}
export GIT_EDIT_NO_RERUN=

_RT_NEW rt1 A
_ST_RUN --verify="$TMP/rt-race.sh" -d HEAD~3..HEAD~2
_ST_EQ "a drop of A..B losing to N landed after A drops A and B on its re-run, N kept" "$RC:$(_RT_LOG)" "0:D,C,N,base,"
_ST_OUT_HAS "losing the race once" '^Lost the race – .* re-run 1 of 2'

_RT_NEW rt2 C
_ST_RUN --verify="$TMP/rt-race.sh" --text AD -s=HEAD~3 HEAD~1..HEAD
_ST_EQ "a squash of C..D into A losing to N landed after C leaves N out of A" \
	"$RC:$(_RT_LOG):$(git diff-tree --no-commit-id --name-only -r HEAD~2 | tr '\n' ,)" "0:N,B,AD,base,:a.txt,c.txt,d.txt,"

_RT_NEW rt3 A
_ST_RUN --verify="$TMP/rt-race.sh" --move=HEAD~3..HEAD~2 --after=HEAD
_ST_EQ "a move of A..B to the top losing to N landed after A leaves N in place" "$RC:$(_RT_LOG)" "0:B,A,D,C,N,base,"

_RT_NEW rt4
_ST_RUN --verify="$TMP/rt-race.sh" --move=HEAD~1 --after=HEAD
_ST_EQ "a move of C after HEAD losing to N on top lands C above N" "$RC:$(_RT_LOG)" "0:C,N,D,B,A,base,"

_RT_NEW rt5
print -r -- e > e.txt
_ST_RUN --verify="$TMP/rt-race.sh" --commit --text E --after=HEAD -- e.txt
_ST_EQ "a commit after HEAD losing to N on top lands above N" "$RC:$(_RT_LOG)" "0:E,N,D,C,B,A,base,"

# A search, a tag or a SHA naming the tip means the top too
local RT_A
for RT_A in ':/D' v1 SHA; do
	_RT_NEW rt6-${RT_A//[^a-zA-Z0-9]/}
	git tag v1
	[ "$RT_A" = SHA ] && RT_A=$(git rev-parse HEAD)
	print -r -- e > e.txt
	_ST_RUN --verify="$TMP/rt-race.sh" --commit --text E --after="$RT_A" -- e.txt
	_ST_EQ "a commit after ${RT_A:0:12} losing to N on top lands above N" "$RC:$(_RT_LOG)" "0:E,N,D,C,B,A,base,"
done
_RT_NEW rt7
_ST_RUN --verify="$TMP/rt-race.sh" --move=HEAD~1 --after="$(git rev-parse HEAD)"
_ST_EQ "as does a move of C after the tip's SHA" "$RC:$(_RT_LOG)" "0:C,N,D,B,A,base,"

export GIT_EDIT_NO_RERUN=1
unfunction _RT_NEW _RT_LOG
cd "$TMP/repo"
