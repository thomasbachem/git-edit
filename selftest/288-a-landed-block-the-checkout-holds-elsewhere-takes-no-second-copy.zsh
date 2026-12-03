# A landed block the checkout holds elsewhere comes along without a second copy, the file left
# as it was and named – content can't tell a move from a snippet used twice:
# • A `--put` placing it apart from where the edits hold it, moved or grown there – committed
#   whole then, the block moves where the edits hold it
# • A landing made elsewhere, there between blank lines, in a file the edits keep free of them
# • Beside a block the edits lack, which a merge would bring in
# • Another caller's snippet the edits hold elsewhere keeps its record, so committing the file
#   whole refuses rather than take it back
# • Two new lines merge in as before, as does a block the edits lack alone
_ST_SCENARIO "\e[1;96m[288] a landed block the checkout holds elsewhere takes no second copy\e[0m"
local S288_TIP S288_NEW

# Prints method <name> of the scenario's class and the blank line after it
_S288_M () {
	# Args: <name> – one ending `-tight` without the blank line, `-` the blank line alone
	case ${1%-tight} in
		(-) ;;
		(fetch) printf '\tfetch(id) {\n\t\treturn this.request(id);\n\t}\n' ;;
		(extract) printf '\tstatic extract(url) {\n\t\tconst at = url.indexOf("/d/");\n\t\treturn url.slice(at + 3);\n\t}\n' ;;
		(upgrade) printf '\tstatic upgrade(url) {\n\t\tif (!url) return url;\n\t\treturn url.replace("/16/", "/64/");\n\t}\n' ;;
		(upgrade-full) printf '\tstatic upgrade(url) {\n\t\tif (!url) return url;\n\t\tif (url.startsWith("data:")) return url;\n\t\treturn url.replace("/16/", "/64/");\n\t}\n' ;;
		(*) printf '\t%s() {\n\t\treturn "%s";\n\t}\n' "${1%-tight}" "${1%-tight}" ;;
	esac
	[[ "$1" == *-tight ]] || print
}
# Writes <file> as the class holding each <name>'s method in order
_S288_FILE () {
	# Args: <file> <name>...
	local F=$1 N
	shift
	{ printf 'export class Drive {\n\tstatic FOLDER = "appData";\n\n\n'; for N in "$@"; do _S288_M "$N"; done; print '}'; } > "$F"
}
# Writes <file> as the class with no field and no blank line, bar those `-` asks for
_S288_BARE () {
	# Args: <file> <name>...
	local F=$1 N
	shift
	{ print 'export class Drive {'; for N in "$@"; do _S288_M "$N"; done; print '}'; } > "$F"
}
# Writes <file> as four functions, the first <n> lines of a guard in `f()` and in `g()` where asked
_S288_FNS () {
	# Args: <file> <n> <in f(), 0 or 1> <in g(), 0 or 1>
	local -a GUARD=($'\tif (!url) return null;' $'\turl = url.trim();' $'\tif (url.startsWith("#")) return null;')
	GUARD=("${(@)GUARD[1,$2]}")
	{
		print 'export function f(url) {'
		(( $3 )) && print -rl -- "${GUARD[@]}"
		printf '\treturn fetch(url);\n}\n\nexport function mid() {\n\treturn 1;\n}\n\nexport function more() {\n\treturn 2;\n}\n\nexport function g(url) {\n'
		(( $4 )) && print -rl -- "${GUARD[@]}"
		printf '\treturn head(url);\n}\n'
	} > "$1"
}
# Commits <file> written by <writer> from <args> as the base, keeping its tip in `S288_TIP`
_S288_BASE () {
	# Args: <writer> <file> <arg>...
	"$@"
	git add -- "$2" && git commit -qm "S288 $2 base"
	S288_TIP=$(git rev-parse HEAD)
}

# The edits add two methods at the end, the commit the second alone, right below the field
_S288_BASE _S288_FILE s288-a.js fetch list
_S288_FILE s288-a.js fetch list extract upgrade
cp s288-a.js "$TMP/s288-wip.js"
_S288_FILE "$TMP/s288-put.js" upgrade fetch list
GIT_EDIT_ACTOR=s288 _ST_RUN --commit --base="$S288_TIP" --text "S288 upgrade added" --put s288-a.js="$TMP/s288-put.js"
_ST_EQ "a put placing a block apart from where the edits hold it lands" \
	"$RC:$(git show HEAD:s288-a.js | grep -c 'static upgrade')" "0:1"
_ST_EQ "the checkout keeps its file as it was, the block in it once" \
	"$(grep -c 'static upgrade' s288-a.js):$(cmp -s s288-a.js "$TMP/s288-wip.js" && print same)" "1:same"
_ST_OUT_HAS "naming it as holding its own version of a block that landed" 'own version of a block that landed'
GIT_EDIT_ACTOR=s288 _ST_RUN --commit --text "S288 rest" -- s288-a.js
_ST_EQ "committed whole then, the file moves the block to where the edits hold it" \
	"$RC:$(git show HEAD:s288-a.js | grep -c 'static upgrade'):$(git diff --quiet HEAD -- s288-a.js && print clean)" "0:1:clean"

# The edits hold the block grown by a line
_S288_BASE _S288_FILE s288-b.js fetch list
_S288_FILE s288-b.js fetch list extract upgrade-full
cp s288-b.js "$TMP/s288-wip.js"
_S288_FILE "$TMP/s288-put.js" upgrade fetch list
GIT_EDIT_ACTOR=s288 _ST_RUN --commit --base="$S288_TIP" --text "S288 upgrade begun" --put s288-b.js="$TMP/s288-put.js"
_ST_EQ "a put of a block the edits hold grown elsewhere lands" "$RC:$(git show HEAD:s288-b.js | grep -c 'static upgrade')" "0:1"
_ST_EQ "the checkout keeps that file as it was" \
	"$(grep -c 'static upgrade' s288-b.js):$(cmp -s s288-b.js "$TMP/s288-wip.js" && print same)" "1:same"
