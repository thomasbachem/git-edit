# A stash made while a staged fold runs holds its files as folded in its index commit whatever
# paths it reset, so it neither writes a file nor keeps one from the replay's sync:
# • Left as folded – by `--keep-index`, a stash of another path, or one applied back – a file
#   takes the replay's change as without a stash, nothing named nor offered
# • Put back by hand past a stash of another path, it stays so, named with the carry, never written
_ST_SCENARIO "\e[1;96m[421] a stash holding a fold never writes or skips its files\e[0m"
local SK_HOW SK_T SK_ORIG

# A fold conflicting with the commit above it, resolved apart from what it read
# at both stops, so the replay changes the folded file – stashed at the second stop
for SK_HOW in none keep other applied; do
	_ST_PZ_NEW "sk-$SK_HOW"
	git config rerere.enabled false
	print -l 1 2 3 > f.txt && print -r -- o > o.txt && git add f.txt o.txt && git commit -qm "SK A"
	SK_T=$(git rev-parse HEAD)
	print -l 1 2 x > f.txt && git commit -qam "SK B"
	print -r -- c > c.txt && git add c.txt && git commit -qm "SK C"
	print -l 1 2 x y > f.txt && git add f.txt && print -r -- O > o.txt
	_ST_RUN --amend-into="$SK_T"
	_ST_EQ "a fold conflicting with the commit above it pauses ($SK_HOW)" "$RC" "2"
	_ST_RESOLVE "$(_ST_PZ_WT)" f.txt $'1\n2\n3\nY'
	_ST_RUN --continue
	_ST_EQ "the commit above conflicts in turn ($SK_HOW)" "$RC" "2"
	_ST_RESOLVE "$(_ST_PZ_WT)" f.txt $'1\n2\nx\nY'
	case $SK_HOW in
		keep) git stash -q --keep-index ;;
		other) git stash push -q -- o.txt ;;
		applied) git stash -q && git stash apply -q --index ;;
	esac
	_ST_RUN --continue
	_ST_EQ "lands, the replay's change merged into the file as folded ($SK_HOW)" "$RC:$(tr '\n' ' ' < f.txt):$(git diff --name-only -- f.txt)" "0:1 2 x Y :"
	_ST_OUT_HAS "the file named as come along ($SK_HOW)" '^Your checkout came along.*f\.txt'
	_ST_OUT_LACKS "nothing named as stashed ($SK_HOW)" 'Stashed meanwhile'
	_ST_OUT_LACKS "nor as put back ($SK_HOW)" 'Put back to the pre-fold content'
	_ST_OUT_LACKS "no merge offered ($SK_HOW)" 'git merge-file'
done

# A stash of another path at a gate's pause, the folded file then put back by hand, file and entry
_ST_PZ_NEW sk-putback
print -l 1 2 3 > f.txt && print -r -- o > o.txt && git add f.txt o.txt && git commit -qm "SK A"
print -r -- b > b.txt && git add b.txt && git commit -qm "SK B"
SK_ORIG=$(git rev-parse HEAD)
print -l 1 2 THREE > f.txt && git add f.txt && print -r -- O > o.txt
_ST_RUN --amend-into=HEAD~1 --verify='exit 1'
_ST_EQ "a fold paused at its gate" "$RC" "2"
git stash push -q -- o.txt && git checkout -q HEAD -- f.txt
_ST_RUN --no-verify --continue
_ST_EQ "lands, the file put back kept so, its entry what landed" "$RC:$(sed -n 3p f.txt):$(git show :f.txt | sed -n 3p)" "0:3:THREE"
_ST_OUT_HAS "named with the carry" "^Put back to the pre-fold content meanwhile.*: f\.txt – .*git edit --carry=${SK_ORIG:0:12}$"
_ST_OUT_LACKS "never as stashed" 'Stashed meanwhile'
_ST_OUT_LACKS "nor as come along" '^Your checkout came along'
_ST_RUN --carry="$SK_ORIG"
_ST_EQ "the carry named brings it along" "$RC:$(sed -n 3p f.txt):$(git status --porcelain | tr '\n' '|')" "0:THREE:"
cd "$TMP/repo"
