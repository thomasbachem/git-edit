# A land never counts a merge as on the target, which `git cherry` never lists – what it added
# may be on no parent:
# • One past a target fast-forwarded to its other side lands as a fast-forward
# • One beside the same change made on the target refuses as a merge, deleting nothing
_ST_SCENARIO "\e[1;96m[343] a merge past the target is never already landed\e[0m"
# Builds `feat`, a merge of `side` adding `glue.txt` of its own – main taking `side`
# as a fast-forward, or its change made anew beside a commit of its own
_ML_REPO () {
	# Args: <name> <ff|anew>
	_ST_PZ_NEW "$1"
	_ST_PZ_C a.txt a "ML base"
	git checkout -q -b side
	_ST_PZ_C s.txt s "ML side"
	git checkout -q -b feat main
	git merge -q --no-ff --no-commit side >/dev/null 2>&1
	print -r -- glue > glue.txt && git add glue.txt && git commit -qm "ML merge, with glue"
	git checkout -q main
	if [ "$2" = ff ]; then
		git merge -q --ff-only side
	else
		_ST_PZ_C m.txt m "ML main"
		_ST_PZ_C s.txt s "ML main takes s"
	fi
}
_ML_REPO ml-ff ff
_ST_RUN --land=feat
_ST_EQ "a merge past a target holding its other side fast-forwards it" \
	"$RC:$(git rev-parse main):$(git show main:glue.txt 2>/dev/null)" "0:$(git rev-parse feat):glue"
_ST_OUT_LACKS "never called already landed" 'already landed'
_ML_REPO ml-anew anew
_ST_RUN --land=feat
_ST_EQ "one beside its other side's change made anew lands nothing" "$RC:$(git show main:glue.txt 2>/dev/null)" "1:"
_ST_OUT_HAS "refusing it as a merge" 'holds a merge commit past its fork'
_ST_OUT_LACKS "offering no deletion" 'git branch -D'
# A merge holding nothing of its own – the branch catching up, its commit landed by copy since
_ST_PZ_NEW ml-pure
_ST_PZ_C a.txt a "ML base"
git checkout -q -b feat
_ST_PZ_C f.txt f "ML feat work"
git checkout -q main
_ST_PZ_C m.txt m "ML main"
git checkout -q feat
git merge -q --no-ff -m "ML catch up" main >/dev/null 2>&1
git checkout -q main
git cherry-pick ':/^ML feat work' >/dev/null 2>&1
_ST_RUN --land=feat
_ST_EQ "a pure merge past copies of its branch's commits is already landed" "$RC" "0"
_ST_OUT_HAS "said so" 'feat is already landed'
unfunction _ML_REPO
cd "$TMP/repo"
