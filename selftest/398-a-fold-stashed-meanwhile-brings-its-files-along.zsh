# A staged fold landing after its files went back to the pre-fold content, entries and all, tells a
# stash from the caller's own put-back:
# • A stash made since the fold read them holds what it folded – the files take what landed, the
#   checkout clean, the stash then popping cleanly – at a pause, plain and `--snapshot`, or as the
#   run goes on, an added file too
# • Put back otherwise, or by a stash made before the fold read them, they stay so, named with the
#   carry that brings them along
_ST_SCENARIO "\e[1;96m[398] a fold stashed meanwhile brings its files along\e[0m"
local FS_HOW FS_ORIG

# Commits A and B, the checkout's f.txt and n.txt staged to fold into A
_FS_REPO () {
	# Args: <name>
	_ST_PZ_NEW "fs-$1"
	print -l 1 2 3 > f.txt && git add f.txt && git commit -qm "FS A"
	print -r -- b > b.txt && git add b.txt && git commit -qm "FS B"
	FS_ORIG=$(git rev-parse HEAD)
}
_FS_STAGE () {
	print -l 1 2 THREE > f.txt && print -r -- n > n.txt && git add f.txt n.txt
}

# Stashed while paused at the gate, and by the gate's own command as the run goes on
for FS_HOW in plain snapshot inline; do
	# A git before 2.40 refuses `--snapshot` outright, as scenario 111 pins
	[ $FS_HOW = snapshot ] && ! _ST_MERGE_BASE_OK && continue
	_FS_REPO "$FS_HOW"
	_FS_STAGE
	if [ $FS_HOW = inline ]; then
		_ST_RUN --amend-into=HEAD~1 --verify="git -C '$PWD' stash -q"
	else
		if [ $FS_HOW = plain ]; then _ST_RUN --amend-into=HEAD~1 --verify='exit 1'
		else _ST_RUN --amend-into=HEAD~1 --snapshot --verify='exit 1'; fi
		_ST_EQ "a fold paused at its gate ($FS_HOW)" "$RC" "2"
		git stash -q
		_ST_RUN --no-verify --continue
	fi
	_ST_EQ "lands, its stashed files as they landed, the checkout clean ($FS_HOW)" \
		"$RC:$(sed -n 3p f.txt):$(cat n.txt 2>/dev/null):$(git status --porcelain | tr '\n' '|')" "0:THREE:n:"
	_ST_OUT_HAS "named as stashed ($FS_HOW)" '^Stashed meanwhile.*: f\.txt, n\.txt$'
	_ST_OUT_LACKS "never as put back by hand ($FS_HOW)" 'Put back to the pre-fold content'
	git stash pop -q >/dev/null 2>&1
	_ST_EQ "the stash then pops cleanly ($FS_HOW)" "$?:$(git status --porcelain | tr '\n' '|'):$(git stash list | wc -l | tr -d ' ')" "0::0"
done

# Put back by hand – file and index – they stay, named with the carry that brings them along
_FS_REPO hand
_FS_STAGE
_ST_RUN --amend-into=HEAD~1 --verify='exit 1'
git checkout -q HEAD -- f.txt && git rm -q --cached n.txt && rm n.txt
_ST_RUN --no-verify --continue
_ST_EQ "lands, the files put back kept so, their entries what landed" \
	"$RC:$(sed -n 3p f.txt):$([ -e n.txt ] && print there):$(git show :f.txt | sed -n 3p):$(git show :n.txt)" "0:3::THREE:n"
_ST_OUT_HAS "named with the carry" "^Put back to the pre-fold content meanwhile.*: f\.txt, n\.txt – .*git edit --carry=${FS_ORIG:0:12}$"
_ST_OUT_LACKS "never as stashed" '^Stashed meanwhile'
_ST_RUN --carry="$FS_ORIG"
_ST_EQ "the carry named brings them along" "$RC:$(sed -n 3p f.txt):$(cat n.txt 2>/dev/null):$(git status --porcelain | tr '\n' '|')" "0:THREE:n:"

# A stash from before the fold read them, holding them as it folds them, tells nothing
_FS_REPO early
_FS_STAGE
git stash -q && git stash apply -q --index
_ST_RUN --amend-into=HEAD~1 --verify='exit 1'
git checkout -q HEAD -- f.txt
_ST_RUN --no-verify --continue
_ST_EQ "lands, the file put back by hand kept so" "$RC:$(sed -n 3p f.txt)" "0:3"
_ST_OUT_HAS "named as put back" '^Put back to the pre-fold content meanwhile.*: f\.txt – '
cd "$TMP/repo"
