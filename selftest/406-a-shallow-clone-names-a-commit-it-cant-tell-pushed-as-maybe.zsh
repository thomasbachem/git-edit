# Where a shallow clone's boundary hides whether a remote holds a commit, every refusal says it
# may already be pushed, naming the boundary and the deepening – "pushed" kept where it is known:
# • An `--exec` result taking one off, an auto fold blaming one by its lines or by its path
# • A resume landing over one, the clone gone blind while it paused, and an undo taking one off
# • A replant leaving one out below its base, a stale SHA rebuilt as one, a fixup's squash into one
# • A land replaying such commits counting them as maybe pushed, never as none pushed
# • The parent of a boundary a remote-tracking ref holds stays pushed outright
_ST_SCENARIO "\e[1;96m[406] a shallow clone names a commit it can't tell pushed as maybe\e[0m"
local SM_U3 SM_L1 SM_TIP SM_WT SM_END SM_M SM_FEAT
_ST_PZ_NEW sm-up
_ST_PZ_C f1 1 "SM U1"
_ST_PZ_C f2 2 "SM U2"
_ST_PZ_C f3 3 "SM U3"
cd "$TMP" && rm -rf pz-sm && git clone -q --depth=2 "file://$TMP/pz-sm-up" pz-sm 2>/dev/null && cd pz-sm || return
git config user.email p@x.invalid && git config user.name P
SM_U3=$(git rev-parse HEAD)
_ST_PZ_C l1 l1 "SM L1"
SM_L1=$(git rev-parse HEAD)
_ST_PZ_C l2 l2 "SM L2"
SM_TIP=$(git rev-parse HEAD)
# Upstream one on, fetched at depth 1 – U3 the parent of origin/main's boundary, pushed for sure
git -C "$TMP/pz-sm-up" commit -q --allow-empty -m "SM U4"
git fetch -q --depth=1 origin
_ST_RUN --exec -- env 'GIT_SEQUENCE_EDITOR=sed -i.bak 1s/^pick/reword/' 'GIT_EDITOR=sed -i.bak 1s/^SM.U3$/SM-U3-exec/' git rebase -qi HEAD~3
_ST_EQ "an exec taking the boundary's parent off refuses" "$RC:$(git rev-parse HEAD)" "1:$SM_TIP"
_ST_OUT_HAS "as pushed, known" "^git-edit: error – Command rewrote pushed history – it takes ${SM_U3:0:7} off main (on: origin/main) – not applied\$"
_ST_OUT_LACKS "never as maybe" 'may already be pushed'

# A pause over L1, then two more upstream fetched at depth 1 – the boundary's parent never arrives
_ST_RUN "$SM_L1"
_ST_EQ "an edit of L1 pauses" "$RC" "2"
SM_WT=$(_ST_PZ_WT)
print -r -- l1x > "${SM_WT:-$ST_NO_WT}/l1" && git -C "${SM_WT:-$ST_NO_WT}" add l1
git -C "$TMP/pz-sm-up" commit -q --allow-empty -m "SM U5"
git -C "$TMP/pz-sm-up" commit -q --allow-empty -m "SM U6"
git fetch -q --depth=1 origin
SM_END=$(git rev-parse --short=7 origin/main)
_ST_EQ "the boundary's parent is missing" "$(git cat-file -e "$(git cat-file -p origin/main | sed -n 's/^parent //p')" 2>/dev/null || echo missing)" "missing"
_ST_RUN --continue
_ST_EQ "its resume refuses" "$RC:$(git rev-parse HEAD)" "1:$SM_TIP"
_ST_OUT_HAS "naming the commit as maybe pushed, and the boundary" "^git-edit: error – Landing it takes [0-9a-f]\{7\} off main, which may already be pushed (on: origin/main) – this shallow clone's history of origin/main ends at $SM_END, hiding whether it holds [0-9a-f]\{7\} – nothing was applied\$"
_ST_OUT_HAS "and the deepening" 'git fetch --deepen=<n>, or git fetch --unshallow – then continue'
_ST_RUN --abort
_ST_EQ "aborted" "$RC:$(git rev-parse HEAD)" "0:$SM_TIP"

_ST_RUN --exec -- git commit -q --amend -m "SM L2 exec"
_ST_EQ "an exec taking L2 off refuses" "$RC:$(git rev-parse HEAD)" "1:$SM_TIP"
_ST_OUT_HAS "as maybe pushed" "^git-edit: error – Command rewrote history that may already be pushed – it takes ${SM_TIP:0:7} off main (on: origin/main) – this shallow clone's history of origin/main ends at $SM_END, hiding whether it holds ${SM_TIP:0:7} – not applied\$"
_ST_OUT_HAS "naming the deepening" 'deepen the clone to tell – git fetch --deepen=<n>, or git fetch --unshallow – or pass --allow-pushed'

