# A fold dissolving against a later commit prints its ways on as commands for staged and whole
# files – run from the checkout's top, staging committed at the tip as the patch `diff-index`
# makes of it – each landing the fold as printed, and as words for inputs or a tree:
# • Staged or whole, into that commit or at the tip, from the top or a subdirectory
# • A name holding glob characters, a pathspec staged and a name whole
# • Staging at the tip under `diff.noprefix`, a textconv and `diff.external`
# • Inputs and a tree named by the flag to change and the dissolving path alone, the tree
#   at the tip as a commit composed on it
_ST_SCENARIO "\e[1;96m[315] a dissolved fold's printed commands run in its input form\e[0m"
local DF_T DF_WANT DF_FORM DF_WAY DF_CMD DF_TR DF_B DF_P DF_SUB DF_S DF_TOP
local DF_FN="git () { if [ \"\$1\" = edit ]; then shift; GIT_EDIT_NO_AUTO_OPEN=1 ${(qq)SELF} \"\$@\"; else command git \"\$@\"; fi; }"

# Makes repo <name> with <path>: imports added unsorted, sorted, an export after, and with <two>
# `b.js` in the target too – sets `DF_T`, `DF_S` (the sort), `DF_WANT` and `DF_P`
_DF_HIST () {
	# Args: <repo name> <path> [two]
	_ST_PZ_NEW "$1"
	DF_P=$2
	mkdir -p "${DF_P:h}"
	print -l "import b from 'b';" "import c from 'c';" "import a from 'a';" "" "main();" > "$DF_P"
	[ -n "$3" ] && print -l one two > b.js
	git add -A && git commit -qm "DF add main"
	DF_T=$(git rev-parse HEAD)
	print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "main();" > "$DF_P" && git commit -qam "DF sort imports"
	DF_S=$(git rev-parse HEAD)
	print -l "import a from 'a';" "import b from 'b';" "import c from 'c';" "" "main();" "export x;" > "$DF_P" && git commit -qam "DF export"
	print -l "import b from 'b';" "import c from 'c';" "" "main();" "export x;" > "$TMP/df-want.js"
	DF_WANT=$(git hash-object "$TMP/df-want.js")
}
# Runs from <dir> the command a line of the refusal printed between its quotes, after <prefix>
_DF_RUN () {
	# Args: <prefix> <dir>
	DF_CMD=$(print -r -- "$OUT" | sed -n "s/^  $1'\(.*\)'.*/\1/p" | head -1)
	DF_CMD=${${DF_CMD%%\' – only its lines*}%%\'), or, where*}
	OUT=$(cd "$2" && sh -c "$DF_FN; ${DF_CMD//<msg>/DF\ at\ tip}" </dev/null 2>&1)
	RC=$?
}

# Staged and whole files, from the top and from the subdirectory of a name with glob characters
for DF_FORM in staged whole; do
	for DF_WAY in into tip; do
		for DF_SUB in "" "src/"; do
			_DF_HIST "df-$DF_FORM-$DF_WAY-${DF_SUB:+sub}" "${DF_SUB}[id].js"
			cp "$TMP/df-want.js" "$DF_P"
			[ $DF_FORM = staged ] && git add -- "$DF_P"
			DF_TOP=$PWD
			cd "./$DF_SUB" && _ST_RUN --amend-into="$DF_T" ${${DF_FORM:#staged}:+--whole} -- "[id].js"
			cd "$DF_TOP"
			_ST_EQ "a $DF_FORM fold from ${DF_SUB:-the top} dissolving refuses" "$RC:$(git log -1 --format=%s)" "1:DF export"
			if [ $DF_WAY = into ]; then
				_DF_RUN "Fold that part into .* instead – " "./$DF_SUB"
				_ST_EQ "its fold into the commit writing the line back, as printed from ${DF_SUB:-the top}, lands ($DF_FORM)" \
					"$RC:$(git rev-parse "HEAD:$DF_P"):$(git log --format=%s | tr '\n' '|'):$(git status --porcelain)" \
					"0:$DF_WANT:DF export|DF sort imports|DF add main|:"
			else
				_DF_RUN "Or commit that part at the tip (" "./$DF_SUB"
				_ST_EQ "its commit at the tip, as printed from ${DF_SUB:-the top}, lands ($DF_FORM)" \
					"$RC:$(git rev-parse "HEAD:$DF_P"):$(git log -1 --format=%s):$(git status --porcelain)" "0:$DF_WANT:DF at tip:"
			fi
		done
	done
done

# Staging at the tip through a patch no diff setting reshapes
_DF_HIST df-staged-config app.js
git config diff.noprefix true && git config diff.upper.textconv 'tr a-z A-Z <' && \
	print 'app.js diff=upper' > .git/info/attributes && git config diff.external false
cp "$TMP/df-want.js" app.js && git add app.js
_ST_RUN --amend-into="$DF_T" -- app.js
_DF_RUN "Or commit that part at the tip (" .
_ST_EQ "staging dissolving under diff settings, committed at the tip as printed, lands" \
	"$RC:$(git rev-parse HEAD:app.js):$(git log -1 --format=%s):$(git status --porcelain)" "0:$DF_WANT:DF at tip:"

# Inputs and a tree, a second path folding clean into the target beside the one dissolving
for DF_FORM in edits put patch tree; do
	_DF_HIST df-$DF_FORM app.js two
	print -l one TWO > "$TMP/df-b"
	case $DF_FORM in
		(edits) _ST_RUN --amend-into="$DF_T" --edits '{"app.js": [["import a from '"'a'"';\n", ""]], "b.js": [["two", "TWO"]]}' ;;
		(put) _ST_RUN --amend-into="$DF_T" --put app.js="$TMP/df-want.js" --put b.js="$TMP/df-b" ;;
		(patch)
			git diff --no-index -- app.js "$TMP/df-want.js" | sed "s#b$TMP/df-want.js#b/app.js#;s#^+++ .*#+++ b/app.js#" > "$TMP/df.patch"
			_ST_RUN --amend-into="$DF_T" --patch="$TMP/df.patch" --edits '{"b.js": [["two", "TWO"]]}' ;;
		(tree)
			DF_B=$(git hash-object -w "$TMP/df-want.js") DF_TR=$(git hash-object -w "$TMP/df-b")
			DF_TR=$(git ls-tree HEAD | sed "s/[0-9a-f]\{40,64\}\tapp.js\$/$DF_B\tapp.js/;s/[0-9a-f]\{40,64\}\tb.js\$/$DF_TR\tb.js/" | git mktree)
			_ST_RUN --amend-into="$DF_T" --tree="$(git commit-tree "$DF_TR" -p HEAD -m tree </dev/null)" ;;
	esac
	_ST_EQ "a fold from $DF_FORM dissolving refuses" "$RC:$(git log -1 --format=%s)" "1:DF export"
	_ST_OUT_HAS "naming the fold into the commit writing the line back in words, its path alone ($DF_FORM)" \
		"^  Fold that part into ${DF_S:0:7} (DF sort imports) instead – the fold again with --amend-into=${DF_S:0:7} in place of its target, its inputs cut to app.js – only its lines"
	_ST_OUT_HAS "and its commit at the tip ($DF_FORM)" \
		"^  Or commit that part at the tip (the fold again as --commit --text <msg> in place of --amend-into, its inputs cut to app.js${${DF_FORM:#tree}:+)}${${(M)DF_FORM:#tree}:+, the tree as a commit on the tip: --tree=\$(git commit-tree <tree> -p HEAD </dev/null))}, or"
	_ST_OUT_LACKS "never a command carrying the other path's input along ($DF_FORM)" "'git edit"
done
unfunction _DF_HIST _DF_RUN
cd "$TMP/repo"
