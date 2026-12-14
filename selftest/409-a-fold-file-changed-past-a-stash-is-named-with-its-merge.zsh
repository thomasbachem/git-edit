# A staged fold landing after a stash made meanwhile put its file back to the pre-fold content,
# the file changed since, names it where it lacks what it folded and what landed, never guessing
# whose it is:
# • Edited on the pre-fold content, it stays so, named with the merge that brings what landed in
#   and kept on record till then
# • The stash applied back, edits and all, holds what landed – nothing named
_ST_SCENARIO "\e[1;96m[409] a fold's file changed past a stash is named with its merge\e[0m"
local SE_HOW SE_ORIG

for SE_HOW in edited applied; do
	_ST_PZ_NEW "se-$SE_HOW"
	print -l 1 2 3 > f.txt && git add f.txt && git commit -qm "SE A"
	print -r -- b > b.txt && git add b.txt && git commit -qm "SE B"
	SE_ORIG=$(git rev-parse HEAD)
	print -l 1 2 THREE > f.txt && git add f.txt
	_ST_RUN --amend-into=HEAD~1 --verify='exit 1'
	_ST_EQ "a fold paused at its gate ($SE_HOW)" "$RC" "2"
	git stash -q
	[ $SE_HOW = applied ] && git stash apply -q
	print -r -- mine >> f.txt
	_ST_RUN --no-verify --continue
	if [ $SE_HOW = edited ]; then
		_ST_EQ "lands, the file left as edited" "$RC:$(tr '\n' ' ' < f.txt)" "0:1 2 3 mine "
		_ST_OUT_HAS "named as lacking what landed" 'Stashed meanwhile, then changed – they lack what landed and what you folded'
		_ST_OUT_HAS "with the merge from the pre-fold content" "git cat-file --filters ${SE_ORIG:0:12}:f\.txt"
		_ST_EQ "kept on record" "$(cut -f2 "$(git rev-parse --git-path git-edit-unbrought)" 2>/dev/null)" "f.txt"
	else
		_ST_EQ "lands, the file left as edited (applied)" "$RC:$(tr '\n' ' ' < f.txt)" "0:1 2 THREE mine "
		_ST_OUT_LACKS "naming nothing (applied)" 'Stashed meanwhile'
	fi
	_ST_OUT_LACKS "never as put back ($SE_HOW)" 'Put back to the pre-fold content'
done
cd "$TMP/repo"
