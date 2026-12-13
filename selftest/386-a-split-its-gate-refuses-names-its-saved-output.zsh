# A split its gate refuses names the check output it saved in its trailer, as every mode with no
# pause does – given its pathspec, and authored at its pause, resumed with `--continue`
_ST_SCENARIO "\e[1;96m[386] a split its gate refuses names its saved output\e[0m"
local SV_TIP SV_FILE SV_WT
# Prints the file a trailer's `output in <path>` names
_SV_FILE () {
	sed -n 's/^git-edit: error – Verification failed at [0-9a-f]* – the split was not applied – output in \(.*\)$/\1/p' <<<"$OUT"
}
_ST_PZ_NEW sv
_ST_PZ_C a.txt a "SV A"
print -r p > p.txt && print -r q > q.txt && git add p.txt q.txt && git commit -qm "SV B two files"
SV_TIP=$(git rev-parse HEAD)
_ST_RUN --split=HEAD --text "SV extract p" --verify='echo SPLIT-CHECK-OUTPUT; false' -- p.txt
SV_FILE=$(_SV_FILE)
_ST_EQ "a split its gate refuses lands nothing, its trailer naming the output" "$RC:$(git rev-parse HEAD):${SV_FILE:+named}" "1:$SV_TIP:named"
_ST_CHECK "which holds the check's output" grep -qx 'SPLIT-CHECK-OUTPUT' "$SV_FILE"

# Authored at its pause, the trailer of the resume its gate refuses names it the same
_ST_RUN --split=HEAD
SV_WT=$(_ST_PZ_WT)
_ST_EQ "a split without a pathspec pauses to author its first half" "$RC:${SV_WT:+wt}" "2:wt"
rm -f "${SV_WT:-$ST_NO_WT}/p.txt"
_ST_RUN --continue --text "SV without p" --verify='echo RESUMED-CHECK-OUTPUT; false'
SV_FILE=$(_SV_FILE)
_ST_EQ "a resume its gate refuses lands nothing, its trailer naming the output" "$RC:$(git rev-parse HEAD):${SV_FILE:+named}" "1:$SV_TIP:named"
_ST_CHECK "which holds that check's output" grep -qx 'RESUMED-CHECK-OUTPUT' "$SV_FILE"
_ST_OUT_HAS "the pause kept for a fix and another resume" "then 'git edit --continue'"
_ST_RUN --abort

unfunction _SV_FILE
cd "$TMP/repo"
