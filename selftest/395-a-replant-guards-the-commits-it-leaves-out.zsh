# A replant guards every commit it takes off the branch, not only the span it replays:
# • Those below a `--base` the upstream lacks, a merged side branch's say, refuse where pushed
# • So does a branch with none of its own moved onto an upstream that rewrote what it held
# • A resume tells a commit pushed already as it paused from one pushed while it waited
# • A land with `--base` only adds to its target, so the same commits below it refuse nothing
_ST_SCENARIO "\e[1;96m[395] a replant guards the commits it leaves out, a resume names when they were pushed\e[0m"
local RB_I RB_PRE RB_WT RB_S RB_X
# Builds feat – F1, side's S1 merged in, F2 – with main gaining M1, which F2 conflicts with
_RB_REPO () {
	_ST_PZ_NEW rb$1
	git init -q --bare "$TMP/rb$1.git" && git remote add origin "$TMP/rb$1.git"
	_ST_PZ_C base.txt base "RB base" && git push -q origin main
	git switch -q -c feat && _ST_PZ_C f.txt f "RB F1"
	git switch -q -c side main && _ST_PZ_C s.txt s "RB S1"
	git switch -q feat && git merge -q --no-ff side -m "RB M" && _ST_PZ_C c.txt feat "RB F2"
	git switch -q main && _ST_PZ_C c.txt main "RB M1" && git push -q origin main
	git switch -q feat
	RB_PRE=$(git rev-parse HEAD) RB_S=$(git rev-parse side)
}

# S1 pushed before the run, below the `--base` the replant starts above
_RB_REPO 1
git push -q origin side
_ST_RUN --onto=main --base="$(git rev-parse HEAD~1)"
_ST_EQ "a replant leaving out a pushed commit below its base refuses" "$RC:$(git rev-parse HEAD)" "1:$RB_PRE"
_ST_OUT_HAS "naming it as below the fork" "Commit ${RB_S:0:7} is already pushed (on: origin/side) – it lies below"
_ST_OUT_HAS "and what the unpublished feat would lose" "Taking it off drops published work from feat"
_ST_RUN --onto=main --base="$(git rev-parse HEAD~1)" --allow-pushed
_ST_EQ "and pauses on its conflict once allowed" "$RC" "2"
RB_WT=$(_ST_PZ_WT)
print -r -- feat > "${RB_WT:-$ST_NO_WT}/c.txt" && git -C "${RB_WT:-$ST_NO_WT}" add c.txt
_ST_RUN --continue
_ST_EQ "its resume landing under the consent the run took" "$RC:$(git log --format=%s | tr '\n' '|')" "0:RB F2|RB M1|RB base|"

# S1 pushed by a hook mid-run, after the guard read it unpushed and before the pause
_RB_REPO 2
mkdir -p .git/hooks && printf '#!/bin/sh\ngit push -q origin side >/dev/null 2>&1\nexit 0\n' > .git/hooks/pre-rebase && chmod +x .git/hooks/pre-rebase
_ST_RUN --onto=main --base="$(git rev-parse HEAD~1)"
_ST_EQ "a replant whose hook pushes a commit it leaves out pauses" "$RC:$(git rev-parse -q --verify refs/remotes/origin/side)" "2:$RB_S"
rm -f .git/hooks/pre-rebase
RB_WT=$(_ST_PZ_WT)
print -r -- feat > "${RB_WT:-$ST_NO_WT}/c.txt" && git -C "${RB_WT:-$ST_NO_WT}" add c.txt
_ST_RUN --continue
_ST_EQ "its resume refuses" "$RC:$(git rev-parse HEAD)" "1:$RB_PRE"
_ST_OUT_HAS "saying it was pushed as it paused, not while it waited" "Landing it takes ${RB_S:0:7} off feat, pushed already as this paused (on: origin/side)"
_ST_OUT_HAS "and what the unpublished feat would lose, as its start says" "Taking it off drops published work from feat – continue with --allow-pushed"
_ST_RUN --abort

# A land of feat with the same base adds to main alone – S1 pushed below it refuses nothing
_RB_REPO 3
git push -q origin side
git switch -q main
RB_PRE=$(git rev-parse HEAD)
_ST_RUN --land=feat --base="$(git rev-parse feat~1)"
_ST_EQ "a land with a base above a pushed commit pauses on its conflict alone" "$RC" "2"
RB_WT=$(_ST_PZ_WT)
print -r -- feat > "${RB_WT:-$ST_NO_WT}/c.txt" && git -C "${RB_WT:-$ST_NO_WT}" add c.txt
_ST_RUN --continue
_ST_EQ "and its resume lands" "$RC:$(git log --format=%s | tr '\n' '|')" "0:RB F2|RB M1|RB base|"
_ST_EQ "on its target's old tip" "$(git merge-base --is-ancestor "$RB_PRE" HEAD && echo kept)" "kept"

# A feat with none of its own at X, which origin/feat holds and main's rewrite replaced
_ST_PZ_NEW rb4
git init -q --bare "$TMP/rb4.git" && git remote add origin "$TMP/rb4.git"
_ST_PZ_C base.txt base "RB base" && _ST_PZ_C x.txt x "RB X" && git push -q origin main main:feat
git branch feat
RB_X=$(git rev-parse HEAD)
git commit -q --amend -m "RB X reworded"
git switch -q feat
_ST_RUN --onto=main
_ST_EQ "a move onto an upstream that rewrote a pushed commit refuses" "$RC:$(git rev-parse HEAD)" "1:$RB_X"
_ST_OUT_HAS "naming it" "Commit ${RB_X:0:7} is already pushed"
_ST_OUT_HAS "feat pushed where it stands, as a rewrite of pushed history" "Rewriting pushed history disrupts collaborators"
_ST_RUN --onto=main --allow-pushed
_ST_EQ "and moves once allowed" "$RC:$(git log -1 --format=%s)" "0:RB X reworded"
unset -f _RB_REPO
cd "$TMP/repo"
