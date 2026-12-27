# A run or pause on a branch this checkout doesn't have out is another checkout's
# – the one thing telling apart a session's agents, whose shells share its label:
# • `--undo` leaves such a run, a person's too, naming it, its checkout
#   and the last run on the branch here with a command that takes it back
#   – nor names one elsewhere as the caller's past another label's run
# • `--continue`, `--skip` and `--abort` leave such a pause, for a labeled caller
#   – its own worktree, its branch's checkout and the one that started it take
#   it on, as does a person anywhere
# • `--status` says where it goes on, and a run needing the slot waits for it
_ST_SCENARIO "\e[1;96m[438] another checkout's run or pause is left alone\e[0m"
local EL_A=$TMP/el-a EL_B=$TMP/el-b EL_NONE=$TMP/el-none EL_BX EL_BY EL_C2 EL_WT EL_SF EL_HELD EL_CMD
local -i EL_I
# Runs `git edit <arg>...` in <dir> under <label>, into `OUT` and `RC`
_S438_IN () {
	# Args: <dir> <label> <arg>...
	local D=$1 L=$2
	shift 2
	OUT=$(cd "$D" && GIT_EDIT_NO_AUTO_OPEN=1 GIT_EDIT_ACTOR=$L "$SELF" "$@" </dev/null 2>&1)
	RC=$?
	_ST_TRAILER_LAST "$@"
}

_ST_PZ_NEW el
_ST_PZ_C f a "EL one" && _ST_PZ_C f b "EL two" && _ST_PZ_C f c "EL three"
EL_C2=$(git rev-parse HEAD~1) EL_SF=$PWD/.git/git-edit-state
git worktree add -q -b bx "$EL_A" 2>/dev/null
git worktree add -q -b by "$EL_B" 2>/dev/null
git worktree add -q --detach "$EL_NONE" 2>/dev/null
EL_A=${EL_A:A} EL_B=${EL_B:A}

# An agent's undo while another's run on its own branch is the last
print x > "$EL_A/x"
_S438_IN "$EL_A" el --commit --text "EL by A" -- x
print y > "$EL_B/y"
_S438_IN "$EL_B" el --commit --text "EL by B" -- y
EL_BX=$(git rev-parse bx) EL_BY=$(git rev-parse by)
_S438_IN "$EL_A" el --undo
_ST_EQ "an undo leaves another agent's run on its branch" "$RC:$(git rev-parse bx by | tr '\n' ' ')" "1:$EL_BX $EL_BY "
_ST_OUT_HAS "naming the run by its commit" "^The last run (commit ${EL_BY:0:7} \"EL by B\") moved by, not bx, the branch here – nothing was undone\$"
_ST_OUT_HAS "and the checkout to undo it in" "If that is the one you mean, undo it in by's checkout, $EL_B – and if another agent"
EL_CMD=$(sed -n 's/^ *\(git update-ref -m .* refs\/heads\/bx .*\)$/\1/p' <<<"$OUT")
eval "$EL_CMD"
_S438_IN "$EL_A" el --undo
_ST_OUT_HAS "one whose branch moved on since is sent to a rewrite" "^  Your own last run on bx (commit) no longer moves back by ref, the branch having moved on since"
_ST_EQ "the last run on the branch here goes back by the command it names" "$(git log -1 --format=%s bx):$(git log -1 --format=%s by)" "EL three:EL by B"
_S438_IN "$EL_A" el --status
_ST_OUT_HAS "--status names the branch the last run moved" "Last completed on by: commit ("
_ST_OUT_LACKS "offering no undo of it here" "Undo: git edit --undo"
_S438_IN "$EL_A" el-other --undo
_ST_OUT_HAS "to another label it is another caller's" "^The last operation (commit) is another caller's – refusing to take it back\$"
_ST_OUT_HAS "with what that one can take back" "No run of yours is on record to take back"
_S438_IN "$EL_NONE" el --undo
_ST_EQ "a detached checkout has no run of its own" "$RC:$(git rev-parse by)" "1:$EL_BY"
_ST_OUT_HAS "as it has no branch out" "moved by, while this checkout has no branch out"
_S438_IN . "" --undo
_ST_EQ "a person's undo leaves it too" "$RC:$(git rev-parse by)" "1:$EL_BY"
_ST_OUT_HAS "naming whose it is" "(commit ${EL_BY:0:7} \"EL by B\" by el) moved by, not main"
_S438_IN "$EL_B" "" --undo
_ST_EQ "but takes it back on its branch" "$RC:$(git log -1 --format=%s by)" "0:EL three"
# Another file, as committing one the undo took out would take that undo back
print z > "$EL_B/z"
_S438_IN "$EL_B" el --commit --text "EL by B again" -- z
EL_BY=$(git log -1 --format=%s by)
_S438_IN "$EL_A" el --undo --allow-other-actor
_ST_EQ "as --allow-other-actor does from anywhere" "$RC:$EL_BY:$(git log -1 --format=%s by)" "0:EL by B again:EL three"

# A reword on a detached HEAD, which no other mode takes
_S438_IN "$EL_NONE" el -M --text "EL on no branch" HEAD
_S438_IN . el --undo
_ST_EQ "an undo leaves a run on another checkout's detached HEAD" "$RC:$(git -C "$EL_NONE" log -1 --format=%s)" "1:EL on no branch"
_ST_OUT_HAS "naming it so" "^The last run (reword .*) moved a detached HEAD, not main, the branch here – nothing was undone\$"

