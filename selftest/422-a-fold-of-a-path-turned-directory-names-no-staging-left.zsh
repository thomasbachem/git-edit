# A staged fold re-syncs each path it folded where the index still holds what it read, a directory
# no entry of its own – so a file turned directory, or back, leaves nothing named as staged, while
# a file under it staged anew meanwhile is still named, by its own path
_ST_SCENARIO "\e[1;96m[422] a fold of a path turned directory names no staging left\e[0m"
local DE_HOW

# Commits A and B, d a file in A or a directory holding d/x, turned into the other and staged
_DE_REPO () {
	# Args: <name> <file|dir> – what d is in A
	_ST_PZ_NEW "de-$1"
	if [ "$2" = file ]; then print -r -- d > d; else mkdir d && print -r -- x > d/x; fi
	print -r -- o > o.txt && git add -A && git commit -qm "DE A"
	print -r -- b > b.txt && git add b.txt && git commit -qm "DE B"
	if [ "$2" = file ]; then rm d && mkdir d && print -r -- x > d/x; else rm -r d && print -r -- d > d; fi
	git add -A
}

for DE_HOW in file dir; do
	_DE_REPO "$DE_HOW" "$DE_HOW"
	_ST_RUN --amend-into=HEAD~1
	_ST_EQ "lands, nothing staged ($DE_HOW turned)" "$RC:$(git diff --cached --name-only HEAD | tr '\n' ' ')" "0:"
	_ST_OUT_HAS "names the index empty ($DE_HOW turned)" '^Index now empty'
	_ST_OUT_LACKS "names nothing as left staged ($DE_HOW turned)" 'Left staged'
done

# Staged anew under the directory while paused, that file keeps its staging, named alone
_DE_REPO anew file
_ST_RUN --amend-into=HEAD~1 --verify='exit 1'
_ST_EQ "a fold paused at its gate" "$RC" "2"
print -r -- peer > d/x && git add d/x
_ST_RUN --no-verify --continue
_ST_EQ "lands, the file staged anew keeps its staging" "$RC:$(git show HEAD:d/x):$(git show :d/x)" "0:x:peer"
_ST_OUT_HAS "named by its own path" '^Left staged, changed since the fold read it: d/x$'
cd "$TMP/repo"
