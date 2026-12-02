# A run naming its commits relative to the tip and losing the race re-runs on the commits it named,
# by the SHAs they had as it began, never on what the name means on the winner's tip:
# • A drop, a fold into `HEAD~1` or `HEAD`, a move, a reorder, a range squash and a placement
# • Each re-run landing `ok`, naming the race it lost
_ST_SCENARIO "\e[1;96m[297] a re-run acts on the commits its lost run named\e[0m"

# Makes a repo of commits `A`, `B`, `C` and <more>, each adding its own file,
# and a gate moving `main` by an empty peer commit on its first run
_RN_NEW () {
	# Args: <repo name> [<more subject>...]
	local S
	_ST_PZ_NEW "$1"
	_ST_PZ_C base.txt base "base"
	for S in A B C "${@:2}"; do
		_ST_PZ_C "${S:l}.txt" "${S:l}" "$S"
	done
	cat > "$TMP/rn-race.sh" <<RACE
#!/bin/sh
[ -e "$TMP/rn-$1.fired" ] && exit 0
: > "$TMP/rn-$1.fired"
git update-ref -m "commit: peer" refs/heads/main "\$(git commit-tree -p refs/heads/main -m peer "refs/heads/main^{tree}")"
RACE
	chmod +x "$TMP/rn-race.sh"
}
# Prints the subjects from the tip down, comma-ended
_RN_LOG () {
	git log --format=%s | tr '\n' ,
}
# Prints the commit whose subject is <subject>
_RN_SHA () {
	# Args: <subject>
	git log --format='%H %s' | awk -v s="$1" '$2 == s && NF == 2 { print $1; exit }'
}
# Prints the files <subject>'s commit changes, comma-ended
_RN_FILES () {
	# Args: <subject>
	git diff-tree --no-commit-id --name-only -r "$(_RN_SHA "$1")" | tr '\n' ,
}
export GIT_EDIT_NO_RERUN=

_RN_NEW rn1
_ST_RUN --verify="$TMP/rn-race.sh" -d HEAD~1
_ST_EQ "a drop of HEAD~1 losing the race drops B on its re-run, not C" "$RC:$(_RN_LOG)" "0:peer,C,A,base,"
_ST_OUT_HAS "losing the race once" '^Lost the race – .* re-run 1 of 2'
_ST_OUT_HAS "its trailer naming the race lost" "^git-edit: ok – refs/heads/main moved .* – after losing the race to a commit outside git-edit (commit 'peer')$"

_RN_NEW rn2
print -r -- b2 > b.txt && git add b.txt
_ST_RUN --verify="$TMP/rn-race.sh" --amend-into=HEAD~1 -- b.txt
_ST_EQ "a fold into HEAD~1 lands in B on its re-run, C left as it was" \
	"$RC:$(_RN_LOG):$(git show "$(_RN_SHA B):b.txt"):$(_RN_FILES C)" "0:peer,C,B,A,base,:b2:c.txt,"

_RN_NEW rn3
print -r -- c2 > c.txt && git add c.txt
_ST_RUN --verify="$TMP/rn-race.sh" --amend-into=HEAD -- c.txt
_ST_EQ "a fold into HEAD lands in C on its re-run, never in the peer's commit" \
	"$RC:$(_RN_LOG):$(_RN_FILES C):$(_RN_FILES peer)" "0:peer,C,B,A,base,:c.txt,:"

_RN_NEW rn4
_ST_RUN --verify="$TMP/rn-race.sh" --move=HEAD~1 --before=HEAD~2
_ST_EQ "a move of HEAD~1 before HEAD~2 puts B below A on its re-run" "$RC:$(_RN_LOG)" "0:peer,C,A,B,base,"

_RN_NEW rn5 D
_ST_RUN --verify="$TMP/rn-race.sh" --reorder HEAD~1 HEAD~2
_ST_EQ "a reorder of HEAD~1 and HEAD~2 swaps B and C on its re-run" "$RC:$(_RN_LOG)" "0:peer,D,B,C,A,base,"

_RN_NEW rn6
_ST_RUN --verify="$TMP/rn-race.sh" --text "AC" -s=HEAD~2 HEAD
_ST_EQ "a squash of HEAD into HEAD~2 merges C into A on its re-run" "$RC:$(_RN_LOG):$(_RN_FILES AC)" "0:peer,B,AC,base,:a.txt,c.txt,"

_RN_NEW rn7
print -r -- n > n.txt
_ST_RUN --verify="$TMP/rn-race.sh" --commit --text "N" --after=HEAD~1 -- n.txt
_ST_EQ "a commit placed after HEAD~1 lands above B on its re-run" "$RC:$(_RN_LOG)" "0:peer,C,N,B,A,base,"

export GIT_EDIT_NO_RERUN=1
unfunction _RN_NEW _RN_LOG _RN_SHA _RN_FILES
cd "$TMP/repo"
