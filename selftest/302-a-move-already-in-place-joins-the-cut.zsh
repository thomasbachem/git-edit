# `--move … --at=<cut>` of commits already right after the cut's commit takes
# them in all the same, the tag alone moving onto the newest – an annotated
# one re-made, `--undo` taking back that move alone, never the run before it
_ST_SCENARIO "\e[1;96m[302] a move already in place joins the cut\e[0m"
# Makes repo <name> of commits <subject>..., each writing a file of its name, `cut-1` on <cut>
_IP_REPO () {
	# Args: <name> <cut> <subject>...
	local CUT=$2 S
	_ST_PZ_NEW "$1"
	git config edit.followTag 'cut-*'
	shift 2
	for S in "$@"; do
		_ST_PZ_C "$S.txt" "$S" "$S"
		[ "$S" = "$CUT" ] && git tag cut-1
	done
}
# Prints the branch's subjects oldest first, the cut's commit marked with a `*`
_IP_LINE () {
	local C CUT=$(git rev-parse -q --verify 'cut-1^{commit}')
	local -a L
	for C in ${(f)"$(git rev-list --reverse HEAD)"}; do
		L+=("$(git log -1 --format=%s "$C")")
		[ "$C" = "$CUT" ] && L[-1]+="*"
	done
	print -rn -- "${(j: :)L}"
}

_IP_REPO ip-one B A B C D
IP_TIP=$(git rev-parse HEAD) IP_CUT=$(git rev-parse cut-1)
_ST_RUN --move="$(git rev-parse HEAD~1)" --at=cut-1
_ST_EQ "one already right after the cut's commit joins the cut, the branch unmoved" "${RC}:$(git rev-parse HEAD):$(_IP_LINE)" "0:${IP_TIP}:A B C* D"
_ST_OUT_HAS "saying the tag took it in" "^Tag cut-1 took in what already sat right after its commit, ${IP_CUT:0:12} → $(git rev-parse --short=12 HEAD~1)\$"
_ST_OUT_HAS "the trailer naming the tag's move" "^git-edit: ok – refs/heads/main unchanged, cut-1 moved onto $(git rev-parse --short=12 HEAD~1)\$"
_ST_OUT_LACKS "never a no-op" "nothing to move"

_IP_REPO ip-two B A B C D
_ST_RUN --move="$(git rev-parse HEAD~1)" --move="$(git rev-parse HEAD)" --at=cut-1
_ST_EQ "several in place all join it, the tag on the newest" "${RC}:$(_IP_LINE)" "0:A B C D*"

_ST_PZ_NEW ip-ann
git config edit.followTag 'cut-*'
_ST_PZ_C A.txt A A && _ST_PZ_C B.txt B B && git tag -a -m "the cut" cut-1 && _ST_PZ_C C.txt C C && _ST_PZ_C D.txt D D
_ST_RUN --move="$(git rev-parse HEAD~1)" --at=cut-1
_ST_EQ "an annotated cut is re-made there, its message kept" "${RC}:$(git cat-file -t cut-1):$(git for-each-ref --format='%(contents:subject)' refs/tags/cut-1):$(_IP_LINE)" "0:tag:the cut:A B C* D"

# `--undo` takes back the tag's move alone, after a reword that moved it too
_IP_REPO ip-undo B A B C D
_ST_RUN -M --text=A2 "$(git rev-parse HEAD~3)"
IP_TIP=$(git rev-parse HEAD) IP_CUT=$(git rev-parse cut-1)
_ST_RUN --move="$(git rev-parse HEAD~1)" --at=cut-1
_ST_EQ "the reworded line's cut takes in the commit in place" "${RC}:$(_IP_LINE)" "0:A2 B C* D"
_ST_RUN --undo
_ST_EQ "--undo puts the tag back, the reword kept" "${RC}:$(git rev-parse HEAD):$(git rev-parse cut-1):$(_IP_LINE)" "0:${IP_TIP}:${IP_CUT}:A2 B* C D"
_ST_OUT_HAS "saying so" "^Undid: move --at=cut-1 – tag cut-1 back on ${IP_CUT:0:12}\$"
_ST_RUN --undo
_ST_EQ "a further --undo takes back the reword" "${RC}:$(_IP_LINE)" "0:A B* C D"
_IP_REPO ip-undo-moved B A B C D
_ST_RUN --move="$(git rev-parse HEAD~1)" --at=cut-1
IP_TIP=$(git rev-parse HEAD~3)
git tag -f cut-1 "$IP_TIP" >/dev/null
_ST_RUN --undo
_ST_EQ "a tag moved since stays, refused" "${RC}:$(git rev-parse cut-1)" "1:${IP_TIP}"
_ST_OUT_HAS "saying so" "^git-edit: error – Tag cut-1 has moved since that operation – refusing to move it back over that, so nothing was undone\$"

# Without `--at` it stays the no-op it was
_IP_REPO ip-after B A B C D
_ST_RUN --move="$(git rev-parse HEAD~1)" --after=cut-1
_ST_EQ "--after its commit leaves the cut as it was" "${RC}:$(_IP_LINE)" "0:A B* C D"
_ST_OUT_HAS "said as nothing to move" "nothing to move\$"

unfunction _IP_REPO _IP_LINE
cd "$TMP/repo"
