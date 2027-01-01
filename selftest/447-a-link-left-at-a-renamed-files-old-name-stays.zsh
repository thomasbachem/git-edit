# A link left at a renamed file's old name, pointing to the new one, is an entry of its own, though
# `-ef` reads it as the file – it stays where it is, the file holding what it held:
# • A fold, a landing and a carry write nothing over the file, its uncommitted edits kept
# • Staged and edited past that, then committed whole without what landed, the file is refused
#   with the merge to run – never a carry, which has no old name to take it from
_ST_SCENARIO "\e[1;96m[447] a link left at a renamed file's old name stays, the file it points to kept\e[0m"
local LK_OLD LK_HELD
# Makes a repo whose `topic` renames `old` to `new`, `main`'s checkout too by hand, leaving a link
_S447_NEW () {
	# Args: <name> [<line `topic` changes>]
	_ST_PZ_NEW "$1"
	print -l {1..40} > old && chmod +x old && git add old && git commit -qm "LK base" && LK_OLD=$(git rev-parse HEAD)
	git checkout -q -b topic && git mv old new
	[ -z "$2" ] || { print -l {1..$(( $2 - 1 ))} landed {$(( $2 + 1 ))..40} > new; }
	git commit -qam "LK rename" && git checkout -q main
	mv old new && ln -s new old
}

_S447_NEW lk1
LK_HELD=$(<new)
_ST_RUN --amend-into="$LK_OLD" --whole --rm=old -- new
_ST_EQ "a fold of the rename keeps the file, its mode with it" "$RC:$([ -L new ] && print link):$(<new)" "0::$LK_HELD"
_ST_CHECK "still executable" test -x new
_ST_OUT_HAS "the link named, no edits said to be there" 'reconcile: old → new – a symlink or submodule, the link left at old$'
_ST_EQ "and the link, untracked" "$(readlink old):$(git status --porcelain)" "new:?? old"

_S447_NEW lk2
print mine >> new && LK_HELD=$(<new)
_ST_RUN --land=topic
_ST_EQ "a landing of it keeps the file's uncommitted edits" "$RC:$([ -L new ] && print link):$(<new)" "0::$LK_HELD"
_ST_OUT_HAS "named as the file's own, not the link's" 'Files stood where the landing put its own .*: new$'
_ST_EQ "as changes to what landed, and the link" "$(readlink old):$(git status --porcelain | tr '\n' '|')" "new: M new|?? old|"

_S447_NEW lk3
print mine >> new && LK_HELD=$(<new)
git update-ref refs/heads/main topic "$LK_OLD"
_ST_RUN --carry="$LK_OLD"
_ST_EQ "as does a carry" "$([ -L new ] && print link):$(<new):$(readlink old)" ":$LK_HELD:new"

_S447_NEW lk4 30
print -l {1..4} mine {6..40} > new && git add new && print more >> new
GIT_EDIT_ACTOR=lk-peer _ST_RUN --land=topic
GIT_EDIT_ACTOR=lk-self _ST_RUN --commit --text "LK mine" -- new
_ST_EQ "the file committed whole without a peer's landed line is refused" "$RC:$(git show HEAD:new | grep -c landed)" "1:1"
_ST_OUT_HAS "naming the merge into it" 'Merge what landed into the new name with: .*git merge-file -- new '
_ST_OUT_LACKS "never a carry, which would leave it as it is" 'git edit --carry'
