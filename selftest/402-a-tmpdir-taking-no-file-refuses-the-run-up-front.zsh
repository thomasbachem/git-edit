# A `TMPDIR` taking no file refuses a run before it starts – its temp paths went unchecked,
# a reword at the tip ending `ok` with the post-rewrite hook unrun, a landing with the checkout
# left behind, its files reading as deleted:
# • Refused for a missing dir, a file and, where the caller can't write it, a read-only dir
# • `--status` and `--abort` still answer, a pause made before cleared
# • A writable one runs as before
_ST_SCENARIO "\e[1;96m[402] a TMPDIR taking no file refuses the run up front\e[0m"
local TD_GONE=$TMP/td-gone/none TD_FILE=$TMP/td-file TD_RO=$TMP/td-ro TD_OK=$TMP/td-ok TD_TIP
print -r -- x > "$TD_FILE"
mkdir -p "$TD_RO" "$TD_OK"
_ST_PZ_NEW td
_ST_PZ_C a a1 "TD a" && _ST_PZ_C b b1 "TD b"
print -rl -- '#!/bin/sh' 'cat >> "$(git rev-parse --git-dir)/td-rewritten"' > .git/hooks/post-rewrite
chmod +x .git/hooks/post-rewrite
TD_TIP=$(git rev-parse HEAD)
TMPDIR=$TD_GONE _ST_RUN -M --text "TD b2" HEAD
_ST_EQ "a reword at the tip under a missing TMPDIR refuses" "$RC:$(git rev-parse HEAD)" "1:$TD_TIP"
_ST_OUT_HAS "naming the dir" "No temp file can be made in $TD_GONE – nothing was done"
_ST_OUT_HAS "and what still answers" "--status and --abort answer without one"
TMPDIR=$TD_FILE _ST_RUN -M --text "TD b2" HEAD
_ST_EQ "as under one naming a file" "$RC:$(git rev-parse HEAD)" "1:$TD_TIP"
chmod 555 "$TD_RO"
if [ ! -w "$TD_RO" ]; then
	TMPDIR=$TD_RO _ST_RUN -M --text "TD b2" HEAD
	_ST_EQ "and a read-only one" "$RC:$(git rev-parse HEAD)" "1:$TD_TIP"
fi
chmod 755 "$TD_RO"
# A landing leaves the checkout as it was
git branch td-side
git checkout -q td-side && _ST_PZ_C s s1 "TD s" && git checkout -q main
TMPDIR=$TD_GONE _ST_RUN --land=td-side
_ST_EQ "a landing under it refuses, the checkout untouched" \
	"$RC:$(git rev-parse HEAD):$(git status --porcelain | tr '\n' '|')" "1:$TD_TIP:"
# A pause made before still read and cleared
_ST_RUN HEAD~1
_ST_EQ "an edit pauses" "$RC:$([ -n "$(_ST_PZ_WT)" ] && echo paused)" "2:paused"
TMPDIR=$TD_GONE _ST_RUN --continue
_ST_EQ "its resume under it refuses, the pause kept" "$RC:$([ -n "$(_ST_PZ_WT)" ] && echo paused)" "1:paused"
TMPDIR=$TD_GONE _ST_RUN --status
_ST_OUT_HAS "--status still shows it" 'In-flight operation: edit'
TMPDIR=$TD_GONE _ST_RUN --abort
_ST_EQ "and --abort clears it" "$RC:$(_ST_PZ_WT):$(git rev-parse HEAD)" "0::$TD_TIP"
# A writable one runs, the hook with it
TMPDIR=$TD_OK _ST_RUN -M --text "TD b2" HEAD
_ST_EQ "a writable TMPDIR rewords" "$RC:$(git log -1 --format=%s):$([ -s .git/td-rewritten ] && echo hooked)" "0:TD b2:hooked"
TMPDIR=$TD_OK _ST_RUN --land=td-side
_ST_EQ "and lands, the checkout brought along" "$RC:$(git log -1 --format=%s):$(git status --porcelain | tr '\n' '|')" "0:TD s:"
cd "$TMP/repo"
