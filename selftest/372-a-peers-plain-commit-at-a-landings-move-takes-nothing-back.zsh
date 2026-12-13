# A landing holds its checkout's index lock across its move, the entries it strands re-synced in
# that hold, so a peer's plain commit as the branch moves fails on the lock, never taking in a
# staged revert of what landed – a reference-transaction hook runs it right as the move commits:
# • A commit, a drop, an undo, a fold's resume, a land, an `--onto` and an `--exec` alike
# • Once the run ends, a peer's plain commit takes its own staging alone
# • A move leaving the tree as it was – a reword – holds no lock, a peer's commit going through
# • A move whose race is lost lets go of the lock, refused, the index as it was
# • A peer's lock held past the wait lands the move all the same, naming each entry it leaves
_ST_SCENARIO "\e[1;96m[372] a peer's plain commit at a landing's move takes nothing back\e[0m"
local RP_X RP_PF RP_PEER

# Writes the hook that, once a move of <ref> commits with `$TMP/rp-arm` set, runs a peer's plain
# commit in <checkout>, putting `refused` or the commit's changes into `$TMP/rp-out`
_P372_HOOK () {
	# Args: <checkout> <ref>
	local GD
	GD=$(git -C "$1" rev-parse --path-format=absolute --git-common-dir)
	mkdir -p "$GD/hooks"
	{
		print -r -- '#!/bin/sh'
		print -r -- '[ "$1" = committed ] || exit 0'
		print -r -- "grep -q ' $2\$' || exit 0"
		print -r -- "[ -e ${(q)TMP}/rp-arm ] || exit 0"
		print -r -- "rm -f ${(q)TMP}/rp-arm"
		print -r -- "cd ${(q)1} || exit 0"
		print -r -- 'unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX'
		print -r -- "if git commit -qm 'RP peer' >/dev/null 2>&1; then"
		print -r -- "	git diff-tree --no-commit-id --name-status -r HEAD | tr '\\t\\n' ' ;' > ${(q)TMP}/rp-out"
		print -r -- "else echo refused > ${(q)TMP}/rp-out; fi"
	} > "$GD/hooks/reference-transaction"
	chmod +x "$GD/hooks/reference-transaction"
}
# Arms the hook and stages a peer's file, `p-<name>.txt`, in the current checkout
_P372_ARM () {
	# Args: <name>
	RP_PF=p-$1.txt
	print -r -- peer > "$RP_PF" && git add "$RP_PF"
	rm -f "$TMP/rp-out"
	: > "$TMP/rp-arm"
}
# Checks the peer's commit at the move was refused, the run landed,
# and a plain commit now takes the peer's staging alone
_P372_HELD () {
	# Args: <what landed>
	_ST_EQ "a peer's plain commit as $1 moves the branch fails on the index lock" \
		"$RC:$(cat "$TMP/rp-out" 2>/dev/null):$([ -e "$(git rev-parse --git-path index.lock)" ] && echo locked)" "0:refused:"
	RP_PEER=$(git rev-parse HEAD)
	git commit -qm "RP plain"
	_ST_EQ "once $1 is through, a peer's plain commit takes its own staging alone" \
		"$(git diff-tree --no-commit-id --name-status -r HEAD | tr '\t\n' ' ;'):$(git diff --name-only "$RP_PEER" HEAD | tr '\n' ' ')" "A $RP_PF;:$RP_PF "
}

# A whole-file commit adding a file
_ST_PZ_NEW rp1
_ST_PZ_C base.txt base "RP base"
_P372_HOOK "$PWD" refs/heads/main
print -r -- a > a.txt
_P372_ARM commit
_ST_RUN --commit --text "RP add a" -- a.txt
_P372_HELD "a commit"
_ST_EQ "what it landed stays" "$(git show HEAD~1:a.txt)" "a"

# A drop, then its undo
_ST_PZ_NEW rp2
_ST_PZ_C base.txt base "RP base"
_ST_PZ_C x.txt x "RP x"
RP_X=$(git rev-parse HEAD)
_ST_PZ_C o.txt o "RP o"
_P372_HOOK "$PWD" refs/heads/main
_P372_ARM drop
_ST_RUN -d "$RP_X"
_P372_HELD "a drop"
_ST_EQ "what it dropped stays dropped" "$(git cat-file -e HEAD:x.txt 2>/dev/null && echo back):$([ -e x.txt ] && echo file)" ":"
git reset -q --soft HEAD~1 && git restore --staged "$RP_PF" && rm -f "$RP_PF"
_P372_ARM undo
_ST_RUN --undo
_P372_HELD "an undo"
_ST_EQ "what it put back stays" "$(git show HEAD~1:x.txt)" "x"

# A fold's resume, paused at its gate
_ST_PZ_NEW rp3
_ST_PZ_C f.txt 1 "RP f"
_ST_PZ_C o.txt o "RP o"
print -r -- 2 > f.txt && git add f.txt
_ST_RUN --amend-into=HEAD~1 --verify='exit 1'
_ST_EQ "a fold paused at its gate" "$RC" "2"
_P372_HOOK "$PWD" refs/heads/main
git restore --staged f.txt
_P372_ARM resume
_ST_RUN --no-verify --continue
_P372_HELD "a fold's resume"
_ST_EQ "what it folded stays" "$(git show HEAD~1:f.txt)" "2"

