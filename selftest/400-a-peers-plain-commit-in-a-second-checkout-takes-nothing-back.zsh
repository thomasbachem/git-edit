# A branch checked out twice (`git worktree add -f`) has the other checkout's index held across the
# move too, so a peer's plain commit there as the branch moves fails on its lock, never taking in a
# staged revert of what landed – a reference-transaction hook runs it right as the move commits:
# • A drop and a whole-file commit alike, the other checkout's entries re-synced and named as before
# • Once the run ends, a peer's plain commit there takes its own staging alone
# • A move leaving the tree as it was – a reword – holds neither lock
# • A move whose race is lost lets go of both locks, the indexes as they were
# • The other checkout's lock held past the wait lands the move all the same, naming its entries
_ST_SCENARIO "\e[1;96m[400] a peer's plain commit in a second checkout takes nothing back\e[0m"
local TW_X TW_O TW_PF TW_PEER

# Writes the hook that, once a move of `main` commits with `$TMP/tw-arm` set, runs a peer's plain
# commit in <checkout>, putting `refused` or the commit's changes into `$TMP/tw-out`
_P400_HOOK () {
	# Args: <checkout>
	local GD
	GD=$(git -C "$1" rev-parse --path-format=absolute --git-common-dir)
	mkdir -p "$GD/hooks"
	{
		print -r -- '#!/bin/sh'
		print -r -- '[ "$1" = committed ] || exit 0'
		print -r -- "grep -q ' refs/heads/main\$' || exit 0"
		print -r -- "[ -e ${(q)TMP}/tw-arm ] || exit 0"
		print -r -- "rm -f ${(q)TMP}/tw-arm"
		print -r -- "cd ${(q)1} || exit 0"
		print -r -- 'unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX'
		print -r -- "if git commit -qm 'TW peer' >/dev/null 2>&1; then"
		print -r -- "	git diff-tree --no-commit-id --name-status -r HEAD | tr '\\t\\n' ' ;' > ${(q)TMP}/tw-out"
		print -r -- "else echo refused > ${(q)TMP}/tw-out; fi"
	} > "$GD/hooks/reference-transaction"
	chmod +x "$GD/hooks/reference-transaction"
}
# Arms the hook and stages a peer's file, `p-<name>.txt`, in the other checkout
_P400_ARM () {
	# Args: <name>
	TW_PF=p-$1.txt
	print -r -- peer > "$TW_O/$TW_PF" && git -C "$TW_O" add "$TW_PF"
	rm -f "$TMP/tw-out"
	: > "$TMP/tw-arm"
}
# Checks the peer's commit in the other checkout at the move was refused,
# the run landed, and a plain commit there now takes the peer's staging alone
_P400_HELD () {
	# Args: <what landed> <path it re-synced there>
	_ST_EQ "a peer's plain commit in the other checkout as $1 moves the branch fails on its index lock" \
		"$RC:$(cat "$TMP/tw-out" 2>/dev/null):$([ -e "$(git -C "$TW_O" rev-parse --git-path index.lock)" ] && echo locked)" "0:refused:"
	_ST_OUT_HAS "its entry named re-synced" "Also checked out at .*tw-o – its files left as they were, index entries re-synced: $2\$"
	TW_PEER=$(git rev-parse HEAD)
	git -C "$TW_O" commit -qm "TW plain" >/dev/null 2>&1
	_ST_EQ "once $1 is through, a peer's plain commit there takes its own staging alone" \
		"$(git -C "$TW_O" diff-tree --no-commit-id --name-status -r HEAD | tr '\t\n' ' ;'):$(git diff --name-only "$TW_PEER" HEAD | tr '\n' ' ')" "A $TW_PF;:$TW_PF "
}

# A drop, then a whole-file commit, the branch checked out twice
_ST_PZ_NEW tw1
_ST_PZ_C base.txt base "TW base"
_ST_PZ_C x.txt x "TW x"
TW_X=$(git rev-parse HEAD)
_ST_PZ_C o.txt o "TW o"
TW_O=$TMP/tw-o
rm -rf "${TMP:?}/tw-o"
git worktree add -q -f "$TW_O" main
_P400_HOOK "$TW_O"
_P400_ARM drop
_ST_RUN -d "$TW_X"
_P400_HELD "a drop" "x\\.txt"
_ST_EQ "what it dropped stays dropped" "$(git cat-file -e HEAD:x.txt 2>/dev/null && echo back):$(git -C "$TW_O" ls-files x.txt)" ":"
git reset -q --hard HEAD
print -r -- o2 > o.txt
_P400_ARM commit
_ST_RUN --commit --text "TW o2" -- o.txt
_P400_HELD "a commit" "o\\.txt"
_ST_EQ "what it landed stays, the other checkout's entry re-synced to it" \
	"$(git show HEAD~1:o.txt):$(git -C "$TW_O" diff --cached --name-only HEAD -- o.txt)" "o2:"

