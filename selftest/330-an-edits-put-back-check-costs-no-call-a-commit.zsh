# An in-place edit's check for lines a later commit's replay put back reads every rebuilt commit
# in one pass – a process per commit took an edit's continue from 2 s to 8 s 300 commits up – so
# twelve commits more above the target take at most 6 git calls more
_ST_SCENARIO "\e[1;96m[330] an edit's put-back check costs no call a commit\e[0m"
local CB_I CB_N CB_T CB_WT CB_TR="$TMP/cb-trace"
local -a CB_C
for CB_N in 2 14; do
	_ST_PZ_NEW cb-$CB_N
	print -l keep "drop me" keep2 > t.txt && git add t.txt && git commit -qm "CB base"
	CB_T=$(git rev-parse HEAD)
	for CB_I in {1..$CB_N}; do _ST_PZ_C "f$CB_I.txt" "$CB_I" "CB $CB_I"; done
	_ST_RUN "$CB_T"
	CB_WT=$(_ST_PZ_WT)
	print -l keep keep2 > "${CB_WT:-$ST_NO_WT}/t.txt"
	git -C "${CB_WT:-$ST_NO_WT}" add t.txt
	rm -f "$CB_TR"
	GIT_TRACE=$CB_TR _ST_RUN --continue
	_ST_EQ "the edit $CB_N commits down lands" "$RC:$(git show "HEAD~${CB_N}:t.txt" | tr '\n' ' ')" "0:keep keep2 "
	CB_C+=("$(grep -c 'trace: .*: git' "$CB_TR")")
done
_ST_EQ "twelve commits more take at most 6 git calls more – any past that shown" \
	"$(( CB_C[2] - CB_C[1] > 6 ? CB_C[2] - CB_C[1] : 0 ))" "0"
cd "$TMP/repo"
