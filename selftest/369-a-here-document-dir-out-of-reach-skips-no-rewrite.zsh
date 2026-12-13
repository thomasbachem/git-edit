# Here-documents go under `TMPDIR`, whatever `TMPPREFIX` names – where it named a dir
# out of reach, a sequence editor came out empty and its rewrite was skipped under `ok`:
# • A move, a reorder, a placement and a fold each rewrite as asked, no `fixup!` left behind
# • A caller's exported `TMPPREFIX` reaches an `--exec` command as given, an unexported one none
# • A `TMPDIR` taking no file leaves it be, a pause still read by `--status` and `--abort`
_ST_SCENARIO "\e[1;96m[369] a here-document dir out of reach skips no rewrite\e[0m"
local TP_GONE=$TMP/tp-gone/none/zsh TP_RO=$TMP/tp-ro TP_C TP_EXEC=$TMP/tp-exec.out
mkdir -p "$TP_RO" && chmod 555 "$TP_RO"
_ST_PZ_NEW tp1
_ST_PZ_C a.txt a "TP a" && _ST_PZ_C b.txt b "TP b" && _ST_PZ_C c.txt c "TP c" && _ST_PZ_C d.txt d "TP d"
TMPPREFIX=$TP_GONE _ST_RUN --move=HEAD --before=HEAD~2
_ST_EQ "a move under a TMPPREFIX naming a missing dir moves" "$RC:$(git log --format=%s | tr '\n' '|')" "0:TP c|TP b|TP d|TP a|"
TMPPREFIX=$TP_RO/zsh _ST_RUN --reorder "$(git rev-parse HEAD)" "$(git rev-parse HEAD~1)"
_ST_EQ "a reorder under an unwritable one reorders" "$RC:$(git log --format=%s | tr '\n' '|')" "0:TP b|TP c|TP d|TP a|"
print -r -- n > n.txt
TMPPREFIX=$TP_GONE _ST_RUN --commit --text "TP n" --after=HEAD~3 -- n.txt
_ST_EQ "a placement lands beside its anchor" "$RC:$(git log --format=%s | tr '\n' '|')" "0:TP b|TP c|TP d|TP n|TP a|"
TP_C=$(git rev-parse ':/TP c')
print -r -- c2 > c.txt && git add c.txt
TMPPREFIX=$TP_GONE _ST_RUN --amend-into="$TP_C" -- c.txt
_ST_EQ "a fold reaches its target, no fixup! left" \
	"$RC:$(git log --format=%s | tr '\n' '|'):$(git show "$(git rev-parse ':/TP c'):c.txt")" "0:TP b|TP c|TP d|TP n|TP a|:c2"
# The caller's own, for the commands run on its behalf
TMPPREFIX=$TP_RO/zsh _ST_RUN --exec -- sh -c 'printf %s "${TMPPREFIX-unset}" > "$1"' sh "$TP_EXEC"
_ST_EQ "an --exec command sees the caller's exported TMPPREFIX" "$RC:$(<"$TP_EXEC")" "0:$TP_RO/zsh"
OUT=$(env -u TMPPREFIX GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" --exec -- sh -c 'printf %s "${TMPPREFIX-unset}" > "$1"' sh "$TP_EXEC" </dev/null 2>&1)
RC=$?
_ST_EQ "and none where the caller exported none" "$RC:$(<"$TP_EXEC")" "0:unset"
# A `TMPDIR` taking no file leaves zsh's own place, a pause still read by `--status` and `--abort`
_ST_RUN HEAD~1
_ST_EQ "an edit pauses" "$RC:$([ -n "$(_ST_PZ_WT)" ] && echo paused)" "2:paused"
TMPDIR=$TP_GONE _ST_RUN --status
_ST_OUT_HAS "a TMPDIR naming a missing dir still shows the pause" 'In-flight operation: edit'
TMPDIR=$TP_GONE _ST_RUN --abort
_ST_EQ "and aborts it" "$RC:$(_ST_PZ_WT):$(git log --format=%s | tr '\n' '|')" "0::TP b|TP c|TP d|TP n|TP a|"
chmod 755 "$TP_RO"
cd "$TMP/repo"
