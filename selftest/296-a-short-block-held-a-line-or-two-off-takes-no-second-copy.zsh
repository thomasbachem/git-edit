# A landed block of two lines the checkout holds a line or two from where it landed takes no
# second copy, the file kept, named and recorded – while one differing in a line merges in
_ST_SCENARIO "\e[1;96m[296] a short block held a line or two off takes no second copy\e[0m"
local SB_X SB_V

# Writes <file> as `f()` with <lines> after its line <n> of three
_SB296_FILE () {
	# Args: <file> [<n> <line>...]
	local F=$1 N=${2:-0} I
	shift
	(( $# )) && shift
	{
		print 'export function f(url) {'
		for I in 1 2 3; do
			print -r -- $'\t'"const v$I = $I;"
			(( I == N )) && print -rl -- "$@"
		done
		print -r -- $'\treturn v1 + v2 + v3;'
		print '}'
	} > "$F"
}

# The peer lands the guard after line 1, the checkout holding it after line <n> or one line other
for SB_V in 2:same 3:same 2:other; do
	_ST_PZ_NEW "sb-${SB_V/:/-}"
	_SB296_FILE f.js && git add f.js && git commit -qm "SB base"
	SB_X=$(git rev-parse HEAD)
	if [ "${SB_V#*:}" = same ]; then
		_SB296_FILE f.js "${SB_V%%:*}" $'\tif (!url) return null;' $'\turl = url.trim();'
	else
		_SB296_FILE f.js "${SB_V%%:*}" $'\tif (!url) return null;' $'\turl = url.toLowerCase();'
	fi
	cp f.js "$TMP/sb-wip.js"
	_SB296_FILE "$TMP/sb-put.js" 1 $'\tif (!url) return null;' $'\turl = url.trim();'
	GIT_EDIT_ACTOR=sb-peer _ST_RUN --commit --base="$SB_X" --text "SB guard" --put f.js="$TMP/sb-put.js"
	if [ "${SB_V#*:}" = other ]; then
		_ST_EQ "a block differing in a line merges in beside it" \
			"$RC:$(grep -c 'url.trim' f.js):$(grep -c 'toLowerCase' f.js)" "0:1:1"
		_ST_OUT_LACKS "naming no version of it" 'own version of a block that landed'
		continue
	fi
	_ST_EQ "a block held $(( ${SB_V%%:*} - 1 )) line(s) off lands, the checkout keeping its file as it was" \
		"$RC:$(git show HEAD:f.js | grep -c 'url.trim'):$(cmp -s f.js "$TMP/sb-wip.js" && print same)" "0:1:same"
	_ST_OUT_HAS "naming it" 'own version of a block that landed'
	_ST_EQ "and recording it" "$(cut -f2 .git/git-edit-unbrought 2>/dev/null)" "f.js"
done
unfunction _SB296_FILE
cd "$TMP/repo"
