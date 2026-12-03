# A removal moving its file's content elsewhere takes back a landing that only
# reordered its lines no more than one changing them – a stale move refuses, by
# a put or a file taken whole, while one moving what the tip holds lands
_ST_SCENARIO "\e[1;96m[335] a stale move takes back no reorder that landed\e[0m"
local RO_B RO_T

# Makes and enters repo <name>: `a.js` of <base lines> beside `c.js`, a peer reordering it
# as <landed lines> – sets `RO_B` and `RO_T`, the tips before and after it
_RO335_REPO () {
	# Args: <name> <base lines> <landed lines>
	_ST_PZ_NEW "$1"
	print -r -- "$2" > a.js && print -l 'const c1 = 1;' > c.js && git add -A && git commit -qm "RO base"
	RO_B=$(git rev-parse HEAD)
	print -r -- "$3" > "$TMP/ro-peer.js"
	GIT_EDIT_ACTOR=ro-peer _ST_RUN --commit --text "RO peer" --put "a.js=$TMP/ro-peer.js"
	RO_T=$(git rev-parse HEAD)
}
export GIT_EDIT_ACTOR=ro-self

_RO335_REPO ro-sort $'import c;\nimport a;\nimport b;\nrun();' $'import a;\nimport b;\nimport c;\nrun();'
{ cat c.js; git show "${RO_B}:a.js"; } > "$TMP/ro-c.js"
_ST_RUN --commit --text "RO stale move" --rm a.js --put "c.js=$TMP/ro-c.js"
_ST_EQ "a stale move undoing sorted imports refuses" "$RC:$(git rev-parse HEAD)" "1:$RO_T"
_ST_OUT_HAS "naming the move's remedy" "Where the content of a\.js moved, look at the file it went to"
{ cat c.js; git show HEAD:a.js; } > "$TMP/ro-c.js"
_ST_RUN --commit --text "RO move" --rm a.js --put "c.js=$TMP/ro-c.js"
_ST_EQ "while one moving the sorted imports lands" "$RC:$(git show HEAD:c.js | sed -n 2p)" "0:import a;"

_RO335_REPO ro-swap $'function a() {\n\tone();\n}\nfunction b() {\n\ttwo();\n}' $'function b() {\n\ttwo();\n}\nfunction a() {\n\tone();\n}'
git show "${RO_B}:a.js" > d.js
_ST_RUN --commit --text "RO stale rename" --rm a.js -- d.js
_ST_EQ "as does a stale file taken whole in its place, undoing swapped functions" "$RC:$(git rev-parse HEAD)" "1:$RO_T"
export GIT_EDIT_ACTOR=
unfunction _RO335_REPO
cd "$TMP/repo"
