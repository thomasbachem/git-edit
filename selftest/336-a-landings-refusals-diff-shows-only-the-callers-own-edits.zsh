# A synced file editing a landed line again, read as lacking the landing's others, refuses naming
# the diff that tells edits on top of what landed – against the tip, its path literal:
# • A later landing in the same file shows in no diff the refusal names
# • `src/[id].js` takes in no edit of `src/i.js` beside it
_ST_SCENARIO "\e[1;96m[336] a landings refusal's diff shows only the caller's own edits\e[0m"
local LD_P LD_CMD LD_T

# Makes and enters repo <name>: `<path>` of twenty lines, a peer's landing of lines 10 and 18
# and another's of line 2 after it, the checkout synced – sets `LD_T`, the tip
_LD_REPO () {
	# Args: <name> <path>
	_ST_PZ_NEW "$1"
	LD_P=$2
	mkdir -p "${LD_P:h}"
	print -l {1..20} > "$LD_P" && git add -A && git commit -qm "LD base"
	GIT_EDIT_ACTOR=ld-peer _ST_RUN --commit --text "LD peer 10+18" --edits "{\"$LD_P\": [[\"10\\n\", \"10P\\n\"], [\"18\\n\", \"18P\\n\"]]}"
	GIT_EDIT_ACTOR=ld-later _ST_RUN --commit --text "LD later 2" --edits "{\"$LD_P\": [[\"1\\n2\\n3\\n\", \"1\\n2Q\\n3\\n\"]]}"
	LD_T=$(git rev-parse HEAD)
	_ST_EQ "both landed, the checkout synced ($1)" "$(git log --format=%s -2 | tr '\n' '|'):$(sed -n '2p;10p' "$LD_P" | tr '\n' ' ')" "LD later 2|LD peer 10+18|:2Q 10P "
}
# Puts into `LD_CMD` the diff the refusal names and runs it, its output in `OUT`
_LD_DIFF () {
	LD_CMD=$(print -r -- "$OUT" | sed -n "s/.* – where '\(.*\)' shows only your own edits on top of what landed.*/\1/p" | head -1)
	OUT=$(sh -c "$LD_CMD" </dev/null 2>&1)
	RC=$?
}

_LD_REPO ld-later f
print -l 1 2Q {3..9} 10-mine {11..17} 18 18P 19 20 > f
GIT_EDIT_ACTOR=ld-self _ST_RUN --commit --text "LD whole" -- f
_ST_EQ "a synced file reading as lacking a landed line refuses" "$RC:$(git rev-parse HEAD)" "1:$LD_T"
_LD_DIFF
_ST_EQ "naming the diff against the tip" "$LD_CMD" "git diff ${LD_T:0:12} -- f"
_ST_EQ "which, run as printed, shows only the caller's own edits, no later landing's" \
	"$RC:$(print -r -- "$OUT" | grep -E '^[-+][^-+]' | tr '\n' ' ')" "0:-10P +10-mine +18 "

_LD_REPO ld-glob "src/[id].js"
print -l a > src/i.js && git add src/i.js && git commit -qm "LD i.js"
LD_T=$(git rev-parse HEAD)
print -l b > src/i.js
print -l 1 2Q {3..9} 10-mine {11..17} 18 18P 19 20 > "src/[id].js"
GIT_EDIT_ACTOR=ld-self _ST_RUN --commit --text "LD whole" -- "src/[id].js"
_ST_EQ "a name with glob characters refuses alike" "$RC:$(git rev-parse HEAD)" "1:$LD_T"
_LD_DIFF
_ST_EQ "naming its diff with the path marked literal" "$LD_CMD" "git diff ${LD_T:0:12} -- ':(literal)src/[id].js'"
_ST_EQ "which, run as printed, shows that file alone" \
	"$RC:$(print -r -- "$OUT" | grep -c 'src/i.js'):$(print -r -- "$OUT" | grep -E '^[-+][^-+]' | tr '\n' ' ')" "0:0:-10P +10-mine +18 "
unfunction _LD_REPO _LD_DIFF
cd "$TMP/repo"
