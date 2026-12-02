# Naming many commits costs no git call more per name than its own resolution – the ambiguity
# check and the re-run's pins read every name in one pass each, so a no-op reorder of twelve
# short SHAs takes at most 9 git calls a name more than one of two
_ST_SCENARIO "\e[1;96m[328] naming many commits costs no check a name\e[0m"
local MN_I MN_TR="$TMP/mn-trace"
local -a MN_S MN_N
_ST_PZ_NEW mn
for MN_I in {1..14}; do _ST_PZ_C "f$MN_I.txt" "$MN_I" "MN $MN_I"; done
MN_S=($(git rev-list --reverse --abbrev-commit HEAD~12..HEAD))
for MN_I in 2 12; do
	rm -f "$MN_TR"
	GIT_TRACE=$MN_TR GIT_EDIT_NO_RERUN= _ST_RUN --reorder "${MN_S[@]: -$MN_I}"
	MN_N+=("$(grep -c 'trace: .*: git' "$MN_TR")")
done
_ST_EQ "both reorders change nothing" "$RC:$(git log -1 --format=%s)" "0:MN 14"
_ST_EQ "ten names more take at most 90 git calls more – any past that shown" "$(( MN_N[2] - MN_N[1] > 90 ? MN_N[2] - MN_N[1] : 0 ))" "0"

cd "$TMP/repo"
