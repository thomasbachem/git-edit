# A moved commit's edits carried to a crossed commit's step, which also stops on a conflict:
# • A resolution holding them already lands the step with them – lines and a file it adds alike
# • One holding neither form pauses as a conflict, naming the edits left, to stage rather than
#   amend, as the step's commit is still to be made – and lands every commit once they are made
# • Left out all the same, they land by the step proving the move's lines landed
_ST_SCENARIO "\e[1;96m[442] a carried edit made at a stop lands with its step\e[0m"
local CE_C CE_M CE_TREE CE_WT CE_ALL="0:CE after|CE beside|CE C writes|CE M edits|CE M rewords|CE before|CE base|:same"
local -i CE_N

# Below git 2.50 no line identity is sure, so a move carries no edit to begin with
if [[ ! "$(git --version)" =~ '^git version 2\.([0-9]+)\.' ]] || (( match[1] >= 50 )); then
	# Writes `f` – its first word, the lines C writes in two places and M's beside the first
	_S442_F () {
		# Args: <dir> <word> [<C's first line> <C's second line> [<M's line>]]
		local -a C1 C2
		[ -n "$3" ] && C1=("$3" c2) C2=("$4" n2)
		[ -n "$5" ] && C1+=("$5")
		print -l p "$2" q a1 a2 a3 a4 d "${C1[@]}" e b1 b2 b3 b4 "${C2[@]}" g > "$1/f"
	}
	# Moves two commits, one editing what C writes, one a word C edits, before C – to the stop at C
	_S442_STOP () {
		# Args: <name>
		_ST_PZ_NEW "$1"
		_S442_F . 'x one' && git add f && git commit -qm "CE base"
		_ST_PZ_C z z "CE before"
		_S442_F . 'x two' c1 n1 && print new > n && git add n && git commit -qam "CE C writes" && CE_C=$(git rev-parse --short HEAD)
		_ST_PZ_C w w "CE beside"
		_S442_F . 'X three' c1 n1 && git commit -qam "CE M rewords"
		_S442_F . 'X three' C1 N1 m && print NEW > n && git commit -qam "CE M edits" && CE_M=$(git rev-parse --short HEAD)
		_ST_PZ_C y y "CE after"
		CE_TREE=$(git rev-parse "HEAD^{tree}")
		_ST_RUN --move=HEAD~2 --move=HEAD~1 --after=HEAD~5
		CE_WT=$(_ST_PZ_WT)
		CE_WT=${CE_WT:-$ST_NO_WT}
		_S442_F "$CE_WT" 'X one' && git -C "$CE_WT" add f
		_ST_RUN --continue
	}
	# Prints the run's exit, the order it left and whether the tip kept its tree
	_S442_LANDED () {
		print -r -- "${RC}:$(git log --format=%s | tr '\n' '|'):$([ "$(git rev-parse "HEAD^{tree}")" = "$CE_TREE" ] && print same)"
	}

	_S442_STOP ce-made
	_ST_EQ "a crossed commit's step stops" "$RC:$(grep -c "This stop builds .* CE C writes" <<<"$OUT")" "2:1"
	_ST_OUT_HAS "taking edits of a moved one" "$CE_M (CE M edits)'s edits to lines in f land with $CE_C (CE C writes)"
	_S442_F "$CE_WT" 'X three' C1 N1 m && print NEW > "$CE_WT/n" && git -C "$CE_WT" add f n
	_ST_RUN --continue
	_ST_EQ "resolved to what they make, it lands at once" "$(_S442_LANDED)" "$CE_ALL"
	_ST_EQ "the edits in the crossed commit" "$(git show HEAD~2:n):$(git show HEAD~2:f | grep -c '^[CN]1$')" "NEW:2"
	_ST_OUT_LACKS "nothing left to the hand" 'Left to resolve\|rebase failed'

	_S442_STOP ce-other
	_S442_F "$CE_WT" 'X three' cX nX m && print other > "$CE_WT/n" && git -C "$CE_WT" add f n
	_ST_RUN --continue
	_ST_EQ "resolved to neither form, it pauses as a conflict" "$RC:$(git log -1 --format=%s)" "2:CE after"
	_ST_EQ "naming the edits left in each file, to stage" \
		"$(grep "^Left to resolve at $CE_C – [fn]: .* – make $CE_M's edit there by hand and stage it, then continue\.$" <<<"$OUT" | cut -d ' ' -f 7 | tr -d '\n')" "f:n:"
	_ST_OUT_HAS "the pause saying the same" \
		'^No conflicted files – this step takes the edits a move carried to it\. Make what its note names and stage it, then: git edit --continue$'
	_ST_OUT_LACKS "never a failure of git's, nor an amend" 'rebase failed\|amend'
	_ST_RUN --status
	_ST_OUT_HAS "as does its status" 'Make what its note names and stage it'
	_S442_F "$CE_WT" 'X three' C1 N1 m && print NEW > "$CE_WT/n" && git -C "$CE_WT" add f n
	_ST_RUN --continue
	_ST_EQ "every commit landing once they are made" "$(_S442_LANDED)" "$CE_ALL"
	_ST_OUT_LACKS "none gone" ') gone'

	_S442_STOP ce-left
	_S442_F "$CE_WT" 'X three' cX nX m && git -C "$CE_WT" add f
	for (( CE_N = 1; CE_N <= 4 && RC == 2; CE_N++ )); do _ST_RUN --continue; done
	_ST_EQ "left out all the same, they land on the tree the move began with" "$(_S442_LANDED)" "$CE_ALL"
	unfunction _S442_F _S442_STOP _S442_LANDED
fi
cd "$TMP/repo"
