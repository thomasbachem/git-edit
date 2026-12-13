# A resume asking for a check on its command line runs it, its first run's `--no-verify` aside:
# • `--verify` there lifts the decline and sticks, a failure pausing unapplied as any gate's
# • `--verify-span` alike, running the standing command at each commit
# • A plain resume keeps the decline, as does one passing `--no-verify` beside the check
_ST_SCENARIO "\e[1;96m[384] a resume asking for a check runs it past a declined gate\e[0m"
local NV_TIP NV_WT
# Makes `pz-nv-<name>`, its middle commit's file changed in an edit paused under `--no-verify`
_NV_PAUSE () {
	# Args: <name>
	_ST_PZ_NEW "nv-$1"
	_ST_PZ_C a.txt a "NV a"
	_ST_PZ_C b.txt b "NV b"
	_ST_PZ_C c.txt c "NV c"
	NV_TIP=$(git rev-parse HEAD)
	_ST_RUN --no-verify HEAD~1
	NV_WT=$(_ST_PZ_WT)
	print -r -- b2 > "${NV_WT:-$ST_NO_WT}/b.txt"
}
_NV_PAUSE ask
_ST_RUN --continue --verify="touch '$TMP/nv-ran'; false"
_ST_EQ "a --verify on the resume runs, its failure pausing with the branch unmoved" \
	"$RC:$([ -e "$TMP/nv-ran" ] && echo ran):$(git rev-parse HEAD)" "2:ran:$NV_TIP"
_ST_OUT_HAS "as a verify pause" '^git-edit: paused – verify failed'
_ST_OUT_LACKS "never as one skipped" 'Verify skipped'
rm -f "$TMP/nv-ran"
_ST_RUN --continue
_ST_EQ "the check sticks to the operation" "$RC:$([ -e "$TMP/nv-ran" ] && echo ran)" "2:ran"
_ST_RUN --no-verify --continue
_ST_EQ "--no-verify on a resume still applies it" "$RC:$(git show HEAD~1:b.txt)" "0:b2"
rm -f "$TMP/nv-ran"
_NV_PAUSE span
git config edit.verifyCmd "touch '$TMP/nv-ran'"
_ST_RUN --continue --verify-span
_ST_EQ "a --verify-span on the resume runs the standing command" "$RC:$([ -e "$TMP/nv-ran" ] && echo ran):$(git show HEAD~1:b.txt)" "0:ran:b2"
_ST_OUT_HAS "at each commit" '^Verified 2 commit(s) with '
rm -f "$TMP/nv-ran"
_NV_PAUSE plain
git config edit.verifyCmd "touch '$TMP/nv-ran'"
_ST_RUN --continue
_ST_EQ "a plain resume keeps the decline" "$RC:$([ -e "$TMP/nv-ran" ] || echo skipped)" "0:skipped"
_ST_OUT_HAS "saying so" 'Verify skipped – --no-verify was passed'
_NV_PAUSE both
_ST_RUN --continue --no-verify --verify="touch '$TMP/nv-ran'"
_ST_EQ "as does one passing --no-verify beside the check" "$RC:$([ -e "$TMP/nv-ran" ] || echo skipped)" "0:skipped"
cd "$TMP/repo"
