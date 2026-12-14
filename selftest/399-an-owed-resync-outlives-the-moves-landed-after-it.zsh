# A re-sync a killed run owes outlives the landings made after it, so none drops it for good:
# • A landing while a peer's index lock still keeps it from running carries it in its own mark, and
#   the next run to find the lock free re-syncs it – a peer's plain commit then takes nothing back
# • Once re-synced it is done – a revert staged by hand later is never touched
# • A mark carrying none stays one line, a landing on top of a finished one carrying nothing
_ST_SCENARIO "\e[1;96m[399] an owed re-sync outlives the moves landed after it\e[0m"
local OW_P OW_BASE OW_MARK OW_F2
local -i OW_I

# A whole-file commit SIGKILLed holding the index lock for its re-sync, as 362 kills it
_ST_PZ_NEW ow
print -r -- a > f1 && print -r -- b > f2 && git add -A && git commit -qm "OW base"
OW_BASE=$(git rev-parse HEAD)
_ST_RUN -M --text "OW base reworded" HEAD
_ST_EQ "a landing with nothing owed leaves a one-line mark, marked done" \
	"$(wc -l < .git/git-edit-resynced | tr -d ' '):$(awk '{ print NF }' .git/git-edit-resynced)" "1:3"
OW_BASE=$(git rev-parse HEAD)
print -r -- landed >> f2
mkdir -p "$TMP/ow-bin"
{
	print -r -- '#!/bin/sh'
	print -r -- "if [ -e ${(q)TMP}/ow-peer ] && [ \"\$(wc -l < ${(q)PWD}/.git/git-edit-journal)\" -gt 1 ]; then"
	print -r -- "	rm -f ${(q)TMP}/ow-peer ${(q)PWD}/.git/index.lock; : > ${(q)TMP}/ow-arm"
	print -r -- "elif [ -e ${(q)TMP}/ow-arm ] && [ -e ${(q)PWD}/.git/index.lock ]; then"
	print -r -- "	rm -f ${(q)TMP}/ow-arm; : > ${(q)TMP}/ow-in; ${(q)TMP}/st-hold ${(q)TMP}/ow-go; exit 1"
	print -r -- 'fi'
	print -r -- "exec ${(q)commands[git]} \"\$@\""
} > "$TMP/ow-bin/git"
chmod +x "$TMP/ow-bin/git"
: > "$TMP/ow-peer"
: > .git/index.lock
PATH="$TMP/ow-bin:$PATH" GIT_EDIT_ACTOR=A GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" --commit --text "OW f2" -- f2 </dev/null >/dev/null 2>&1 &
OW_P=$!
OW_I=0; until [ -e "$TMP/ow-in" ] || ! kill -0 $OW_P 2>/dev/null || (( ++OW_I > 1200 )); do sleep 0.1; done
kill -9 $OW_P
wait $OW_P
: > "$TMP/ow-go"
_ST_EQ "a run killed past its move leaves f2 staged as before it, its re-sync owed" \
	"$([ "$(git rev-parse HEAD)" != "$OW_BASE" ] && echo moved):$(git diff --cached --name-only):$(awk 'NR == 1 { print (NF > 3) }' .git/git-edit-resynced)" "moved:f2:1"

# A peer's lock, naming no holder, held across the next landing – a reword on top
: > .git/index.lock
_ST_RUN -M --text "OW f2 reworded" HEAD
_ST_EQ "a landing while the lock keeps the owed re-sync from running lands, f2 staged as before" \
	"$RC:$(git log -1 --format=%s):$(git diff --cached --name-only)" "0:OW f2 reworded:f2"
_ST_OUT_HAS "naming it still owed" 'stopped before re-syncing the index: .* index locked, so still staged as before it: f2'
_ST_EQ "its mark carries the owed one after its own" \
	"$(wc -l < .git/git-edit-resynced | tr -d ' '):$(awk 'NR == 2 { print $2 }' .git/git-edit-resynced)" "2:$OW_BASE"

_ST_RUN --status
_ST_OUT_HAS "a run while it is still locked names it owed" 'stopped before re-syncing the index: commit by A .* index locked, so still staged as before it: f2'
_ST_EQ "and carries it still" "$RC:$(git diff --cached --name-only):$(wc -l < .git/git-edit-resynced | tr -d ' ')" "0:f2:2"

# Once the lock is free, the next run re-syncs it
rm -f .git/index.lock
_ST_RUN --status
_ST_OUT_HAS "the next run re-syncs it once the lock is free" \
	"stopped before re-syncing the index: commit by A (${OW_BASE:0:7} → .*) – index entries re-synced to it: f2\$"
_ST_EQ "nothing staged, the mark back to one line" \
	"$RC:$(git diff --cached --name-only):$(wc -l < .git/git-edit-resynced | tr -d ' ')" "0::1"
_ST_RUN --status
_ST_OUT_LACKS "a second --status re-syncs nothing more" 'stopped before re-syncing'
print -r -- peer > peer && git add peer && git commit -qm "OW peer"
_ST_EQ "so a peer's plain commit takes nothing back" "$(git diff-tree --no-commit-id --name-only -r HEAD):$(git show HEAD:f2 | tail -1)" "peer:landed"

# A revert staged by hand once it is done is never touched, a landing on top carrying nothing
OW_F2=$(git rev-parse "$OW_BASE:f2")
git update-index --cacheinfo "100644,$OW_F2,f2"
_ST_RUN -M --text "OW peer reworded" HEAD
_ST_RUN --status
_ST_EQ "a revert staged by hand after it is done stays staged" \
	"$RC:$(git diff --cached --name-only):$(wc -l < .git/git-edit-resynced | tr -d ' ')" "0:f2:1"
_ST_OUT_LACKS "never named as owed" 'stopped before re-syncing'
cd "$TMP/repo"
