# A fold leaving its target empty that also reverts a later commit's line is judged on its whole
# replay, not its fixup step alone – it refuses as dissolving, naming that later commit's drop and,
# where the target had a change, its own – which, followed, land what the fold meant
_ST_SCENARIO "\e[1;96m[318] a fold emptying its target and dissolving names both drops\e[0m"
local ED_HOW ED_T ED_L ED_S

for ED_HOW in marker adds; do
	_ST_PZ_NEW ed-$ED_HOW
	print -l a b c d > f && git add f && git commit -qm "ED root"
	if [ $ED_HOW = marker ]; then
		git commit -q --allow-empty -m "ED marker"
	else
		print -l a b c d X > f && git commit -qam "ED target adds X"
	fi
	ED_T=$(git rev-parse HEAD)
	sed 's/^b$/bL/' f > f.new && mv f.new f && git commit -qam "ED later rewrites b"
	ED_L=$(git rev-parse HEAD)
	print g > g && git add g && git commit -qm "ED other"
	print -l a b c d > f
	_ST_RUN --amend-into="$ED_T" --whole -- f
	_ST_EQ "a fold emptying its target ($ED_HOW) and reverting a later line refuses" "$RC:$(git log -1 --format=%s)" "1:ED other"
	_ST_OUT_HAS "naming the later commit's drop" \
		"^  That part takes back the whole of ${ED_L:0:7} (ED later rewrites b), so a fold into it would leave it empty – drop it instead, 'git edit -d ${ED_L:0:7}'"
	_ST_OUT_LACKS "never the target's drop alone up front" "^The fold would leave"
	if [ $ED_HOW = marker ]; then
		_ST_OUT_LACKS "nor the drop of a target that was empty already" "git edit -d ${ED_T:0:7}"
	else
		_ST_OUT_HAS "and the target's own" "^  The rest takes back the whole of ${ED_T:0:7} (ED target adds X), so a fold into it would leave it empty – drop it instead, 'git edit -d ${ED_T:0:7}'.$"
	fi
	# The drops as printed, one after the other
	for ED_S in ${(f)"$(print -r -- "$OUT" | grep -o "git edit -d [0-9a-f]*" | cut -d' ' -f4)"}; do
		_ST_RUN -d "$(git log --format=%H -1 --grep="^$(git log -1 --format=%s "$ED_S")\$")"
	done
	_ST_EQ "which, followed, land the fold ($ED_HOW)" "$RC:$(git show HEAD:f | tr '\n' ' ')" "0:a b c d "
done
cd "$TMP/repo"
