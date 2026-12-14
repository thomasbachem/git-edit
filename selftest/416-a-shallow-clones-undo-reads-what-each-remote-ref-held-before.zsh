# An undo in a shallow clone reads each remote-tracking ref's reflog at the run's time, as a full
# clone's does:
# • Upstream commits an `--onto` brought in, which origin/main held before the run, go back freely
# • One a ref gained since the run refuses as pushed since – one only a boundary hides a ref
#   holding stays one that may already be pushed (406)
_ST_SCENARIO "\e[1;96m[416] a shallow clone's undo reads what each remote ref held before the run\e[0m"
local UH_L1 UH_TIP UH_I
zmodload zsh/datetime
_ST_PZ_NEW uh-up
for UH_I in 1 2 3 4 5; do _ST_PZ_C u$UH_I $UH_I "UH U$UH_I"; done
cd "$TMP" && rm -rf pz-uh && git clone -q --depth=2 "file://$TMP/pz-uh-up" pz-uh 2>/dev/null && cd pz-uh || return
git config user.email p@x.invalid && git config user.name P
git switch -q -c feature && _ST_PZ_C l1 l1 "UH L1"
UH_L1=$(git rev-parse HEAD)
git -C "$TMP/pz-uh-up" commit -q --allow-empty -m "UH U6"
git fetch -q origin
# A side branch at U6 on origin too, tracked – a single-branch clone tracks main alone
git config --add remote.origin.fetch '+refs/heads/side:refs/remotes/origin/side'
git push -q origin origin/main:refs/heads/side 2>/dev/null
_ST_RUN --onto=origin/main
_ST_EQ "a shallow clone replants onto the upstream's new commit" "$RC:$(git log --format=%s -2 | tr '\n' '|')" "0:UH L1|UH U6|"
_ST_RUN --undo
_ST_EQ "and undoes it, taking off what origin/main held before" "$RC:$(git rev-parse HEAD)" "0:$UH_L1"
_ST_OUT_LACKS "naming nothing pushed" 'pushed'

_ST_RUN --onto=origin/main
UH_TIP=$(git rev-parse HEAD)
GIT_COMMITTER_DATE="@$(( EPOCHSECONDS + 5 )) +0000" git push -q origin feature:side 2>/dev/null
_ST_RUN --undo
_ST_EQ "a replant pushed since refuses its undo" "$RC:$(git rev-parse HEAD)" "1:$UH_TIP"
_ST_OUT_HAS "as pushed since that run" "^git-edit: error – Undoing it takes ${UH_TIP:0:7} off feature, pushed since that run (on: origin/side) – nothing was undone\$"
cd "$TMP/repo"
