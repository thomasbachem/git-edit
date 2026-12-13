# A --snapshot resume guards the resolution it takes, the index, however the caller recorded it:
# • Committed at the stop, or amended into the commit the stop laid out, markers still refuse
# • A clean resolution committed there lands as one staged would, a marker-like line its sides
#   bring passing – read against the stop's own commit, not the one made at it
_ST_SCENARIO "\e[1;96m[381] a snapshot resume guards a resolution committed at its stop\e[0m"
if _ST_MERGE_BASE_OK; then
	local SC_WT SC_T SC_OLD
	_ST_PZ_NEW sc-hand
	git config rerere.enabled false
	_ST_PZ_C f.txt $'Title\n=======\nl2\nl3' "SC base"
	_ST_PZ_C f.txt $'Title\n=======\nT2\nl3' "SC T"
	SC_T=$(git rev-parse HEAD)
	_ST_PZ_C f.txt $'Title\n=======\nL2\nl3' "SC L"
	SC_OLD=$(git rev-parse HEAD)
	print -r -- $'Title\n=======\nFIX\nl3' > f.txt && git add f.txt
	_ST_RUN --amend-into="$SC_T" --snapshot -- f.txt
	SC_WT=$(_ST_PZ_WT)
	_ST_EQ "the fold stops at its target" "$RC" "2"
	git -C "${SC_WT:-$ST_NO_WT}" add -A && git -C "${SC_WT:-$ST_NO_WT}" commit -qm resolved
	_ST_RUN --continue
	_ST_EQ "markers committed at the stop refuse, the branch unmoved" "$RC:$(git rev-parse HEAD)" "2:$SC_OLD"
	_ST_OUT_HAS "naming them" 'still contains conflict markers'
	git -C "${SC_WT:-$ST_NO_WT}" reset -q --soft HEAD~1 && git -C "${SC_WT:-$ST_NO_WT}" commit -q --amend --no-edit
	_ST_RUN --continue
	_ST_EQ "as do markers amended into the stop's own commit" "$RC:$(git rev-parse HEAD)" "2:$SC_OLD"
	_ST_OUT_HAS "named alike" 'still contains conflict markers'
	print -r -- $'Title\n=======\nFIX\nl3' > "${SC_WT:-$ST_NO_WT}/f.txt"
	git -C "${SC_WT:-$ST_NO_WT}" add f.txt && git -C "${SC_WT:-$ST_NO_WT}" commit -qm resolved
	_ST_RUN --continue
	_ST_EQ "a clean resolution committed there lands, the underline its sides bring kept" \
		"$RC:$(git show HEAD~1:f.txt | tr '\n' '|')" "0:Title|=======|FIX|l3|"
	_ST_EQ "each commit as it was, none made at the stop among them" "$(git log --format=%s | tr '\n' '|')" "SC L|SC T|SC base|"
fi
cd "$TMP/repo"
