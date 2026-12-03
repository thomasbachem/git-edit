# A removal moving its file's content elsewhere takes back no copy of a line another
# caller removed, though the tip holds one – a stale move refuses, while one moving
# what the tip holds lands, beside code repeating a line cut too – one after the line
# the cut copy stood after, which the join pairs with it anew, refuses, naming `--base`
_ST_SCENARIO "\e[1;96m[294] a stale move restores no duplicate a landing removed\e[0m"
local DM_T DM_X DM_H

# Makes and enters repo <name>: `a.js` as <base> beside `c.js`, a peer turning it into <landed>
_DM294_REPO () {
	# Args: <name> <base> <landed>
	_ST_PZ_NEW "$1"
	print -r -- "$2" > a.js && print -l 'const c1 = 1;' 'const c2 = 2;' > c.js && git add -A && git commit -qm "DM base"
	print -r -- "$3" > "$TMP/dm-peer.js"
	GIT_EDIT_ACTOR=dm-peer _ST_RUN --commit --text "DM peer" --put "a.js=$TMP/dm-peer.js"
	DM_T=$(git rev-parse HEAD)
}
export GIT_EDIT_ACTOR=dm-self

for DM_X in beside apart; do
	if [ $DM_X = beside ]; then
		_DM294_REPO dm-$DM_X $'import a;\nimport b;\nimport b;\ninit();' $'import a;\nimport b;\ninit();'
	else
		_DM294_REPO dm-$DM_X $'init();\nconfig();\nload();\ninit();\nrun();' $'init();\nconfig();\nload();\nrun();'
	fi
	{ cat c.js; git show "$DM_T~1:a.js"; } > "$TMP/dm-c.js"
	_ST_RUN --commit --text "DM stale move" --rm a.js --put "c.js=$TMP/dm-c.js"
	_ST_EQ "a stale move restoring a copy the landing removed $DM_X the other refuses" "$RC:$(git rev-parse HEAD)" "1:$DM_T"
	_ST_OUT_HAS "naming the move's remedy" "Where the content of a\.js moved, look at the file it went to: where it holds the tip's copy (git show ${DM_T:0:12}:<path>) with only your own edits on it, restoring none of what landed replaced, pass --base as above, else carry what landed on it into that file"
	{ cat c.js; git show HEAD:a.js; } > "$TMP/dm-c.js"
	_ST_RUN --commit --text "DM move" --rm a.js --put "c.js=$TMP/dm-c.js"
	_ST_EQ "while one moving what the tip holds lands" "$RC:$(git show HEAD:c.js | wc -l | tr -d ' ')" "0:$(( $(git show HEAD~1:a.js | wc -l) + 2 ))"
done

_DM294_REPO dm-own $'function f() {\n  go();\n}\nfunction g() {\n  stop();\n}' $'function f() {\n  go();\n}'
{ cat c.js; git show HEAD:a.js; print -l 'function h() {' '  halt();' '}'; } > "$TMP/dm-c.js"
_ST_RUN --commit --text "DM move beside own code" --rm a.js --put "c.js=$TMP/dm-c.js"
_ST_EQ "as does one beside code of its own repeating a line the landing cut" "$RC:$(git show HEAD:c.js | grep -c '^}')" "0:2"
_DM294_REPO dm-join $'init();\nconfig();\nload();\ninit();\nrun();' $'init();\nconfig();\nload();\nrun();'
print -l 'const c1 = 1;' 'load();' > c.js && git commit -qam "DM c.js ending on load"
DM_H=$(git rev-parse HEAD)
{ cat c.js; git show HEAD:a.js; } > "$TMP/dm-c.js"
_ST_RUN --commit --text "DM move after the cut copy's neighbour" --rm a.js --put "c.js=$TMP/dm-c.js"
_ST_EQ "one into a file ending on the line the cut copy stood after refuses" "$RC:$(git rev-parse HEAD)" "1:$DM_H"
_ST_OUT_HAS "naming --base for a move of what the tip holds" "Where the content of a\.js moved, look at the file it went to: where it holds the tip's copy"
_ST_RUN --commit --text "DM move after the cut copy's neighbour" --base="${DM_H:0:12}" --rm a.js --put "c.js=$TMP/dm-c.js"
_ST_EQ "which lands it" "$RC:$(git show HEAD:c.js | grep -c 'init')" "0:1"
export GIT_EDIT_ACTOR=
unfunction _DM294_REPO
cd "$TMP/repo"
