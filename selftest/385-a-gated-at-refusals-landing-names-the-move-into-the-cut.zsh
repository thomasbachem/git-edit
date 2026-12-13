# A `--commit` or `--exec` given `--at=<cut>` and refused by its gate offers to land the built
# history as is, which places nothing – so it names the move that then takes the placed commits
# into the cut, both run as printed ending with the cut on the newest
# • A run placing several names them as one run, `<oldest>..<newest>`
# • One placed `--after` the cut's commit, the cut holding it back as asked, names no move
_ST_SCENARIO "\e[1;96m[385] a gated --at refusal's landing names the move into the cut\e[0m"
local GA_TIP GA_LAND GA_MOVE
# Makes repo <name> of commits A B C D, each writing a file of its name, `cut-1` on B
_GA_REPO () {
	local S
	_ST_PZ_NEW "$1"
	git config edit.followTag 'cut-*'
	for S in A B C D; do
		_ST_PZ_C "$S.txt" "$S" "$S"
		[ $S = B ] && git tag cut-1
	done
}
# Prints the branch's subjects oldest first, the cut's commit marked with a `*`
_GA_LINE () {
	local C CUT=$(git rev-parse -q --verify 'cut-1^{commit}')
	local -a L
	for C in ${(f)"$(git rev-list --reverse HEAD)"}; do
		L+=("$(git log -1 --format=%s "$C")")
		[ "$C" = "$CUT" ] && L[-1]+="*"
	done
	print -rn -- "${(j: :)L}"
}
# Reads the refusal's two commands into `GA_LAND` and `GA_MOVE`, each without its `git edit`
_GA_HINTS () {
	GA_LAND=$(sed -n 's/^  Built history is at .*, or land that history as is: git edit \(.*\)$/\1/p' <<<"$OUT")
	GA_MOVE=$(sed -n 's/^  That landing leaves cut-1 below what this run placed – then run git edit \(.*\) for the cut to take it in$/\1/p' <<<"$OUT")
}

_GA_REPO ga-commit
GA_TIP=$(git rev-parse HEAD)
print -r N > N.txt
_ST_RUN --commit --text N --at=cut-1 --verify=false -- N.txt
_ST_EQ "a gated --commit --at the cut refuses, nothing landed" "$RC:$(git rev-parse HEAD)" "1:$GA_TIP"
_GA_HINTS
_ST_EQ "offering the landing as is and the move after it, of what it placed" "${GA_LAND%% *}:$GA_MOVE" "--exec:--move=$(git rev-parse --short=12 "${GA_LAND##* }~2") --at=cut-1"
_ST_RUN ${(z)GA_LAND}
_ST_EQ "the landing run as printed lands it past the cut, held back" "$RC:$(_GA_LINE)" "0:A B* N C D"
_ST_RUN ${(z)GA_MOVE}
_ST_EQ "the move run as printed takes it into the cut, the branch unmoved" "$RC:$(_GA_LINE)" "0:A B N* C D"

_GA_REPO ga-exec
_ST_RUN --exec --at=cut-1 --verify=false -- sh -c 'echo E > E.txt && git add E.txt && git commit -qm E && echo F > F.txt && git add F.txt && git commit -qm F'
_GA_HINTS
_ST_EQ "an --exec placing two names them as one run" "$RC:${GA_MOVE}" "1:--move=$(git rev-parse --short=12 "${GA_LAND##* }~3")..$(git rev-parse --short=12 "${GA_LAND##* }~2") --at=cut-1"
_ST_RUN ${(z)GA_LAND}
_ST_RUN ${(z)GA_MOVE}
_ST_EQ "both run as printed leave the cut on the newest" "$RC:$(_GA_LINE)" "0:A B E F* C D"

_GA_REPO ga-after
print -r N > N.txt
_ST_RUN --commit --text N --after=cut-1 --verify=false -- N.txt
_ST_OUT_HAS "--after the cut's commit offers the landing as is" 'or land that history as is: git edit --exec'
_ST_OUT_LACKS "naming no move, as the cut holds it back as asked" 'That landing leaves'

unfunction _GA_REPO _GA_LINE _GA_HINTS
cd "$TMP/repo"
