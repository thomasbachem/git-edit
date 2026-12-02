# A cut tag follows where the run itself says its commit went, and refuses what it can't move:
# • `-s=auto` folding an `amend!` into the cut's commit takes it onto the reworded commit, as does
#   an explicit squash into it with `--text`
# • With no default branch found, a main worktree on a branch built on the rewritten one or parted
#   from it stands in for nothing – the rewritten branch's cut follows its rewrite
# • A tag of a tag refuses as `--at`'s cut up front and stays on a rewrite, said – read off the tag
#   object itself, as git 2.55's `%(*objecttype)` peels it to the commit
_ST_SCENARIO "\e[1;96m[304] a cut tag follows what the run names\e[0m"
local CF_TIP CF_X
# Prints the branch's subjects oldest first, the cut's commit marked with a `*`
_CF_LINE () {
	local C CUT=$(git rev-parse -q --verify 'cut-1^{commit}')
	local -a L
	for C in ${(f)"$(git rev-list --reverse HEAD)"}; do
		L+=("$(git log -1 --format=%s "$C")")
		[ "$C" = "$CUT" ] && L[-1]+="*"
	done
	print -rn -- "${(j: :)L}"
}

# An `amend!` folded into the cut's commit
_ST_PZ_NEW cf-amend
git config edit.followTag 'cut-*'
_ST_PZ_C a.txt a A && _ST_PZ_C b.txt b B && git tag cut-1 && _ST_PZ_C c.txt c C
print b2 >> b.txt && git add b.txt && git commit -qm "amend! B" -m "B reworded"
_ST_RUN -s=auto "$(git rev-parse HEAD)"
_ST_EQ "an amend! squashed into the cut's commit takes the cut along" "${RC}:$(_CF_LINE)" "0:A B reworded* C"
_ST_OUT_HAS "said as followed" "^Tag cut-1 followed the rewrite, "
_ST_OUT_LACKS "never left behind" "^Tag cut-1 points into"

# An explicit squash into the cut's commit with a new message, a commit between them
_ST_PZ_NEW cf-squash
git config edit.followTag 'cut-*'
_ST_PZ_C a.txt a A && _ST_PZ_C b.txt b B && git tag cut-1 && _ST_PZ_C c.txt c C
print b2 >> b.txt && git add b.txt && git commit -qm fix
_ST_RUN -s="$(git rev-parse HEAD~2)" HEAD --text "B2"
_ST_EQ "as does an explicit squash with --text past a commit between" "${RC}:$(_CF_LINE)" "0:A B2* C"
_ST_OUT_HAS "said as followed" "^Tag cut-1 followed the rewrite, "

# No default branch, the main worktree on a branch built on the one rewritten
_ST_PZ_NEW cf-trunk
git config edit.followTag 'cut-*'
git checkout -q -b trunk && _ST_PZ_C a.txt a A && _ST_PZ_C b.txt b B && git tag cut-1 && _ST_PZ_C c.txt c C
git branch -q -D main 2>/dev/null
git checkout -q -b side && _ST_PZ_C s.txt s S
CF_X=$PWD
git worktree add -q "$TMP/pz-cf-trunk-wt" trunk && cd "$TMP/pz-cf-trunk-wt"
_ST_RUN -M --text=A2 "$(git rev-parse HEAD~2)"
_ST_EQ "trunk's own rewrite takes its cut along" "${RC}:$(_CF_LINE)" "0:A2 B* C"
_ST_OUT_LACKS "never naming side as holding it" "still holds it"
cd "$CF_X"

# As does one parted from it, forked below the one rewritten as trunk moved on
_ST_PZ_NEW cf-parted
git config edit.followTag 'cut-*'
git checkout -q -b trunk && _ST_PZ_C a.txt a A && _ST_PZ_C b.txt b B && git tag cut-1
git branch -q -D main 2>/dev/null
git checkout -q -b side && _ST_PZ_C s.txt s S && git checkout -q trunk && _ST_PZ_C c.txt c C && git checkout -q side
CF_X=$PWD
git worktree add -q "$TMP/pz-cf-parted-wt" trunk && cd "$TMP/pz-cf-parted-wt"
_ST_RUN -M --text=A2 "$(git rev-parse HEAD~2)"
_ST_EQ "trunk's rewrite takes its cut along, side forked below its tip" "${RC}:$(_CF_LINE)" "0:A2 B* C"
_ST_OUT_LACKS "never naming side as holding it" "still holds it"
cd "$CF_X"

# A tag of a tag
_ST_PZ_NEW cf-nest
git config edit.followTag 'cut-*'
_ST_PZ_C a.txt a A && _ST_PZ_C b.txt b B && git tag -a -m inner cut-inner && git tag -a -m nested cut-nest cut-inner 2>/dev/null && _ST_PZ_C h.txt h H
CF_TIP=$(git rev-parse HEAD)
print N > n.txt
_ST_RUN --commit --text N --at=cut-nest -- n.txt
_ST_EQ "a cut tagging a tag refuses up front" "${RC}:$(git rev-parse HEAD)" "1:${CF_TIP}"
_ST_OUT_HAS "saying so" "^git-edit: error – --at=cut-nest is signed or tags a tag, which a run can't move without losing what it holds – nothing was done\$"
_ST_OUT_LACKS "before building anything" "^Placing "
CF_X=$(git rev-parse cut-nest)
_ST_RUN -M --text=A2 "$(git rev-parse HEAD~2)"
_ST_EQ "a rewrite below it leaves it as it was" "${RC}:$(git rev-parse cut-nest)" "0:${CF_X}"
_ST_OUT_HAS "saying why" "^Not followed though edit.followTag names it – it tags another tag\$"

unfunction _CF_LINE
cd "$TMP/repo"
