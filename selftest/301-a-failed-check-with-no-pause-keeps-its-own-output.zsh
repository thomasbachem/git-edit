# A failing check in a mode with no pause saves its output to a file of its own, which its
# trailer names, out of another run's reach – a gate pause keeps the one beside its state
_ST_SCENARIO "\e[1;96m[301] a failed check with no pause keeps its own output\e[0m"
local VO_X VO_Y

# Prints the file a trailer's `output in <path>` names
_VO_FILE () {
	sed -n 's/^git-edit: error – .* – output in \(.*\)$/\1/p' <<<"$OUT"
}
_ST_PZ_NEW vo1
_ST_PZ_C a.txt a "VO A"
_ST_PZ_C b.txt b "VO B"
print -r -- x > x.txt
print -r -- y > y.txt
_ST_RUN --commit --text X --verify="echo FAILURE-OF-X; false" -- x.txt
VO_X=$(_VO_FILE)
_ST_RUN --commit --text Y --verify="echo FAILURE-OF-Y; false" -- y.txt
VO_Y=$(_VO_FILE)
_ST_EQ "two failing commits name two files" "${VO_X:+x}:${VO_Y:+y}:$([ "$VO_X" != "$VO_Y" ] && print apart)" "x:y:apart"
_ST_CHECK "the first still holding its own output" grep -qx 'FAILURE-OF-X' "$VO_X"
_ST_CHECK "the second its own" grep -qx 'FAILURE-OF-Y' "$VO_Y"
_ST_CHECK "neither the pause's" test ! -e "$(git rev-parse --git-common-dir)/git-edit-state-verify"

_ST_RUN -d HEAD~1 --verify="echo FAILURE-OF-DROP; false"
_ST_OUT_HAS "a drop's gate pause names the file beside its state" '^git-edit: paused – verify failed at .*; output in .*/git-edit-state-verify;'
_ST_CHECK "which holds its output" grep -qx 'FAILURE-OF-DROP' "$(git rev-parse --git-common-dir)/git-edit-state-verify"
_ST_RUN --abort

unfunction _VO_FILE
cd "$TMP/repo"