# A land, an `--onto` and an `--exec`
_ST_PZ_NEW rp4
_ST_PZ_C base.txt base "RP base"
git branch side
git worktree add -q "$TMP/rp4-side" side 2>/dev/null
( cd "$TMP/rp4-side" && _ST_PZ_C s.txt s "RP side" )
_P372_HOOK "$PWD" refs/heads/main
_P372_ARM land
_ST_RUN --land=side
_P372_HELD "a land"
_ST_EQ "what it landed stays" "$(git show HEAD~1:s.txt)" "s"
_P372_ARM exec
_ST_RUN --exec -- sh -c 'echo e > e.txt && git add e.txt && git commit -qm "RP exec"'
_P372_HELD "an --exec"
_ST_EQ "what it landed stays" "$(git show HEAD~1:e.txt)" "e"
git -C "$TMP/rp4-side" checkout -q -b feat side~1 2>/dev/null
cd "$TMP/rp4-side"
_ST_PZ_C g.txt g "RP feat"
_P372_HOOK "$PWD" refs/heads/feat
_P372_ARM onto
_ST_RUN --onto=main
_P372_HELD "an --onto"
_ST_EQ "what it replanted stays" "$(git show HEAD~1:g.txt):$(git show HEAD~2:e.txt)" "g:e"
cd "$TMP/pz-rp4"

# A reword holds no lock, a peer's commit at its move going through, taking its own staging alone
_ST_PZ_NEW rp5
_ST_PZ_C base.txt base "RP base"
_ST_PZ_C o.txt o "RP o"
_P372_HOOK "$PWD" refs/heads/main
_P372_ARM reword
_ST_RUN -M --text "RP base reworded" HEAD~1
_ST_EQ "a reword's move holds no index lock" "$RC:$(cat "$TMP/rp-out" 2>/dev/null)" "0:A $RP_PF;"

# A race lost lets go of the lock, refused, the index as it was
# – a stand-in git moving the branch by plumbing right before the move, once
_ST_PZ_NEW rp6
_ST_PZ_C base.txt base "RP base"
_ST_PZ_C x.txt x "RP x"
RP_X=$(git rev-parse HEAD)
_ST_PZ_C o.txt o "RP o"
mkdir -p "$TMP/rp6-bin"
{
	print -r -- '#!/bin/sh'
	print -r -- "if [ \"\$1\" = update-ref ] && [ -e ${(q)TMP}/rp6-arm ]; then"
	print -r -- "	case \" \$* \" in *' refs/heads/main '*)"
	print -r -- "		rm -f ${(q)TMP}/rp6-arm"
	print -r -- "		[ -e ${(q)PWD}/.git/index.lock ] && echo held > ${(q)TMP}/rp6-out"
	print -r -- "		c=\$(${(q)commands[git]} -C ${(q)PWD} commit-tree -p main -m 'RP raced' 'main^{tree}') && ${(q)commands[git]} -C ${(q)PWD} update-ref refs/heads/main \"\$c\" ;;"
	print -r -- '	esac'
	print -r -- 'fi'
	print -r -- "exec ${(q)commands[git]} \"\$@\""
} > "$TMP/rp6-bin/git"
chmod +x "$TMP/rp6-bin/git"
: > "$TMP/rp6-arm"
rm -f "$TMP/rp6-out"
OUT=$(PATH="$TMP/rp6-bin:$PATH" GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" -d "$RP_X" </dev/null 2>&1)
RC=$?
_ST_EQ "a drop whose branch moves right before its move refuses, having held the index lock" \
	"$RC:$(cat "$TMP/rp6-out" 2>/dev/null):$(git log -1 --format=%s)" "1:held:RP raced"
_ST_OUT_HAS "as a race lost" "moved during the drop"
_ST_EQ "the lock let go of, the index as it was" \
	"$([ -e .git/index.lock ] && echo locked):$(git ls-files x.txt):$(git diff --cached --name-only)" ":x.txt:"

# A peer's lock held past the wait lands the move all the same, naming the entry left on the old tip
_ST_PZ_NEW rp7
_ST_PZ_C base.txt base "RP base"
_ST_PZ_C x.txt x "RP x"
RP_X=$(git rev-parse HEAD)
_ST_PZ_C o.txt o "RP o"
: > .git/index.lock
_ST_RUN -d "$RP_X"
rm -f .git/index.lock
_ST_EQ "a drop under a peer's index lock lands" "$(git cat-file -e HEAD:x.txt 2>/dev/null && echo kept)" ""
_ST_OUT_HAS "naming the entry still on the old tip" 'Index locked – entries still on the pre-rewrite tip: x\.txt'
_ST_EQ "left so for the step it names" "$(git diff --cached --name-only)" "x.txt"
cd "$TMP/repo"
