# A move across a commit deleting a line the moved commit wrote lands, that deletion carried to the
# moved commit – either commit named to move – as does one rewriting it into a copy of another line
_ST_SCENARIO "\e[1;96m[289] a move across a deletion of its line lands, the deletion carried\e[0m"
local MD_A MD_B MD_TREE

# Below git 2.50 no line identity is sure, so a move resolves no stop of its own to begin with
if [[ ! "$(git --version)" =~ '^git version 2\.([0-9]+)\.' ]] || (( match[1] >= 50 )); then
	# Commits `f.txt` holding each <line>
	_MD_C () {
		# Args: <subject> <line>...
		print -l -- "${@:2}" > f.txt && git add f.txt && git commit -qm "$1"
	}
	# Builds A rewriting a line of <base>, B rewriting that line again
	# – or deleting it, given none – and editing another, and a commit of another file atop
	_MD_REPO () {
		# Args: <name> <B's line or ""> <base line>...
		_ST_PZ_NEW "$1"
		git config rerere.enabled false
		local B=$2
		shift 2
		_MD_C "MD base" "$@"
		_MD_C "MD A rewrites l03" "${@[1,2]}" a1 "${@[4,-1]}" && MD_A=$(git rev-parse HEAD)
		_MD_C "MD B rewrites a1 and l09" "${@[1,2]}" ${B:+"$B"} "${@[4,8]}" b9 "${@[10,-1]}" && MD_B=$(git rev-parse HEAD)
		print x > g.txt && git add g.txt && git commit -qm "MD C other"
		MD_TREE=$(git rev-parse "HEAD^{tree}")
	}
	# Prints the change to `f.txt` of commit <rev>, its lines joined
	_MD_SHOW () {
		# Args: <rev>
		git show --format= "$1" -- f.txt | grep '^[-+][^-+]' | tr '\n' ' '
	}

	_MD_REPO md1 "" l01 l02 l03 l04 l05 l06 l07 l08 l09 l10
	_ST_RUN --move="$MD_A" --after="$MD_B"
	_ST_EQ "moved past a deletion of its line, it lands in the new order" "$RC:$(git log --format=%s | tr '\n' '|')" \
		"0:MD C other|MD A rewrites l03|MD B rewrites a1 and l09|MD base|"
	_ST_EQ "the tip's tree unchanged" "$(git rev-parse "HEAD^{tree}")" "$MD_TREE"
	_ST_EQ "the crossed commit keeping its own edit alone" "$(_MD_SHOW HEAD~2)" "-l09 +b9 "
	_ST_EQ "the moved commit taking the deletion" "$(_MD_SHOW HEAD~1)" "-l03 "
	_ST_OUT_LACKS "never refused as lines that did not land" 'did not land as its commits wrote them'

	_MD_REPO md2 "" l01 l02 l03 l04 l05 l06 l07 l08 l09 l10
	_ST_RUN --move="$MD_B" --before="$MD_A"
	_ST_EQ "the deleting commit moved before it lands the same" \
		"$RC:$(_MD_SHOW HEAD~2)|$(_MD_SHOW HEAD~1)|$(git rev-parse "HEAD^{tree}")" "0:-l09 +b9 |-l03 |$MD_TREE"

	# Its new text a copy of another line, held twice once it lands
	_MD_REPO md3 l07 "fn a() {" l02 l03 "}" l05 l06 l07 l08 l09 "}"
	_ST_RUN --move="$MD_A" --after="$MD_B"
	_ST_EQ "moved past a rewrite of its line into a copy of another, it lands" \
		"$RC:$(_MD_SHOW HEAD~2)|$(_MD_SHOW HEAD~1)|$(git rev-parse "HEAD^{tree}")" "0:-l09 +b9 |-l03 +l07 |$MD_TREE"
	unfunction _MD_C _MD_REPO _MD_SHOW
fi
cd "$TMP/repo"
