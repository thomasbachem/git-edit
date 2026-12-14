# A boundary whose parents a shallow clone lacks hides only what can lie below those parents:
# • In a depth-1 clone of every branch, a local commit whose own history lacks the same parents
#   lies above them, so it rewords, as in a clone of one branch
# • One that history lacks no parent of, a branch's boundary moved on past it, may be pushed
_ST_SCENARIO "\e[1;96m[417] a depth-1 clone of every branch rules out what its boundaries share\e[0m"
local SB_TIP
_ST_PZ_NEW sb-up
_ST_PZ_C f1 1 "SB U1" && _ST_PZ_C f2 2 "SB U2"
git switch -q -c other && _ST_PZ_C o o "SB O1" && git switch -q main && _ST_PZ_C f3 3 "SB U3"
cd "$TMP" && rm -rf pz-sb && git clone -q --depth=1 --no-single-branch "file://$TMP/pz-sb-up" pz-sb 2>/dev/null && cd pz-sb || return
git config user.email p@x.invalid && git config user.name P
_ST_PZ_C l1 l1 "SB L1" && _ST_PZ_C l2 l2 "SB L2"
_ST_EQ "both tips are boundaries lacking U2" "$(wc -l < .git/shallow | tr -d ' ')" "2"
_ST_RUN -M --text "SB L1 reworded" HEAD~1
_ST_EQ "a local commit on main rewords" "$RC:$(git log -1 --format=%s HEAD~1)" "0:SB L1 reworded"
_ST_OUT_LACKS "naming nothing pushed" 'pushed'

# Upstream other two on, fetched at depth 1 – its boundary lacks O2, which nothing below L1 names
git -C "$TMP/pz-sb-up" switch -q other
git -C "$TMP/pz-sb-up" commit -q --allow-empty -m "SB O2"
git -C "$TMP/pz-sb-up" commit -q --allow-empty -m "SB O3"
git fetch -q --depth=1 origin
SB_TIP=$(git rev-parse HEAD)
_ST_RUN -M --text "SB L1 again" HEAD~1
_ST_EQ "a boundary lacking a parent L1's history doesn't refuses" "$RC:$(git rev-parse HEAD)" "1:$SB_TIP"
_ST_OUT_HAS "as maybe pushed, naming it" "may already be pushed (on: origin/other) – this shallow clone's history of origin/other ends at $(git rev-parse --short=7 origin/other)"
cd "$TMP/repo"
