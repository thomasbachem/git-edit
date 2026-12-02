# A squash whose `fixup!` dissolves against a later commit, refused at the tip with no pause
# held, names the ways on as a fold does – that part squashed into the commit writing it back,
# kept at the tip, or made again on the tip – naming that commit as the branch holds it
_ST_SCENARIO "\e[1;96m[308] a squash dissolving at the tip names the ways on\e[0m"
local SQ_S SQ_TIP SQ_A

# A `fixup!` deleting an import a later commit moved
_ST_PZ_NEW sq-moved
print -l "import b from 'b';" "import c from 'c';" "import a from 'a';" "" "export function main() {" "  return b(c());" "}" > app.js
git add app.js && git commit -qm "SQ add main"
print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "export function main() {" "  return b(c());" "}" > app.js
git commit -qam "SQ sort imports"
SQ_S=$(git rev-parse HEAD)
print -l "import b from 'b';" "import c from 'c';" "" "export function main() {" "  return b(c());" "}" > app.js
git commit -qam "fixup! SQ add main"
SQ_TIP=$(git rev-parse HEAD)
_ST_RUN -s=auto HEAD
_ST_EQ "a squash dissolving at the tip refuses, the branch as it was, no pause held" \
	"$RC:$(git rev-parse HEAD):$(_ST_PZ_WT):$(git status --porcelain)" "1:${SQ_TIP}::"
_ST_OUT_HAS "naming the commit writing the line back" "^  app.js:1 – [0-9a-f]* (SQ sort imports)$"
_ST_OUT_HAS "squashing that part there as the way on, by the branch's commit" \
	"^  Squash that part into ${SQ_S:0:7} (SQ sort imports) instead – a fixup! of its own, split off with 'git edit --split' where its commit holds other changes too.$"
_ST_OUT_HAS "or keeping it at the tip, or making it again there" \
	"^  Or keep it at the tip as a commit of its own, or, where it was made on a copy older than ${SQ_S:0:7}, make it again on the tip – the branch is as it was.$"
_ST_OUT_HAS "its trailer naming them" \
	"^git-edit: error – The squash would change the tip's content, at app.js – not applied – squash that part into ${SQ_S:0:7} instead, or keep it at the tip$"
# The way on as printed – the marker naming the commit writing the line back
_ST_RUN -M "$SQ_TIP" --text "fixup! SQ sort imports"
_ST_RUN -s=auto HEAD
_ST_EQ "and that way on lands, the import gone" "$RC:$(git show HEAD:app.js | grep -c "import a"):$(git rev-list --count HEAD)" "0:0:2"

# A `fixup!` reverting a later commit's line
_ST_PZ_NEW sq-revert
print -l a x y > f && git add f && git commit -qm "SQ target"
print -l b x y > f && git commit -qam "SQ A"
SQ_A=$(git rev-parse HEAD)
print -l a x y > f && git commit -qam "fixup! SQ target"
SQ_TIP=$(git rev-parse HEAD)
_ST_RUN -s=auto HEAD
_ST_EQ "as does one reverting a later commit's line" "$RC:$(git rev-parse HEAD):$(_ST_PZ_WT)" "1:${SQ_TIP}:"
_ST_OUT_HAS "naming that commit" "^  Squash that part into ${SQ_A:0:7} (SQ A) instead"
cd "$TMP/repo"
