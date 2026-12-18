# A landing makes the pending fixups it brings onto the branch the lander's, whoever made them:
# • Its summary names them – after a fast-forward, a replay and a resumed replay alike
# • `--status` lists them as the lander's, its bare `-s=auto` squashing them, the maker's none
# • A landing bringing none names none, a fixup landed before it unnamed, a pushed one too
_ST_SCENARIO "\e[1;96m[430] a landing names the fixups it makes the lander's\e[0m"
# Prints the commits the summary names under its fixups line, `|`-joined
_LF_NAMED () {
	print -r -- "$OUT" | awk '/whoever made them/ { f = 1; next } f && /^  / { print; next } { f = 0 }' | tr '\n' '|'
}
# Fast-forward – the fixer's fixup lands as it is
_ST_PZ_NEW lf1
_ST_PZ_C a a1 "LF a"
_ST_PZ_C b b1 "LF b"
git worktree add -q -b fix "$TMP/lf1-wt" main 2>/dev/null
cd "$TMP/lf1-wt"
print a2 > a
GIT_EDIT_ACTOR=fixer _ST_RUN --commit --text "fixup! LF a" -- a
cd "$TMP/pz-lf1"
GIT_EDIT_ACTOR=lander _ST_RUN --land=fix
_ST_EQ "a fixup made on a branch lands by fast-forward" "$RC:$(git log -1 --format=%s)" "0:fixup! LF a"
_ST_OUT_HAS "its summary naming it the lander's now" \
	"^1 landed fixup(s) pending as yours now, whoever made them – git edit -s=auto squashes them:\$"
_ST_EQ "by SHA and subject" "$(_LF_NAMED)" "  $(git rev-parse --short=7 HEAD) fixup! LF a|"
GIT_EDIT_ACTOR=lander _ST_RUN --status
_ST_OUT_HAS "--status lists it as the lander's" "^  $(git rev-parse --short=7 HEAD) fixup! LF a – yours\$"
GIT_EDIT_ACTOR=fixer _ST_RUN -s=auto
_ST_EQ "the maker's bare -s=auto takes none" "$RC:$(git log -1 --format=%s)" "0:fixup! LF a"
_ST_OUT_HAS "saying so" "No pending fixups of yours on main – nothing to squash"
GIT_EDIT_ACTOR=lander _ST_RUN -s=auto
_ST_EQ "the lander's squashes it" "$RC:$(git log --format=%s | tr '\n' '|'):$(git show HEAD~1:a)" "0:LF b|LF a|:a2"
git worktree remove --force "$TMP/lf1-wt"
# Replay – the target moved past the fork, the fixup landing as a copy beside a commit of the branch
_ST_PZ_NEW lf2
_ST_PZ_C a a1 "LF2 a"
git worktree add -q -b fix "$TMP/lf2-wt" main 2>/dev/null
cd "$TMP/lf2-wt"
print a2 > a
GIT_EDIT_ACTOR=fixer _ST_RUN --commit --text "fixup! LF2 a" -- a
_ST_PZ_C c c1 "LF2 c"
cd "$TMP/pz-lf2"
_ST_PZ_C d d1 "LF2 d"
GIT_EDIT_ACTOR=lander _ST_RUN --land=fix
_ST_EQ "a replay lands it as a copy" "$RC:$(git log --format=%s | tr '\n' '|')" "0:LF2 c|fixup! LF2 a|LF2 d|LF2 a|"
_ST_EQ "its summary naming the copy alone" "$(_LF_NAMED)" "  $(git rev-parse --short=7 HEAD~1) fixup! LF2 a|"
# A landing bringing none names none – the fixup landed before it pending all the same
git worktree add -q -b more "$TMP/lf2-more" main 2>/dev/null
( cd "$TMP/lf2-more" && _ST_PZ_C e e1 "LF2 e" )
GIT_EDIT_ACTOR=lander _ST_RUN --land=more
_ST_OUT_HAS "a landing bringing no fixup" "^Landed 1 of 1 commit(s) from more onto main:\$"
_ST_OUT_LACKS "names none" "whoever made them"
git worktree remove --force "$TMP/lf2-wt"
git worktree remove --force "$TMP/lf2-more"
# Resumed – the fixup conflicts with the target, the landing pausing, its continue naming it
_ST_PZ_NEW lf3
_ST_PZ_C a a1 "LF3 a"
git worktree add -q -b fix "$TMP/lf3-wt" main 2>/dev/null
cd "$TMP/lf3-wt"
print a2 > a
GIT_EDIT_ACTOR=fixer _ST_RUN --commit --text "fixup! LF3 a" -- a
cd "$TMP/pz-lf3"
_ST_PZ_C a a3 "LF3 a3"
GIT_EDIT_ACTOR=lander _ST_RUN --land=fix
_ST_EQ "a fixup conflicting with the target pauses the landing" "$RC:$(git log -1 --format=%s)" "2:LF3 a3"
_ST_RESOLVE "$(_ST_PZ_WT)" a a4
GIT_EDIT_ACTOR=lander _ST_RUN --continue
_ST_EQ "its continue lands it" "$RC:$(git log -1 --format=%s):$(git show HEAD:a)" "0:fixup! LF3 a:a4"
_ST_EQ "naming it the lander's now" "$(_LF_NAMED)" "  $(git rev-parse --short=7 HEAD) fixup! LF3 a|"
git worktree remove --force "$TMP/lf3-wt"
# Fixups made outside git-edit, the first pushed – no `-s=auto`
# takes that one, so it goes unnamed, the rest past 12 counted
local -i LF_I
_ST_PZ_NEW lf4
_ST_PZ_C a a1 "LF4 a"
git switch -q -c fix
_ST_PZ_C p p1 "fixup! LF4 a"
git update-ref refs/remotes/o/fix HEAD
for LF_I in {1..13}; do _ST_PZ_C "f$LF_I" x "fixup! LF4 a"; done
git switch -q main
GIT_EDIT_ACTOR=lander _ST_RUN --land=fix
_ST_EQ "fourteen fixups land" "$RC:$(git rev-list --count HEAD)" "0:15"
_ST_OUT_HAS "the pushed one left out" "^13 landed fixup(s) pending as yours now, whoever made them"
_ST_EQ "naming the first unpushed first" "$(_LF_NAMED | cut -d'|' -f1)" "  $(git rev-parse --short=7 HEAD~12) fixup! LF4 a"
_ST_OUT_HAS "and past 12 as a count" "^  … and 1 more\$"
