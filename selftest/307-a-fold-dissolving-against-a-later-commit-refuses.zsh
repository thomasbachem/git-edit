# A fold part of which merges into its target and dissolves as a later commit replays – a line it
# deletes that the later commit moved – refuses, as its tip would fall short of the fold and the
# checkout's sync write the line back:
# • Branch, staging and checkout stay as they were, whole files, `--edits` and staging alike
# • The refusal names the commit writing the line back, and the ways on, which land
# • A fold doing nothing else says so too, rather than that its target carries it
# • Against another session's landing, the copy's update or a commit under `--base` instead
_ST_SCENARIO "\e[1;96m[307] a fold dissolving against a later commit refuses\e[0m"
local DV_T DV_S DV_TIP DV_WANT

# Commits `app.js` as written, sorted, then exported – sets `DV_T`, `DV_S` and `DV_TIP`
_DV_HIST () {
	# Args: <repo name>
	_ST_PZ_NEW "$1"
	print -l "import b from 'b';" "import c from 'c';" "import a from 'a';" "" "export function main() {" "  return b(c());" "}" > app.js
	git add app.js && git commit -qm "DV add main"
	DV_T=$(git rev-parse HEAD)
	print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "export function main() {" "  return b(c());" "}" > app.js
	git commit -qam "DV sort imports"
	DV_S=$(git rev-parse HEAD)
	print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "export function main() {" "  return b(c());" "}" "" "export default main;" > app.js
	git commit -qam "DV export"
	DV_TIP=$(git rev-parse HEAD)
}
# Writes the caller's edit – the unused import dropped, 1 passed to `c()`
_DV_EDIT () {
	print -l "import b from 'b';" "import c from 'c';" "" "export function main() {" "  return b(c(1));" "}" "" "export default main;" > app.js
	DV_WANT=$(git hash-object app.js)
}

_DV_HIST dv-whole
_DV_EDIT
_ST_RUN --amend-into="$DV_T" --whole -- app.js
_ST_EQ "a whole file dissolving in part refuses, branch, staging and checkout untouched" \
	"$RC:$(git rev-parse HEAD):$(git diff --cached --name-only):$(git hash-object app.js)" "1:${DV_TIP}::$DV_WANT"
_ST_OUT_HAS "saying part of it dissolved" "^Part of the fold dissolved against a later commit's content, at app.js – nothing was applied$"
_ST_OUT_HAS "naming the commit writing the line back" "^  app.js:1 – ${DV_S:0:7} (DV sort imports)$"
_ST_OUT_HAS "folding that part there as the way on" \
	"^  Fold that part into ${DV_S:0:7} (DV sort imports) instead – 'git edit --amend-into=${DV_S:0:7} --whole -- app.js' – only its lines, through --edits or --patch, where a path holds other changes too, those folding into ${DV_T:0:7} apart.$"
_ST_OUT_HAS "or committing it at the tip, or rebuilding a stale copy" \
	"^  Or commit that part at the tip ('git edit --commit --text <msg> -- app.js'), or, where your copy is older than ${DV_S:0:7}, rebuild it from the tip ('git show HEAD:<path>') and fold again.$"
_ST_OUT_HAS "its trailer naming them" \
	"^git-edit: error – Part of the fold dissolved against a later commit's content, at app.js – nothing was applied – fold that part into ${DV_S:0:7} instead, or commit it at the tip$"
_ST_OUT_LACKS "no note of a landing" 'tip tree differs'
_ST_OUT_LACKS "never the target edited in place, where the replay writes the line back too" "git edit ${DV_T:0:7}"
_ST_OUT_LACKS "nor the snapshot, which takes a later line back for a stale copy" 'snapshot'
# The ways on as printed – the deletion alone into the commit named, the rest into the target
_ST_RUN --amend-into="$DV_S" --edits "{\"app.js\": [[\"import a from 'a';\\n\", \"\"]]}"
_ST_RUN --amend-into="$DV_T" --whole -- app.js
_ST_EQ "and the ways on land the fold whole" \
	"$RC:$(git rev-parse HEAD:app.js):$(git hash-object app.js):$(git show HEAD~2:app.js | grep -c 'c(1)')" "0:$DV_WANT:$DV_WANT:1"

_DV_HIST dv-edits
_DV_EDIT
_ST_RUN --amend-into="$DV_T" --edits "{\"app.js\": [[\"import a from 'a';\\n\", \"\"], [\"c())\", \"c(1))\"]]}"
_ST_EQ "as do --edits, the checkout untouched" "$RC:$(git rev-parse HEAD):$(git hash-object app.js)" "1:${DV_TIP}:$DV_WANT"
_ST_OUT_HAS "naming the same commit" "^  app.js:1 – ${DV_S:0:7} (DV sort imports)$"

_DV_HIST dv-staged
_DV_EDIT
git add app.js
_ST_RUN --amend-into="$DV_T" -- app.js
_ST_EQ "and staging, which stays staged" "$RC:$(git rev-parse HEAD):$(git rev-parse :app.js)" "1:${DV_TIP}:$DV_WANT"

