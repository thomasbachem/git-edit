# A drop is named only for a commit whose whole change goes – one also adding a binary or an
# empty file, or flipping a mode, would lose that too, so it is named to fold into instead:
# • A dissolving fold taking back a later commit's lines while it also made a file executable
# • An edit's removed line a later commit put back while also adding a binary, an empty file or `+x`
_ST_SCENARIO "\e[1;96m[329] a commit changing more than lines is never named to drop\e[0m"
local MD_T MD_L MD_WT MD_X MD_CMD
local MD_FN="git () { if [ \"\$1\" = edit ]; then shift; GIT_EDIT_NO_AUTO_OPEN=1 ${(qq)SELF} \"\$@\"; else command git \"\$@\"; fi; }"

_ST_PZ_NEW md-fold
print -l a b c d e f > f && print '#!/bin/sh' > run.sh && git add -A && git commit -qm "MD base"
print -l a b c d e f X > f && git commit -qam "MD target adds X"
MD_T=$(git rev-parse HEAD)
print -l a bL c d e f X > f && chmod +x run.sh && git commit -qam "MD later rewrites b, run.sh executable"
MD_L=$(git rev-parse HEAD)
print g > g && git add g && git commit -qm "MD other"
print -l a b c d e f X Y > f
_ST_RUN --amend-into="$MD_T" --whole -- f
_ST_EQ "a fold taking back a later commit's lines refuses" "$RC:$(git log -1 --format=%s)" "1:MD other"
_ST_OUT_LACKS "never naming the drop of one that also flipped a mode" "git edit -d"
MD_CMD=$(print -r -- "$OUT" | sed -n "s/^  Fold that part into ${MD_L:0:7} .* instead – '\(.*\)' – only its lines.*/\1/p")
OUT=$(sh -c "$MD_FN; $MD_CMD" </dev/null 2>&1)
RC=$?
_ST_EQ "its fold into that commit, as printed, lands, the mode kept" \
	"$RC:$(git show HEAD:f | tr '\n' ' '):$(git ls-tree HEAD run.sh | cut -c1-6)" "0:a b c d e f X Y :100755"

for MD_X in binary empty mode; do
	_ST_PZ_NEW md-pb-$MD_X
	print -l a b c d e f > f && print '#!/bin/sh' > run.sh && git add -A && git commit -qm "MD base"
	print -l X a b c d e f K > f && git commit -qam "MD target adds X K"
	MD_T=$(git rev-parse HEAD)
	print -l a b c X d e f K > f
	case $MD_X in
		(binary) printf 'P\0N\0G' > logo.png ;;
		(empty) : > .keep ;;
		(mode) chmod +x run.sh ;;
	esac
	git add -A && git commit -qm "MD moves X, adds $MD_X"
	print g > g && git add g && git commit -qm "MD other"
	_ST_RUN "$MD_T"
	MD_WT=$(_ST_PZ_WT)
	print -l a b c d e f K > "${MD_WT:-$ST_NO_WT}/f"
	git -C "${MD_WT:-$ST_NO_WT}" add f
	_ST_RUN --continue
	MD_L=$(git rev-parse HEAD~1)
	_ST_OUT_HAS "an edit whose removed line a later commit put back names it ($MD_X)" \
		"^git-edit: ok – refs/heads/main moved .* – f:4 put back by ${MD_L:0:7} (MD moves X, adds $MD_X)$"
	_ST_OUT_HAS "and the fold into that commit, never its drop ($MD_X)" \
		"^Lines the edit took out of .*: to land their removal, commit it at the tip, or fold it into that commit with --amend-into=${MD_L:0:7} and --edits taking those lines out of f, with enough lines around them to match once.$"
done
cd "$TMP/repo"
