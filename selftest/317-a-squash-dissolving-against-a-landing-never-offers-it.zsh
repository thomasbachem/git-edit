# A squash whose `fixup!` dissolves against another session's landing never offers squashing into
# that landing, as a fold never offers folding into one – it names keeping that part at the tip
_ST_SCENARIO "\e[1;96m[317] a squash dissolving against a landing never offers it\e[0m"
local SL_P SL_TIP
_ST_PZ_NEW sl
print base > README && git add README && git commit -qm "SL base"
print -l "import b from 'b';" "import c from 'c';" "import a from 'a';" "" "main();" > app.js
GIT_EDIT_ACTOR=sl-me _ST_RUN --commit --text "SL add main" -- app.js
print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "main();" > app.js
GIT_EDIT_ACTOR=sl-peer _ST_RUN --commit --text "SL sort imports" -- app.js
SL_P=$(git rev-parse HEAD)
print -l "import b from 'b';" "import c from 'c';" "" "main();" > app.js
git commit -qam "fixup! SL add main"
SL_TIP=$(git rev-parse HEAD)
GIT_EDIT_ACTOR=sl-me _ST_RUN -s=auto HEAD
_ST_EQ "a squash dissolving against another session's landing refuses, the branch as it was" \
	"$RC:$(git rev-parse HEAD):$(_ST_PZ_WT)" "1:${SL_TIP}:"
_ST_OUT_LACKS "never offering a squash into the landing" 'Squash that part into'
_ST_OUT_HAS "naming it kept at the tip" \
	"^  ${SL_P:0:7} (SL sort imports) is another session's landing, never squashed into – keep that part at the tip as a commit of its own"
_ST_OUT_HAS "its trailer too" "^git-edit: error – .* – keep that part at the tip, as ${SL_P:0:7} is another session's landing$"
cd "$TMP/repo"