# A fold deleting that import alone dissolves whole – its target holds the line, carrying nothing
_DV_HIST dv-only
print -l "import b from 'b';" "import c from 'c';" "" "export function main() {" "  return b(c());" "}" "" "export default main;" > app.js
_ST_RUN --amend-into="$DV_T" --whole -- app.js
_ST_EQ "a fold dissolving whole refuses, nothing applied" "$RC:$(git rev-parse HEAD):$(git show "${DV_T}:app.js" | grep -c "import a")" "1:${DV_TIP}:1"
_ST_OUT_HAS "saying it dissolved, with the same ways on" "^The fold dissolved against a later commit's content, at app.js – nothing was applied$"
_ST_OUT_HAS "naming the commit writing it back" "^  app.js:1 – ${DV_S:0:7} (DV sort imports)$"
_ST_OUT_LACKS "never that its target carries it" 'already carries'
git checkout -q -- app.js

# Against another session's landing it never offers a fold into that commit – where nothing
# tells whether the copy predates it, a `--put` from outside, it names its update first
_ST_PZ_NEW dv-peer
print -l 1 2 3 4 5 6 7 8 > f.txt && git add f.txt && git commit -qm "DV base"
GIT_EDIT_ACTOR=dv-b _ST_RUN --commit --text "DV B own" --edits '{"f.txt": [["7\n", "7B\n"]]}'
DV_T=$(git rev-parse HEAD)
GIT_EDIT_ACTOR=dv-a _ST_RUN --commit --text "DV A line 2" --edits '{"f.txt": [["2\n", "2A\n"]]}'
DV_TIP=$(git rev-parse HEAD)
print -l 1 2 3 4 5 6B 7B 8 > "$TMP/dv-put.txt"
GIT_EDIT_ACTOR=dv-b _ST_RUN --amend-into="$DV_T" --put f.txt="$TMP/dv-put.txt"
_ST_EQ "a fold dissolving against a landing its copy may predate refuses, branch and file untouched" \
	"$RC:$(git rev-parse HEAD):$(tr '\n' ' ' < f.txt)" "1:${DV_TIP}:1 2A 3 4 5 6 7B 8 "
_ST_OUT_HAS "naming the landing" "^  f.txt:2 – ${DV_TIP:0:7} (DV A line 2), another session's landing$"
_ST_OUT_HAS "and the copy's update" \
	"^  Your copy of f.txt predates ${DV_TIP:0:7} (DV A line 2), another session's landing – bring it up to date with what landed ('git edit --carry=${DV_T:0:7}', or rebuild it from the tip), then fold again.$"
_ST_OUT_HAS "its trailer naming it" "^git-edit: error – .* – bring your copy up to date with ${DV_TIP:0:7}, another session's landing, then fold again$"
_ST_OUT_LACKS "never a fold into the landing" "--amend-into=${DV_TIP:0:7}"
git restore --staged f.txt && git checkout -q -- f.txt
# The caller's own landing is its to change, as any commit of its own – dropped where that
# part takes back its whole change, as a fold into it would leave it empty
GIT_EDIT_ACTOR=dv-b _ST_RUN --commit --text "DV B line 5" --edits '{"f.txt": [["5\n", "5B\n"]]}'
DV_TIP=$(git rev-parse HEAD)
print -l 1 2A 3 4 5 6 7B 8 > f.txt && git add f.txt
GIT_EDIT_ACTOR=dv-b _ST_RUN --amend-into="$DV_T"
_ST_EQ "one against the caller's own landing refuses" "$RC:$(git rev-parse HEAD)" "1:${DV_TIP}"
_ST_OUT_HAS "naming its drop" "^  That part takes back the whole of ${DV_TIP:0:7} (DV B line 5), so a fold into it would leave it empty – drop it instead, 'git edit -d ${DV_TIP:0:7}'"
_ST_OUT_LACKS "never a fold leaving it empty" "--amend-into=${DV_TIP:0:7}"
git restore --staged f.txt && git checkout -q -- f.txt

# A copy holding another session's sort, deleting a line it moved on purpose, names `--base`
_ST_PZ_NEW dv-peer-mover
print base > README && git add README && git commit -qm "DV base"
print -l "import b from 'b';" "import c from 'c';" "import a from 'a';" "" "export function main() {" "  return b(c());" "}" > app.js
GIT_EDIT_ACTOR=dv-me _ST_RUN --commit --text "DV add main" -- app.js
DV_T=$(git rev-parse HEAD)
print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "export function main() {" "  return b(c());" "}" > app.js
GIT_EDIT_ACTOR=dv-peer _ST_RUN --commit --text "DV sort imports" -- app.js
DV_TIP=$(git rev-parse HEAD)
print -l "import b from 'b';" "import c from 'c';" "" "export function main() {" "  return b(c(1));" "}" > app.js
DV_WANT=$(git hash-object app.js)
GIT_EDIT_ACTOR=dv-me _ST_RUN --amend-into="$DV_T" --whole -- app.js
_ST_EQ "a deliberate removal of a landing's line refuses, the file untouched" \
	"$RC:$(git rev-parse HEAD):$(git hash-object app.js)" "1:${DV_TIP}:$DV_WANT"
_ST_OUT_HAS "naming the commit at the tip under --base" \
	"^  ${DV_TIP:0:7} (DV sort imports) is another session's landing, so taking its lines back is yours to mean – commit that part at the tip – 'git edit --commit --base=${DV_TIP:0:7} --text <msg> -- app.js' – only its lines"
_ST_OUT_HAS "its trailer naming --base" "^git-edit: error – .* – commit that part at the tip with --base=${DV_TIP:0:7}, as ${DV_TIP:0:7} is another session's landing$"
_ST_OUT_LACKS "no note of a landing" 'tip tree differs'
git checkout -q -- app.js
unfunction _DV_HIST _DV_EDIT
cd "$TMP/repo"
