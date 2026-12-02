# An in-place edit names a line put back only where a later commit's replay lost a removal
# of its own while still adding that text – a function or a brace added anew names none,
# while a helper moved to another file, or within a file renamed, is named there
_ST_SCENARIO "\e[1;96m[313] an edit names only lines a replay put back\e[0m"
local NP_T NP_WT

# Edits `NP_T` in place, writing <file> as the <line>s given, and continues
_NP_EDIT () {
	# Args: <file> <line>...
	_ST_RUN "$NP_T"
	NP_WT=$(_ST_PZ_WT)
	print -l -- "${@:2}" > "${NP_WT:-$ST_NO_WT}/$1"
	git -C "${NP_WT:-$ST_NO_WT}" add -- "$1"
	_ST_RUN --continue
}

# A later commit adding another function, its own brace and blank line
_ST_PZ_NEW np-fn
print -l "// header" "" "function a() {" "  return 1;" "}" "" "function b() {" "  return 2;" "}" "" "// footer" > f.js
git add f.js && git commit -qm "NP add a b"
NP_T=$(git rev-parse HEAD)
print -l "// header" "" "function c() {" "  return 3;" "}" "" "function a() {" "  return 1;" "}" "" "function b() {" "  return 2;" "}" "" "// footer" > f.js
git commit -qam "NP add c"
print g > g.txt && git add g.txt && git commit -qm "NP other"
_NP_EDIT f.js "// header" "" "function a() {" "  return 1;" "}" "" "// footer"
_ST_EQ "an edit removing a function lands" "$RC:$(git show HEAD:f.js | grep -c 'function b')" "0:0"
_ST_OUT_LACKS "naming no brace another function adds as put back" 'put back by'

# A later commit whose whole change is one closing brace
_ST_PZ_NEW np-brace
print -l "function a() {" "  return 1;" "" "// mid" "" "function b() {" "  return 2;" "}" "" "// end" > f.js
git add f.js && git commit -qm "NP add a b"
NP_T=$(git rev-parse HEAD)
print -l "function a() {" "  return 1;" "}" "" "// mid" "" "function b() {" "  return 2;" "}" "" "// end" > f.js
git commit -qam "NP close a"
print g > g.txt && git add g.txt && git commit -qm "NP other"
_NP_EDIT f.js "function a() {" "  return 1;" "" "// mid" "" "// end"
_ST_EQ "an edit removing a function beside a later brace lands" "$RC:$(git show HEAD:f.js | grep -c '^}')" "0:1"
_ST_OUT_LACKS "naming no drop of the commit adding the brace" 'put back by'

# A later commit moving the removed helper to another file
_ST_PZ_NEW np-move
print -l "import x;" "" "function keep() {}" "" "function helper() { return 42; }" "" "// end a" > a.js
print -l "// b" "" "// end b" > b.js
git add a.js b.js && git commit -qm "NP add a b"
NP_T=$(git rev-parse HEAD)
print -l "import x;" "" "function keep() {}" "" "// end a" > a.js
print -l "// b" "" "function helper() { return 42; }" "" "// end b" > b.js
git commit -qam "NP move helper to b"
print g > g.txt && git add g.txt && git commit -qm "NP other"
_NP_EDIT a.js "import x;" "" "function keep() {}" "" "// end a"
_ST_EQ "an edit removing a helper a later commit moved lands" "$RC:$(git show HEAD:b.js | grep -c helper)" "0:1"
_ST_OUT_HAS "naming it put back in the other file" \
	"^git-edit: ok – refs/heads/main moved .* – b.js:3 put back by $(git rev-parse --short=7 HEAD~1) (NP move helper to b)$"

# A later commit renaming the file and moving the removed import within it,
# the edit's other removal making the replay's file differ from the one renamed
_ST_PZ_NEW np-rename
print -l "function a() {" "  one();" "}" "" "function b() {" "  two();" "}" "" "tail1" "tail2" "tail3" > a.js
git add a.js && git commit -qm "NP base"
print -l "import x;" "function a() {" "  one();" "  keep();" "}" "" "function b() {" "  two();" "  helper();" "}" "" "tail1" "tail2" "tail3" > a.js
git commit -qam "NP add import, keep, helper"
NP_T=$(git rev-parse HEAD)
git mv a.js b.js
print -l "function a() {" "  one();" "  keep();" "}" "" "function b() {" "  two();" "  helper();" "}" "" "tail1" "tail2" "import x;" "tail3" > b.js
git commit -qam "NP rename to b, move import"
print g > g.txt && git add g.txt && git commit -qm "NP other"
_NP_EDIT a.js "function a() {" "  one();" "  keep();" "}" "" "function b() {" "  two();" "}" "" "tail1" "tail2" "tail3"
_ST_EQ "an edit removing an import a later commit moved in a file it renamed lands" "$RC:$(git show HEAD:b.js | grep -c import)" "0:1"
_ST_OUT_HAS "naming it put back under the new name" \
	"^git-edit: ok – refs/heads/main moved .* – b.js:12 put back by $(git rev-parse --short=7 HEAD~1) (NP rename to b, move import)$"
unfunction _NP_EDIT
cd "$TMP/repo"
