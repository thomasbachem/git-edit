# An unborn branch has no pending fixups – its `git log` failing read as fixups unreadable, so
# `--status` named them so in red and a bare `-s=auto` refused:
# • A fresh repo's branch and an orphan one beside commits alike – `--status` names none,
#   `-s=auto` ends `ok` on none of the caller's, quiet on the `HEAD` it lacks
# • A branch whose commit git can't read still refuses, as 401 pins for a tree
_ST_SCENARIO "\e[1;96m[424] an unborn branch has no pending fixups\e[0m"
local UB_O
_ST_PZ_NEW ub
_ST_RUN --status
_ST_EQ "--status on an unborn branch ends ok" "$RC" "0"
_ST_OUT_HAS "under its own trailer" "^git-edit: ok – no operation in flight"
_ST_OUT_LACKS "naming no pending fixups" "Pending fixups"
_ST_RUN -s=auto
_ST_EQ "a bare -s=auto on an unborn branch ends ok" "$RC" "0"
_ST_OUT_HAS "on none of the caller's" "No pending fixups of yours on main"
_ST_OUT_LACKS "never as unreadable" "Could not read"
_ST_OUT_LACKS "quiet on the HEAD it lacks" "fatal:"
_ST_PZ_C a a1 "UB target"
_ST_PZ_C a a2 "fixup! UB target"
git switch -q --orphan ub-fresh
_ST_RUN --status
_ST_EQ "an orphan branch beside one with a fixup ends ok" "$RC" "0"
_ST_OUT_LACKS "naming none of the other branch's" "Pending fixups"
_ST_RUN -s=auto
_ST_EQ "a bare -s=auto there squashes nothing" "$RC:$(git log --format=%s main | tr '\n' '|')" "0:fixup! UB target|UB target|"
_ST_OUT_HAS "naming none pending on it" "No pending fixups of yours on ub-fresh"
# The tip's commit gone, as a broken clone leaves it – read as unreadable, never as unborn
git switch -q main
UB_O=$(git rev-parse HEAD)
mv "$(git rev-parse --git-path "objects/${UB_O:0:2}/${UB_O:2}")" "$TMP/ub-tip"
_ST_RUN --status
_ST_OUT_HAS "--status names a branch whose commit is gone unreadable" "Pending fixups on main: could not be read"
_ST_RUN -s=auto
_ST_EQ "a bare -s=auto refuses it" "$RC" "1"
_ST_OUT_HAS "naming the list it couldn't read" "Could not read the pending fixups on main"
mv "$TMP/ub-tip" "$(git rev-parse --git-path "objects/${UB_O:0:2}/${UB_O:2}")"
_ST_RUN -s=auto
_ST_EQ "with it back it squashes" "$RC:$(git log --format=%s | tr '\n' '|')" "0:UB target|"
cd "$TMP/repo"
