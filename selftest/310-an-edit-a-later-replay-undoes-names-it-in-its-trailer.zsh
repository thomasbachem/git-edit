# An in-place edit removing lines a later commit's clean replay puts back – an import it moved –
# lands as asked, its trailer naming the first line put back and how many more, a line above
# it how to land the removal, which as printed lands at the tip, and as worded folds those
# lines alone into that commit, another session's uncommitted edit in the file left its own
_ST_SCENARIO "\e[1;96m[310] an edit a later replay undoes names it in its trailer\e[0m"
local PB_T PB_WT PB_S

# Commits `app.js` and, with <two>, `lib.js` alike, the imports then sorted – sets `PB_T`
_PB_HIST () {
	# Args: <repo name> [two]
	local F
	_ST_PZ_NEW "$1"
	for F in app.js ${2:+lib.js}; do
		print -l "import b from 'b';" "import c from 'c';" "import a from 'a';" "" "export const ${F:r} = () => b(c());" > $F
	done
	git add -A && git commit -qm "PB add"
	PB_T=$(git rev-parse HEAD)
	for F in app.js ${2:+lib.js}; do
		print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "export const ${F:r} = () => b(c());" > $F
	done
	git commit -qam "PB sort imports"
	print g > g.txt && git add g.txt && git commit -qm "PB other"
}
# Edits `PB_T` in place, dropping the import from each <file>, and continues
_PB_EDIT () {
	# Args: <file>...
	local F
	_ST_RUN "$PB_T"
	PB_WT=$(_ST_PZ_WT)
	for F in "$@"; do
		print -l "import b from 'b';" "import c from 'c';" "" "export const ${F:r} = () => b(c());" > "${PB_WT:-$ST_NO_WT}/$F"
		git -C "${PB_WT:-$ST_NO_WT}" add -- "$F"
	done
	_ST_RUN --continue
}

_PB_HIST pb-one
_PB_EDIT app.js
PB_S=$(git rev-parse HEAD~1)
_ST_EQ "an edit a later replay undoes lands as asked" \
	"$RC:$(git show HEAD~2:app.js | grep -c "import a"):$(git show HEAD:app.js | grep -c "import a")" "0:0:1"
_ST_OUT_HAS "its trailer naming the line put back" "^git-edit: ok – refs/heads/main moved .* – app.js:1 put back by ${PB_S:0:7} (PB sort imports)$"
_ST_OUT_HAS "a line above it how to land the removal" \
	"^Lines the edit took out of $(git rev-parse --short=7 HEAD~2) are back at the tip – app.js:1 put back by ${PB_S:0:7} (PB sort imports): to land their removal, commit it at the tip, or drop that commit, whose whole change they are ('git edit -d ${PB_S:0:7}').$"
_ST_EQ "the commit line still within a tail -3" "$(print -r -- "$OUT" | tail -3 | grep -c '^  edited: ')" "1"
_ST_RUN --commit --text "PB drop import" --edits '{"app.js": [["import a from '"'a'"';\n", ""]]}'
_ST_EQ "and the removal, committed at the tip, lands" "$RC:$(git show HEAD:app.js | grep -c "import a")" "0:0"

_PB_HIST pb-drop
_PB_EDIT app.js
_ST_RUN -d "$(git rev-parse HEAD~1)"
_ST_EQ "as does dropping that commit, as printed" "$RC:$(git show HEAD:app.js | grep -c "import a"):$(git log --format=%s | tr '\n' '|')" "0:0:PB other|PB add|"
# A commit changing more than the lines put back is named to fold into
_PB_HIST pb-fold
git reset -q --hard HEAD~2
print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "export const app = () => b(c(2));" > app.js
git commit -qam "PB sort imports and pass 2"
_PB_EDIT app.js
_ST_OUT_HAS "naming the fold into it, its lines alone through --edits" \
	"^Lines the edit took out of .*: to land their removal, commit it at the tip, or fold it into that commit with --amend-into=$(git rev-parse --short=7 HEAD) and --edits taking those lines out of app.js, with enough lines around them to match once.$"
_ST_OUT_LACKS "never the file whole" "--whole"
PB_S=$(git rev-parse HEAD)
# Another session's uncommitted edit in that file stays its own
sed 's/c(2)/c(PEER)/' app.js > app.js.new && mv app.js.new app.js
_ST_RUN --amend-into=$PB_S --edits '{"app.js": [["import a from '"'a'"';\n", ""]]}'
_ST_EQ "which, followed as worded, lands the removal in it" "$RC:$(git show HEAD:app.js | grep -c "import a"):$(git log -1 --format=%s)" "0:0:PB sort imports and pass 2"
_ST_EQ "the other session's edit left uncommitted" "$(git show HEAD:app.js | grep -c PEER):$(git diff -U0 -- app.js | grep -c '^+.*c(PEER)')" "0:1"

_PB_HIST pb-two two
_PB_EDIT app.js lib.js
_ST_OUT_HAS "several named as the first and how many more" \
	"^git-edit: ok – refs/heads/main moved .* – app.js:1 put back by $(git rev-parse --short=7 HEAD~1) (PB sort imports) and 1 more$"

# An edit nothing puts back names nothing
_PB_HIST pb-none
_ST_RUN "$PB_T"
PB_WT=$(_ST_PZ_WT)
print -l "import b from 'b';" "import c from 'c';" "import a from 'a';" "" "export const app = () => b(c(1));" > "${PB_WT:-$ST_NO_WT}/app.js"
git -C "${PB_WT:-$ST_NO_WT}" add app.js
_ST_RUN --continue
_ST_EQ "an edit nothing puts back lands" "$RC" "0"
_ST_OUT_LACKS "naming nothing put back" 'put back by'
unfunction _PB_HIST _PB_EDIT
cd "$TMP/repo"
