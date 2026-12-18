# The index lock of a run killed before its move, which owes no re-sync, goes at the next run:
# • `--status` breaks it, saying so, a plain `git add` working again
# • As does a run that never takes the index lock itself, `--land --dry-run` here
# • A live holder's lock stays, as does one naming no holder
# • Only the checkout the run is in – a linked worktree's run leaves the main one's
_ST_SCENARIO "\e[1;96m[431] a dead run's index lock owing nothing is broken\e[0m"
local DL_DEAD DL_LIVE DL_WT
# A pid gone by the time the lock names it
sh -c 'exit 0' &
DL_DEAD=$!
wait $DL_DEAD
_ST_PZ_NEW dl
_ST_PZ_C f f1 "DL base"
print -r -- "$DL_DEAD -" > .git/index.lock
_ST_RUN --status
_ST_EQ "--status breaks a dead run's lock" "$RC:$([ -e .git/index.lock ] && echo held)" "0:"
_ST_OUT_HAS "saying so" "^Broke the index lock a killed run left in this checkout\.\$"
print -r -- f2 > f
git add f
_ST_EQ "a plain git add working again" "$?:$(git diff --cached --name-only)" "0:f"
git reset -q
# A run that never takes the lock itself breaks it too
git branch side && git switch -q side && _ST_PZ_C g g1 "DL side" && git switch -q main
print -r -- "$DL_DEAD -" > .git/index.lock
_ST_RUN --land=side --dry-run
_ST_EQ "so does a dry run" "$RC:$([ -e .git/index.lock ] && echo held)" "0:"
_ST_OUT_HAS "saying so too" "^Broke the index lock a killed run left in this checkout\.\$"
_ST_OUT_HAS "landing nothing" "^Dry run – would fast-forward main to "
# A live holder's stays – pid 1 here – as does one naming none, however old
_PID_START 1
DL_LIVE="1 ${REPLY:--}"
print -r -- "$DL_LIVE" > .git/index.lock
_ST_RUN --status
_ST_EQ "a live holder's lock stays" "$RC:$(cat .git/index.lock)" "0:$DL_LIVE"
_ST_OUT_LACKS "unbroken" "Broke the index lock"
: > .git/index.lock
touch -t 200001010000 .git/index.lock
_ST_RUN --status
_ST_EQ "as does an unmarked one" "$RC:$([ -e .git/index.lock ] && echo held)" "0:held"
_ST_OUT_HAS "its run reported all the same" "^git-edit: ok"
# A linked worktree's run breaks its own checkout's lock alone
git worktree add -q -b wt "$TMP/dl-wt" main 2>/dev/null
DL_WT=$(git -C "$TMP/dl-wt" rev-parse --path-format=absolute --git-path index)
print -r -- "$DL_DEAD -" > "$DL_WT.lock"
print -r -- "$DL_DEAD -" > .git/index.lock
cd "$TMP/dl-wt"
_ST_RUN --status
cd "$TMP/pz-dl"
_ST_EQ "a linked worktree's run breaks its own checkout's" "$RC:$([ -e "$DL_WT.lock" ] && echo held)" "0:"
_ST_EQ "leaving the main worktree's" "$(cat .git/index.lock)" "$DL_DEAD -"
rm -f .git/index.lock
git worktree remove --force "$TMP/dl-wt"