# A reword holds neither lock, a peer's commit there going through, taking its own staging alone
git -C "$TW_O" reset -q --hard HEAD
git reset -q --hard HEAD
_P400_ARM reword
_ST_RUN -M --text "TW o reworded" HEAD~1
_ST_EQ "a reword's move holds no index lock in either checkout" "$RC:$(cat "$TMP/tw-out" 2>/dev/null)" "0:A $TW_PF;"

# A race lost lets go of both locks, refused, each index as it was
# – a stand-in git moving the branch by plumbing right before the move, once
_ST_PZ_NEW tw2
_ST_PZ_C base.txt base "TW base"
_ST_PZ_C x.txt x "TW x"
TW_X=$(git rev-parse HEAD)
_ST_PZ_C o.txt o "TW o"
rm -rf "${TMP:?}/tw-o"
git worktree add -q -f "$TW_O" main
mkdir -p "$TMP/tw2-bin"
{
	print -r -- '#!/bin/sh'
	print -r -- "if [ \"\$1\" = update-ref ] && [ -e ${(q)TMP}/tw2-arm ]; then"
	print -r -- "	case \" \$* \" in *' refs/heads/main '*)"
	print -r -- "		rm -f ${(q)TMP}/tw2-arm"
	print -r -- "		[ -e ${(q)PWD}/.git/index.lock ] && [ -e \"\$(${(q)commands[git]} -C ${(q)TW_O} rev-parse --path-format=absolute --git-path index.lock)\" ] && echo held > ${(q)TMP}/tw2-out"
	print -r -- "		c=\$(${(q)commands[git]} -C ${(q)PWD} commit-tree -p main -m 'TW raced' 'main^{tree}') && ${(q)commands[git]} -C ${(q)PWD} update-ref refs/heads/main \"\$c\" ;;"
	print -r -- '	esac'
	print -r -- 'fi'
	print -r -- "exec ${(q)commands[git]} \"\$@\""
} > "$TMP/tw2-bin/git"
chmod +x "$TMP/tw2-bin/git"
: > "$TMP/tw2-arm"
rm -f "$TMP/tw2-out"
OUT=$(PATH="$TMP/tw2-bin:$PATH" GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" -d "$TW_X" </dev/null 2>&1)
RC=$?
_ST_EQ "a drop whose branch moves right before its move refuses, having held both index locks" \
	"$RC:$(cat "$TMP/tw2-out" 2>/dev/null):$(git log -1 --format=%s)" "1:held:TW raced"
_ST_EQ "both locks let go of, each index as it was" \
	"$([ -e .git/index.lock ] && echo locked):$([ -e "$(git -C "$TW_O" rev-parse --git-path index.lock)" ] && echo locked):$(git -C "$TW_O" ls-files x.txt):$(git -C "$TW_O" diff --cached --name-only main)" "::x.txt:"

# The other checkout's lock held past the wait lands the move all the same, naming its entry
_ST_PZ_NEW tw3
_ST_PZ_C base.txt base "TW base"
_ST_PZ_C x.txt x "TW x"
TW_X=$(git rev-parse HEAD)
_ST_PZ_C o.txt o "TW o"
rm -rf "${TMP:?}/tw-o"
git worktree add -q -f "$TW_O" main
: > "$(git -C "$TW_O" rev-parse --path-format=absolute --git-path index.lock)"
_ST_RUN -d "$TW_X"
rm -f "$(git -C "$TW_O" rev-parse --path-format=absolute --git-path index.lock)"
_ST_EQ "a drop under a peer's lock in the other checkout lands, its own index re-synced" \
	"$RC:$(git cat-file -e HEAD:x.txt 2>/dev/null && echo kept):$(git diff --cached --name-only)" "0::"
_ST_OUT_HAS "naming the other checkout's entry not re-synced" 'Its index entries not re-synced, the index was locked: x\.txt'
_ST_EQ "left so for the step it names" "$(git -C "$TW_O" diff --cached --name-only HEAD)" "x.txt"
cd "$TMP/repo"