_ST_OUT_HAS "naming it too" 'own version of a block that landed'
git reset -q --hard

# The same block landed elsewhere between blank lines, the edits keeping the file free of them
_S288_BASE _S288_BARE s288-c.js fetch-tight p1-tight p2-tight p3-tight list-tight
git worktree add -q --detach "$TMP/s288-side" HEAD
_S288_BARE "$TMP/s288-side/s288-c.js" fetch-tight - upgrade p1-tight p2-tight p3-tight list-tight
git -C "$TMP/s288-side" commit -qam "S288 upgrade landed"
S288_NEW=$(git -C "$TMP/s288-side" rev-parse HEAD)
git worktree remove --force "$TMP/s288-side"
_S288_BARE s288-c.js fetch-tight p1-tight p2-tight p3-tight list-tight upgrade-tight
cp s288-c.js "$TMP/s288-wip.js"
_ST_RUN --exec --base="$S288_TIP" --no-verify -- git reset -q --hard "$S288_NEW"
_ST_EQ "a landing made elsewhere lands" "$RC:$(git rev-parse HEAD)" "0:$S288_NEW"
_ST_EQ "the sync keeps the file as it was, the block in it once" \
	"$(grep -c 'static upgrade' s288-c.js):$(cmp -s s288-c.js "$TMP/s288-wip.js" && print same)" "1:same"
_ST_OUT_HAS "naming it" 'own version of a block that landed'
git reset -q --hard

# The put also adds a method the edits lack
_S288_BASE _S288_FILE s288-d.js fetch list
_S288_FILE s288-d.js fetch list upgrade
cp s288-d.js "$TMP/s288-wip.js"
_S288_FILE "$TMP/s288-put.js" upgrade fetch ping list
GIT_EDIT_ACTOR=s288 _ST_RUN --commit --base="$S288_TIP" --text "S288 upgrade+ping added" --put s288-d.js="$TMP/s288-put.js"
_ST_EQ "a put pairing such a block with one the edits lack lands" \
	"$RC:$(git show HEAD:s288-d.js | grep -c -e 'static upgrade' -e 'ping()')" "0:2"
_ST_EQ "the checkout keeps that file as it was too" \
	"$(grep -c 'static upgrade' s288-d.js):$(cmp -s s288-d.js "$TMP/s288-wip.js" && print same)" "1:same"
_ST_OUT_HAS "naming it as well" 'own version of a block that landed'
git reset -q --hard

# Another caller lands in `g()` the three-line guard the edits added in `f()`
_S288_BASE _S288_FNS s288-e.js 3 0 0
_S288_FNS s288-e.js 3 1 0
cp s288-e.js "$TMP/s288-wip.js"
_S288_FNS "$TMP/s288-put.js" 3 0 1
GIT_EDIT_ACTOR=s288-peer _ST_RUN --commit --base="$S288_TIP" --text "S288 g guarded" --put s288-e.js="$TMP/s288-put.js"
S288_NEW=$(git rev-parse HEAD)
_ST_EQ "a snippet the edits hold elsewhere lands, the checkout keeping its file as it was" \
	"$RC:$(cmp -s s288-e.js "$TMP/s288-wip.js" && print same)" "0:same"
_ST_OUT_HAS "naming the file" 'own version of a block that landed'
GIT_EDIT_ACTOR=s288 _ST_RUN --commit --text "S288 f guarded" -- s288-e.js
_ST_EQ "committed whole by the edits' caller, it refuses rather than take the snippet back" \
	"$RC:$(git rev-parse HEAD):$(git show HEAD:s288-e.js | grep -c 'url.trim')" "1:$S288_NEW:1"
_ST_OUT_HAS "naming the move as the caller's own way out" 'the landed block moved by you among them'
_ST_OUT_HAS "never a block of its own standing in for the landed one" 'never a block of yours it reads as a different one that landed, which --base would drop'
git reset -q --hard

# The same with two lines, too few to tell anything
_S288_BASE _S288_FNS s288-f.js 2 0 0
_S288_FNS s288-f.js 2 1 0
_S288_FNS "$TMP/s288-put.js" 2 0 1
GIT_EDIT_ACTOR=s288-peer _ST_RUN --commit --base="$S288_TIP" --text "S288 g guarded" --put s288-f.js="$TMP/s288-put.js"
_ST_EQ "two new lines the edits hold elsewhere merge in" "$RC:$(grep -c 'url.trim' s288-f.js)" "0:2"
git reset -q --hard

# A method the edits lack, beside edits of their own
_S288_BASE _S288_FILE s288-g.js fetch list
_S288_FILE s288-g.js fetch list upgrade
_S288_FILE "$TMP/s288-put.js" fetch extract list
GIT_EDIT_ACTOR=s288 _ST_RUN --commit --base="$S288_TIP" --text "S288 extract added" --put s288-g.js="$TMP/s288-put.js"
_ST_EQ "a block the edits lack merges in beside them" \
	"$RC:$(grep -c 'static extract' s288-g.js):$(grep -c 'static upgrade' s288-g.js)" "0:1:1"
git reset -q --hard
unfunction _S288_M _S288_FILE _S288_BARE _S288_FNS _S288_BASE
