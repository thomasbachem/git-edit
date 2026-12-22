# Blame names the commit that wrote a line, whatever a caller has it skip or convert:
# • An ignore-revs file listing the commit, in `blame.ignoreRevsFile` or from git 2.98 on
#   by its name alone
# • A textconv driver shifting the lines
_ST_SCENARIO "\e[1;96m[433] a move finds a line's writer, whatever blame skips or converts\e[0m"
local BW_K BW_M1 BW_M2 BW_S BW_OLD=""
# Below git 2.50 no line identity is sure, so the move pauses there whatever blame says
[[ "$(git --version)" =~ '^git version 2\.([0-9]+)\.' ]] && (( match[1] < 50 )) && BW_OLD=1
for BW_K in name config textconv; do
	_ST_PZ_NEW bw-$BW_K
	print -l a b c d e f g > f && git add f && git commit -qm "BW base"
	print -l a b m1 c d e f g > f && git commit -qam "BW adds" && BW_M1=$(git rev-parse HEAD)
	print -l a b "m1 formatted" c d e f g > f && git commit -qam "BW formats" && BW_M2=$(git rev-parse HEAD)
	case $BW_K in
		textconv) git config diff.bw.textconv 'tail -n +3' && print 'f diff=bw' > .git/info/attributes ;;
		*)        print -r -- "$BW_M2" > .git-blame-ignore-revs && git add .git-blame-ignore-revs && git commit -qm "BW lists" ;;
	esac
	[ $BW_K = config ] && git config blame.ignoreRevsFile .git-blame-ignore-revs
	print -l a b "m1 formatted, edited" c d e f G > f && git commit -qam "BW edits" && BW_S=$(git rev-parse HEAD)
	_ST_RUN --move="$BW_M1" --move="$BW_M2" --after="$BW_S"
	if [ -n "$BW_OLD" ]; then
		_ST_EQ "a move past an edit of its line pauses before git 2.50 – $BW_K" "$RC" "2"
	else
		_ST_EQ "a move past an edit of its line lands – $BW_K" \
			"$RC:$(git log -3 --format=%s | tr '\n' '|'):$(git show HEAD~2:f | tr '\n' '|')" \
			"0:BW formats|BW adds|BW edits|:a|b|c|d|e|f|G|"
	fi
	(( RC )) && _ST_RUN --abort
done
_ST_EQ "every blame the script runs passes both flags" \
	"$(grep -E 'git [^|]*\bblame\b [^|]*--porcelain' "$SELF" | grep -v -c -e '--no-textconv --ignore-revs-file= ')" "0"
cd "$TMP/repo"