# Another session's run on top of both agents'
print x > "$EL_A/x2"
_S438_IN "$EL_A" el --commit --text "EL by A too" -- x2
print y > "$EL_B/y2"
_S438_IN "$EL_B" el --commit --text "EL by B too" -- y2
print q > q
_S438_IN . el-other --commit --text "EL by another session" -- q
_S438_IN "$EL_A" el --undo
_ST_OUT_HAS "past another session's run, the caller's own on the branch here is named" "^  Your own last run on bx (commit) is still where it stands"
_ST_OUT_LACKS "never another agent's" "refs/heads/by"
_S438_IN "$EL_NONE" el --undo
_ST_OUT_HAS "as is a detached checkout's" "^  Your own last run on HEAD (reword .*) is still where it stands"
git -C "$EL_NONE" switch -q --detach main
for EL_CMD in . "$EL_NONE"; do
	_S438_IN "$EL_CMD" el --undo
	_ST_OUT_HAS "with none here, the branch of the last under the label" "No run of yours is on record to take back here – the last under your label moved by, so undo it where by is out"
	_ST_OUT_LACKS "no command for it" "git update-ref"
done

# An agent's pause met by another's resume and cancel
print x > "$EL_A/x"
_S438_IN "$EL_A" el --commit --text "EL by A again" -- x
_S438_IN "$EL_A" el "$EL_C2"
EL_HELD=$(<"$EL_SF") EL_WT=$(_ST_PZ_WT) EL_BX=$(git rev-parse bx)
_S438_IN "$EL_B" el --undo
_ST_EQ "an undo leaves a run whose branch holds a pause" "$RC:$(git rev-parse bx)" "1:$EL_BX"
_ST_OUT_LACKS "never told to end that pause" "--abort"
for EL_CMD in --continue --skip --abort; do
	_S438_IN "$EL_B" el $EL_CMD
	_ST_EQ "$EL_CMD leaves another agent's pause" "$RC:$([ "$(<"$EL_SF")" = "$EL_HELD" ] && print held)" "1:held"
	_ST_OUT_HAS "refusing to ${EL_CMD#--} it" "^The paused edit ${EL_C2:0:7} is on bx, not by, the branch here – refusing to ${EL_CMD#--} it\$"
done
_ST_OUT_HAS "naming where it goes on" "run this in its worktree, $EL_WT, or in bx's checkout, $EL_A – and if"
_S438_IN "$EL_NONE" el --abort
_ST_EQ "as does a detached checkout's" "$RC:$([ -f "$EL_SF" ] && print held)" "1:held"
_S438_IN "$EL_B" el --status
_ST_OUT_HAS "--status ends on where it goes on" "^git-edit: paused – edit ${EL_C2:0:7} is another checkout's, under your label: resume or cancel it from $EL_A if you paused it"
_ST_OUT_LACKS "no step to take here" "Authoring phase"
_S438_IN "$EL_A" el --status
_ST_OUT_HAS "while its own checkout reads the step" "^git-edit: paused – edit ${EL_C2:0:7} in $EL_WT; then 'git edit --continue'"

# A run needing the slot leaves that pause to its agent, waiting for it where it may
_S438_IN "$EL_B" el --wait=0 "$EL_C2"
_ST_OUT_HAS "a run needing the slot leaves it too" "^Another git-edit operation is in flight on bx, paused for its resolution – another checkout's\$"
_ST_OUT_LACKS "never told to abort it" "git edit --abort"
( cd "$EL_B" && GIT_EDIT_NO_AUTO_OPEN=1 GIT_EDIT_ACTOR=el "$SELF" --wait=60 "$EL_C2" </dev/null >"$TMP/el.out" 2>&1; print -r -- $? >"$TMP/el.rc" ) &
EL_I=0; until grep -q '^Waiting up to' "$TMP/el.out" 2>/dev/null || [ -s "$TMP/el.rc" ] || (( ++EL_I > 600 )); do sleep 0.1; done
_S438_IN "$EL_WT" el --abort
_ST_EQ "its own worktree cancels it" "$RC:$(git rev-parse bx)" "0:$EL_BX"
wait
OUT=$(<"$TMP/el.out")
_ST_OUT_HAS "which a run waits for" "^Waiting up to 60s for another checkout's paused edit ${EL_C2:0:7} on bx "
_ST_EQ "going ahead once it clears" "$(<"$TMP/el.rc"):$(sed -n 's/^branch=//p' "$EL_SF")" "2:refs/heads/by"
_S438_IN . "" --abort
_ST_EQ "a person cancels one from anywhere" "$RC:$([ -f "$EL_SF" ] && print held)" "0:"

# The checkout that started a pause keeps it on another branch, for its own runs too,
# which ask from a worktree of their own as they stop
_S438_IN "$EL_A" el "$EL_C2"
git -C "$EL_A" switch -q -c bz
_S438_IN "$EL_A" el --wait=5 -d -y "$EL_C2"
_ST_OUT_HAS "a pause stays its checkout's own past a switch" "^Your own edit ${EL_C2:0:7} is in flight on bx"
_ST_OUT_LACKS "never waited for" "Waiting up to"
_S438_IN "$EL_A" el --abort
_ST_EQ "which cancels it" "$RC:$([ -f "$EL_SF" ] && print held)" "0:"

# A run on a branch gone since
print w > "$EL_B/w"
_S438_IN "$EL_B" el --commit --text "EL by B last" -- w
git -C "$EL_B" switch -q --detach && git branch -qD by
_S438_IN "$EL_A" el --undo
_ST_OUT_HAS "a run on a branch gone since is told so" "by is gone since, so nothing takes that one back\."
cd "$TMP/pz-el"
git worktree remove --force "$EL_A"; git worktree remove --force "$EL_B"; git worktree remove --force "$EL_NONE"
