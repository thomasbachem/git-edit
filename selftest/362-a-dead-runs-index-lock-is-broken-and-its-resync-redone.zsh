# The index lock a run takes is its own, so a run killed holding it leaves nothing to clear by hand:
# • A landing SIGKILLed mid re-sync leaves a lock naming it, which the next run breaks, re-syncing
#   what the dead run owed – a later landing's sync breaks one too
# • A lock naming a live holder, or naming none – git's, another tool's – stays however old, and
#   the re-sync it keeps from running stays owed until it is free, never marked done
_ST_SCENARIO "\e[1;96m[362] a dead run's index lock is broken and its re-sync redone\e[0m"
local KL_P KL_BASE KL_MARK KL_DEAD KL_LIVE
local -i KL_I

# A whole-file commit SIGKILLed at its first git call while the index lock is held for its sync – a
# peer's lock held past the wait as it moved, let go of once it journaled, so its re-sync is owed
_ST_PZ_NEW kl
print -r -- a > f1 && print -r -- b > f2 && git add -A && git commit -qm "KL base"
KL_BASE=$(git rev-parse HEAD)
print -r -- landed >> f2
mkdir -p "$TMP/kl-bin"
{
	print -r -- '#!/bin/sh'
	print -r -- "if [ -e ${(q)TMP}/kl-peer ] && [ -s ${(q)PWD}/.git/git-edit-journal ]; then"
	print -r -- "	rm -f ${(q)TMP}/kl-peer ${(q)PWD}/.git/index.lock; : > ${(q)TMP}/kl-arm"
	print -r -- "elif [ -e ${(q)TMP}/kl-arm ] && [ -e ${(q)PWD}/.git/index.lock ]; then"
	print -r -- "	rm -f ${(q)TMP}/kl-arm; : > ${(q)TMP}/kl-in; ${(q)TMP}/st-hold ${(q)TMP}/kl-go; exit 1"
	print -r -- 'fi'
	print -r -- "exec ${(q)commands[git]} \"\$@\""
} > "$TMP/kl-bin/git"
chmod +x "$TMP/kl-bin/git"
: > "$TMP/kl-peer"
: > .git/index.lock
PATH="$TMP/kl-bin:$PATH" GIT_EDIT_ACTOR=A GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" --commit --text "KL f2" -- f2 </dev/null >/dev/null 2>&1 &
KL_P=$!
KL_I=0; until [ -e "$TMP/kl-in" ] || ! kill -0 $KL_P 2>/dev/null || (( ++KL_I > 1200 )); do sleep 0.1; done
kill -9 $KL_P
wait $KL_P
: > "$TMP/kl-go"
KL_MARK=$(cat .git/index.lock 2>/dev/null)
_ST_EQ "a run killed holding the index lock leaves it naming that run, its move made, f2 staged as before it" \
	"$([[ "$KL_MARK" == "$KL_P "?* ]] && echo named):$([ "$(git rev-parse HEAD)" != "$KL_BASE" ] && echo moved):$(git diff --cached --name-only)" "named:moved:f2"

# A live holder's lock stays – pid 1 here – the re-sync owed still
_PID_START 1
KL_LIVE="1 ${REPLY:--}"
print -r -- "$KL_LIVE" > .git/index.lock
_ST_RUN --status
_ST_OUT_HAS "a live holder's lock keeps the re-sync from running" 'stopped before re-syncing the index: .* index locked, so still staged as before it: f2'
_ST_EQ "its lock left in place, f2 staged as before" "$RC:$(cat .git/index.lock):$(git diff --cached --name-only)" "0:$KL_LIVE:f2"
# As does one naming no holder, however old
: > .git/index.lock
touch -t 200001010000 .git/index.lock
_ST_RUN --status
_ST_OUT_HAS "an unmarked lock, however old, keeps it from running too" 'index locked, so still staged as before it: f2'
_ST_EQ "that lock left in place, f2 staged as before" "$RC:$([ -e .git/index.lock ] && echo held):$(git diff --cached --name-only)" "0:held:f2"

# The dead run's lock back, the next run breaks it and re-syncs
print -r -- "$KL_MARK" > .git/index.lock
_ST_RUN --status
_ST_OUT_HAS "the dead run's lock is broken and its re-sync redone" \
	"stopped before re-syncing the index: commit by A (${KL_BASE:0:7} → .*) – index entries re-synced to it: f2\$"
_ST_EQ "the lock gone, nothing staged" "$RC:$([ -e .git/index.lock ] && echo held):$(git diff --cached --name-only)" "0::"
_ST_RUN --status
_ST_OUT_LACKS "a second --status re-syncs nothing more" 'stopped before re-syncing'
print -r -- peer > peer && git add peer && git commit -qm "KL peer"
_ST_EQ "so a peer's plain commit takes nothing back" "$(git diff-tree --no-commit-id --name-only -r HEAD):$(git show HEAD:f2 | tail -1)" "peer:landed"

# A landing meeting a dead run's lock breaks it for its own sync
sh -c 'exit 0' &
KL_DEAD=$!
wait $KL_DEAD
print -r -- "$KL_DEAD -" > .git/index.lock
print -r -- a2 >> f1
_ST_RUN --commit --text "KL f1" -- f1
_ST_EQ "a landing breaks a dead run's lock, lands, nothing staged" \
	"$RC:$([ -e .git/index.lock ] && echo held):$(git show HEAD:f1 | tail -1):$(git diff --cached --name-only)" "0::a2:"
_ST_OUT_LACKS "never naming the index as locked" 'locked'
cd "$TMP/repo"
