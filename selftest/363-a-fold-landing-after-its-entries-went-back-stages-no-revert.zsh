# A staged fold that lands after its paths' index entries went back to the pre-fold tip – a peer's
# `git reset` or `git restore --staged` while it paused – re-syncs them as stranded:
# • A changed file's entry and an added file's missing one take what landed, nothing left staged
# • Through a verify gate's resume and a conflict's, plain and `--snapshot`
# • One staged anew meanwhile, as neither the fold nor the pre-fold tip has it, keeps its staging
_ST_SCENARIO "\e[1;96m[363] a fold landing after its entries went back stages no revert of it\e[0m"
local FB_HOW FB_T

# Paused at the gate, its changed and added paths unstaged meanwhile
for FB_HOW in plain snapshot; do
	# A git before 2.40 refuses `--snapshot` outright, as scenario 111 pins
	[ $FB_HOW = snapshot ] && ! _ST_MERGE_BASE_OK && continue
	_ST_PZ_NEW fb-$FB_HOW
	print -l 1 2 3 > f.txt && git add f.txt && git commit -qm "FB A"
	print -r -- b > b.txt && git add b.txt && git commit -qm "FB B"
	print -l 1 2 THREE > f.txt && print -r -- n > n.txt && git add f.txt n.txt
	if [ $FB_HOW = plain ]; then _ST_RUN --amend-into=HEAD~1 --verify='exit 1'
	else _ST_RUN --amend-into=HEAD~1 --snapshot --verify='exit 1'; fi
	_ST_EQ "a fold paused at its gate ($FB_HOW)" "$RC" "2"
	git reset -q
	_ST_RUN --no-verify --continue
	_ST_EQ "lands with its entries re-synced, nothing staged ($FB_HOW)" \
		"$RC:$(git show HEAD:f.txt | sed -n 3p):$(git show :f.txt | sed -n 3p):$(git show :n.txt):$(git diff --cached --name-only HEAD)" "0:THREE:THREE:n:"
	_ST_OUT_LACKS "naming none left staged ($FB_HOW)" 'Left staged'
done

# Paused at a conflict with a commit above it, the entry put back by `git restore --staged`
_ST_PZ_NEW fb-conflict
git config rerere.enabled false
print -l 1 2 3 > f.txt && git add f.txt && git commit -qm "FB A"
FB_T=$(git rev-parse HEAD)
print -l 1 2 x > f.txt && git commit -qam "FB B"
print -l 1 2 x y > f.txt && git add f.txt
_ST_RUN --amend-into="$FB_T"
_ST_EQ "a fold conflicting with the commit above it pauses" "$RC" "2"
_ST_RESOLVE "$(_ST_PZ_WT)" f.txt $'1\n2\n3\ny'
git restore --staged -- f.txt
_ST_RUN --continue
_ST_EQ "its resume re-syncs the entry put back, nothing staged" \
	"$RC:$(git show HEAD:f.txt | tr '\n' ' '):$(git diff --cached --name-only HEAD)" "0:1 2 x y :"

# An entry staged anew meanwhile stays staged and named
_ST_PZ_NEW fb-anew
print -l 1 2 3 > f.txt && git add f.txt && git commit -qm "FB A"
print -r -- b > b.txt && git add b.txt && git commit -qm "FB B"
print -l 1 2 THREE > f.txt && git add f.txt
_ST_RUN --amend-into=HEAD~1 --verify='exit 1'
print -l 1 2 peer > f.txt && git add f.txt
_ST_RUN --no-verify --continue
_ST_EQ "an entry staged anew keeps its staging" "$RC:$(git show HEAD:f.txt | sed -n 3p):$(git show :f.txt | sed -n 3p)" "0:THREE:peer"
_ST_OUT_HAS "named as changed since the fold read it" 'Left staged, changed since the fold read it: f\.txt'
cd "$TMP/repo"
