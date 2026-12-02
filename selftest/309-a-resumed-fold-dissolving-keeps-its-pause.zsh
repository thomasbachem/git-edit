# A fold resumed after stops resolved by hand refuses where part of it dissolved against a later
# commit's clean replay, keeping its pause, so that work isn't lost – where only those resolutions
# made the tip differ, it lands with its note as before:
# • Part dissolved, its stops resolved to the fold – refused, the pause kept for the cancel
# • Part dissolved beside a resolution that diverged – refused, naming both
# • A resolution diverging alone – lands with its note
# • A pause an older build left, its input form unsaid – the ways on in words
_ST_SCENARIO "\e[1;96m[309] a resumed fold dissolving keeps its pause\e[0m"
local RD_T RD_S RD_G RD_TIP RD_WT

# Commits `app.js` and `g`, the imports sorted, `g` edited, then `h` – sets `RD_T`, `RD_S`,
# `RD_G` and `RD_TIP` – staging `g`'s change, and with <drop> `app.js` without its import
_RD_HIST () {
	# Args: <repo name> [drop]
	_ST_PZ_NEW "$1"
	print -l "import b from 'b';" "import c from 'c';" "import a from 'a';" "" "main();" > app.js
	print -l x k > g
	git add app.js g && git commit -qm "RD target"
	RD_T=$(git rev-parse HEAD)
	print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "main();" > app.js
	git commit -qam "RD sort imports"
	RD_S=$(git rev-parse HEAD)
	print -l y k2 > g && git commit -qam "RD edit g"
	RD_G=$(git rev-parse HEAD)
	# Past the last stop, so none resolves itself to the staged tree
	print h > h && git add h && git commit -qm "RD other"
	RD_TIP=$(git rev-parse HEAD)
	print -l z k2 > g && git add g
	[ -n "$2" ] || return 0
	print -l "import b from 'b';" "import c from 'c';" "" "main();" > app.js && git add app.js
}
# Runs the fold, resolving its stop at the target to the fold and the one at `RD edit g` to <g>
_RD_FOLD () {
	# Args: <g at the second stop>
	_ST_RUN --amend-into="$RD_T"
	RD_WT=$(_ST_PZ_WT)
	_ST_RESOLVE "${RD_WT:-$ST_NO_WT}" g "$(print -l z k)" && _ST_RUN --continue
	_ST_RESOLVE "${RD_WT:-$ST_NO_WT}" g "$1" && _ST_RUN --continue
}

_RD_HIST rd-part drop
_RD_FOLD "$(print -l z k2)"
_ST_EQ "a resume part of which dissolved refuses, the branch as it was, its pause kept" \
	"$RC:$(git rev-parse HEAD):$(_ST_PZ_WT)" "1:${RD_TIP}:${RD_WT:-$ST_NO_WT}"
_ST_OUT_HAS "saying part of it dissolved" "^Part of the fold dissolved against a later commit's content, at app.js – nothing was applied$"
_ST_OUT_HAS "naming the commit writing the line back as the branch holds it" "^  app.js:1 – ${RD_S:0:7} (RD sort imports)$"
_ST_OUT_HAS "the ways on" "^  Fold that part into ${RD_S:0:7} (RD sort imports) instead – 'git edit --amend-into=${RD_S:0:7} -- app.js'"
_ST_OUT_HAS "and the cancel first" "^Cancel with git edit --abort first, which leaves your staging as it is.$"
mkdir sub && cd sub && _ST_RUN --continue
cd ..
_ST_EQ "a second resume refuses alike" "$RC:$(git rev-parse HEAD):$(_ST_PZ_WT)" "1:${RD_TIP}:${RD_WT:-$ST_NO_WT}"
_ST_OUT_HAS "its command, from a subdirectory, run from the top" \
	"^  Fold that part into ${RD_S:0:7} (RD sort imports) instead – 'cd .* && git edit --amend-into=${RD_S:0:7} -- app.js'"
# An older build saved no input form, which may have been whole files as well as staging
sed -i.bak '/^fold_words=/d' "$(git rev-parse --git-common-dir)/git-edit-state"
_ST_RUN --continue
_ST_EQ "a pause an older build left refuses alike" "$RC:$(git rev-parse HEAD):$(_ST_PZ_WT)" "1:${RD_TIP}:${RD_WT:-$ST_NO_WT}"
_ST_OUT_HAS "naming the ways on in words, never a command for a form it can't tell" \
	"^  Fold that part into ${RD_S:0:7} (RD sort imports) instead – the fold again with --amend-into=${RD_S:0:7} in place of its target, its inputs cut to app.js – only its lines"
_ST_OUT_LACKS "nor a staged commit at the tip" "git diff-index"
_ST_RUN --abort
_ST_EQ "--abort leaves the branch and the staging" "$RC:$(git rev-parse HEAD):$(git diff --cached --name-only | tr '\n' ' ')" "0:${RD_TIP}:app.js g "

_RD_HIST rd-both drop
_RD_FOLD "$(print -l z2 k2)"
_ST_EQ "one dissolving beside a resolution that diverged refuses too" "$RC:$(git rev-parse HEAD):$(_ST_PZ_WT)" "1:${RD_TIP}:${RD_WT:-$ST_NO_WT}"
_ST_OUT_HAS "naming the resolution as such" "^  g:1 – ${RD_G:0:7} (RD edit g), resolved at its stop$"
_ST_OUT_HAS "beside the commit writing the line back" "^  app.js:1 – ${RD_S:0:7} (RD sort imports)$"
_ST_RUN --abort

_RD_HIST rd-resolved
_RD_FOLD "$(print -l z2 k2)"
_ST_EQ "a resolution diverging alone lands" "$RC:$(git show HEAD:g | tr '\n' ' ')" "0:z2 k2 "
_ST_OUT_HAS "with its note" "^Note: tip tree differs from the staged result – a resolution changed content beyond the fold"
unfunction _RD_HIST _RD_FOLD
cd "$TMP/repo"
