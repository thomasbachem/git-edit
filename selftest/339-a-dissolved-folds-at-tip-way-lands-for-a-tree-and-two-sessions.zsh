# A fold dissolving against a later commit names a way to commit that part at the tip that lands:
# • A bare tree, through a commit composed on the tip from it, under no `--base` where the
#   part it takes back is another session's landing
# • Staging, its patch in a file of its own each time, so another session following the same
#   command at once in that checkout commits none of its staging through this one's
_ST_SCENARIO "\e[1;96m[339] a dissolved fold's at-tip way lands for a tree and two sessions\e[0m"
local TS_T TS_TR TS_CMD TS_W
local -a TS_LEFT
local TS_FN="git () { if [ \"\$1\" = edit ]; then shift; GIT_EDIT_NO_AUTO_OPEN=1 ${(qq)SELF} \"\$@\"; else command git \"\$@\"; fi; }"

# Makes repo <name>: `app.js` with imports added unsorted, sorted, an export after, and `b.js`
# – sets `TS_T`, the target, and writes `ts-want.js`, the target's change undone at the tip
_TS_HIST () {
	# Args: <repo name>
	_ST_PZ_NEW "$1"
	print -l "import b from 'b';" "import c from 'c';" "import a from 'a';" "" "main();" > app.js
	print -l one two > b.js
	git add -A && git commit -qm "TS add main"
	TS_T=$(git rev-parse HEAD)
	print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "main();" > app.js && git commit -qam "TS sort imports"
	print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "main();" "export x;" > app.js && git commit -qam "TS export"
	print -l "import b from 'b';" "import c from 'c';" "" "main();" "export x;" > "$TMP/ts-want.js"
}

_TS_HIST ts-tree
TS_TR=$(git ls-tree HEAD | sed "s/[0-9a-f]\{40,64\}\tapp.js\$/$(git hash-object -w "$TMP/ts-want.js")\tapp.js/" | git mktree)
_ST_RUN --amend-into="$TS_T" --tree="$TS_TR"
_ST_EQ "a fold from a bare tree dissolving refuses" "$RC:$(git log -1 --format=%s)" "1:TS export"
TS_W=$(print -r -- "$OUT" | sed -n 's/^  Or commit that part at the tip (.*, the tree as a commit on the tip: \(--tree=.*<\/dev\/null)\)), or, where.*/\1/p')
_ST_EQ "naming the tree as a commit on the tip" "$TS_W" '--tree=$(git commit-tree <tree> -p HEAD </dev/null)'
OUT=$(sh -c "$TS_FN; git edit --commit --text 'TS at tip' ${TS_W//<tree>/$TS_TR}" </dev/null 2>&1)
RC=$?
_ST_EQ "which, followed as worded, lands" "$RC:$(git show HEAD:app.js | grep -c "import a"):$(git log -1 --format=%s)" "0:0:TS at tip"

# Against another session's landing, where taking it back is meant
# – no `--base`, which a commit composed on the tip refuses
_ST_PZ_NEW ts-meant
print -l a b c > f && git add f && git commit -qm "TS base"
GIT_EDIT_ACTOR=ts-b _ST_RUN --commit --text "TS B own" --edits '{"f": [["a\n", "A\n"]]}'
TS_T=$(git rev-parse HEAD)
GIT_EDIT_ACTOR=ts-a _ST_RUN --commit --text "TS A adds d" --edits '{"f": [["c\n", "c\nd\n"]]}'
print -l a2 b c > "$TMP/ts-put"
TS_TR=$(git ls-tree HEAD | sed "s/[0-9a-f]\{40,64\}\tf\$/$(git hash-object -w "$TMP/ts-put")\tf/" | git mktree)
GIT_EDIT_ACTOR=ts-b _ST_RUN --amend-into="$TS_T" --tree="$TS_TR"
TS_W=$(print -r -- "$OUT" | sed -n "s/.*another session's landing, so taking its lines back is yours to mean – commit that part at the tip – the fold again as \(--commit .*\) in place of --amend-into, .*, the tree as a commit on the tip: \(--tree=.*<\/dev\/null)\) – only its lines.*/\1 \2/p")
_ST_EQ "a bare tree taking back another session's landing names the commit at the tip without --base" \
	"$RC:$TS_W" '1:--commit --text <msg> --tree=$(git commit-tree <tree> -p HEAD </dev/null)'
OUT=$(GIT_EDIT_ACTOR=ts-b sh -c "$TS_FN; git edit --commit --text 'TS at tip' ${${TS_W#*<msg> }//<tree>/$TS_TR}" </dev/null 2>&1)
RC=$?
_ST_EQ "which, followed as worded, lands" "$RC:$(git show HEAD:f | tr '\n' ' '):$(git log -1 --format=%s)" "0:a2 b c :TS at tip"

# Another session's staging of `b.js`, its at-tip command run while this one's runs
_TS_HIST ts-two
cp "$TMP/ts-want.js" app.js && git add app.js
_ST_RUN --amend-into="$TS_T" -- app.js
_ST_EQ "a staged fold dissolving refuses" "$RC:$(git log -1 --format=%s)" "1:TS export"
TS_CMD=$(print -r -- "$OUT" | sed -n "s/^  Or commit that part at the tip ('\(.*\)'), or, where.*/\1/p")
print -l one TWO > b.js && git add b.js
{
	print -r -- 'git () { if [ "$1" = edit ]; then return 0; else command git "$@"; fi; }'
	print -r -- "${${TS_CMD//app.js/b.js}//<msg>/TS\ other}"
} > "$TMP/ts-other.sh"
# Under noclobber, as `mktemp` already made the file the patch goes to
OUT=$(sh -C -c "git () { if [ \"\$1\" = edit ]; then shift; sh -C \"$TMP/ts-other.sh\" </dev/null; GIT_EDIT_NO_AUTO_OPEN=1 ${(qq)SELF} \"\$@\"; else command git \"\$@\"; fi; }; ${TS_CMD//<msg>/TS\ at\ tip}" </dev/null 2>&1)
RC=$?
_ST_EQ "its at-tip command lands its own part alone, the other session's staging kept" \
	"$RC:$(git show --format=%s --name-only HEAD | tr '\n' ' '):$(git diff --cached --name-only)" "0:TS at tip  app.js :b.js"
TS_LEFT=("$(git rev-parse --git-path git-edit-part)".*(N))
_ST_EQ "leaving no patch file behind" "${#TS_LEFT}" "0"
unfunction _TS_HIST
cd "$TMP/repo"