print -r -- l1y > l1 && git add l1
_ST_RUN --amend-into=auto
_ST_EQ "an auto fold blaming L1's lines refuses" "$RC:$(git rev-parse HEAD)" "1:$SM_TIP"
_ST_OUT_HAS "as maybe pushed" "^git-edit: error – Cannot auto-target: the staged lines were last touched by ${SM_L1:0:7}, which may already be pushed (on: origin/main) – this shallow clone's history of origin/main ends at $SM_END"
git reset -q --hard "$SM_TIP"
print -r -- more >> l1 && git add l1
_ST_RUN --amend-into=auto
_ST_EQ "one blaming its path refuses" "$RC:$(git rev-parse HEAD)" "1:$SM_TIP"
_ST_OUT_HAS "as maybe pushed" "^git-edit: error – Cannot auto-target: 'l1' was last touched by ${SM_L1:0:7}, which may already be pushed (on: origin/main)"
git reset -q --hard "$SM_TIP"

_ST_RUN --allow-pushed -M --text "SM L2 allowed" "$SM_TIP"
_ST_EQ "a reword allowed lands" "$RC:$(git log -1 --format=%s)" "0:SM L2 allowed"
_ST_RUN --undo
_ST_EQ "its undo refuses" "$RC:$(git log -1 --format=%s)" "1:SM L2 allowed"
_ST_OUT_HAS "taking the reword off as maybe pushed" "^git-edit: error – Undoing it takes $(git rev-parse --short=7 HEAD) off main, which may already be pushed (on: origin/main) – this shallow clone's history of origin/main ends at $SM_END"
_ST_RUN --undo --allow-pushed
_ST_EQ "allowed, it undoes" "$RC:$(git rev-parse HEAD)" "0:$SM_TIP"

# A fixup of L1 – `-s=auto` reads L1 unpushed by git's walk, its fold's guard naming the doubt
print -r -- l1z > l1 && git commit -qam "fixup! SM L1"
_ST_RUN -s=auto
_ST_EQ "a squash of a fixup into L1 refuses" "$RC:$(git log -1 --format=%s)" "1:fixup! SM L1"
_ST_OUT_HAS "its target as maybe pushed" "may already be pushed (on: origin/main)"
git reset -q --hard "$SM_TIP"

# A land replaying a branch off L1 copies a commit a remote may hold
git switch -q -c side "$SM_L1" && _ST_PZ_C s1 s1 "SM S1" && git switch -q main
_ST_RUN --land=side --dry-run
_ST_EQ "a land's dry run lands nothing" "$RC:$(git rev-parse HEAD)" "0:$SM_TIP"
_ST_OUT_HAS "counting the copy as maybe pushed" "^1 of them may already be pushed (on: origin/main) – this shallow clone's history of origin/main ends at $SM_END, hiding whether it holds $(git rev-parse --short=7 side) – the replay lands copies under new SHAs, any pushed staying as they are\.\$"

# A replant above a merge of L2 leaves its side out, below the --base it starts above
git switch -q -c feat origin/main && _ST_PZ_C g1 g1 "SM G1" && git branch up
git merge -q --allow-unrelated-histories --no-edit -m "SM M" "$SM_TIP" && SM_M=$(git rev-parse HEAD)
_ST_PZ_C g2 g2 "SM G2"
SM_FEAT=$(git rev-parse HEAD)
_ST_RUN --onto=up --base="$SM_M"
_ST_EQ "a replant leaving out what may be pushed refuses" "$RC:$(git rev-parse HEAD)" "1:$SM_FEAT"
_ST_OUT_HAS "naming it as maybe pushed, below the fork" "^git-edit: error – Commit [0-9a-f]\{7\} may already be pushed (on: origin/main) – this shallow clone's history of origin/main ends at $SM_END, hiding whether it holds [0-9a-f]\{7\} – it lies below ${SM_M:0:7}, the fork the replant starts above, which up doesn't hold, so it leaves feat\$"
_ST_OUT_HAS "and the deepening" 'git fetch --deepen=<n>, or git fetch --unshallow – or pass --allow-pushed'
git switch -q main

# A stale SHA whose rebuild may be pushed is named, never resolved to it
_ST_RUN --allow-pushed -M --text "SM L1 allowed" "$SM_L1"
_ST_EQ "a reword of L1 allowed lands" "$RC:$(git log -1 --format=%s HEAD~1)" "0:SM L1 allowed"
_ST_RUN --allow-pushed -M --text "SM L2 again" "$SM_TIP"
_ST_EQ "naming L2's old SHA refuses" "$RC:$(git log -1 --format=%s HEAD~1)" "1:SM L1 allowed"
_ST_OUT_HAS "its rebuild named as maybe pushed" "rewritten as $(git rev-parse --short=12 HEAD), which may already be pushed (on: origin/main) – this shallow clone's history of origin/main ends at $SM_END, hiding whether it holds $(git rev-parse --short=7 HEAD)\$"
cd "$TMP/repo"
