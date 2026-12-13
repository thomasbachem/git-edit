# An undo refuses a commit it takes off the branch only where a remote-tracking ref gained it since
# the run it takes back, judged per ref by its reflog at the run's journaled time:
# • Upstream commits an `--onto` brought in, or a land's of a branch pushed before, go back freely
# • A ref gaining them after the run refuses, though another held them before
# • A ref whose reflog can't tell – none kept, a gain in the run's second, a clock behind – refuses
_ST_SCENARIO "\e[1;96m[392] an undo refuses only commits pushed since the run it takes back\e[0m"
local US_PRE US_T
zmodload zsh/datetime
# Pushes with the tracking ref's reflog entry dated <time>
_US_PUSH () { local W=$1; shift; GIT_COMMITTER_DATE="@$W +0000" git push -q "$@"; }
_US_RUN_TIME () { tail -1 "$(git rev-parse --git-common-dir)/git-edit-journal" | cut -d' ' -f1; }

# An `--onto` bringing in an upstream commit pushed before it, origin/feat holding the base
_ST_PZ_NEW us-onto
git init -q --bare "$TMP/us-onto.git" && git remote add origin "$TMP/us-onto.git"
_ST_PZ_C a.txt a "US a" && _US_PUSH $(( EPOCHSECONDS - 100 )) origin main main:feat
git switch -q -c feat && _ST_PZ_C f.txt f "US f1"
git switch -q main && _ST_PZ_C m.txt m "US m1" && _US_PUSH $(( EPOCHSECONDS - 90 )) origin main
git switch -q feat
US_PRE=$(git rev-parse HEAD)
_ST_RUN --onto=main
_ST_EQ "the replant lands" "$RC:$(git log --format=%s | tr '\n' '|')" "0:US f1|US m1|US a|"
_ST_RUN --undo
_ST_EQ "its undo takes the upstream commit pushed before it back off" "$RC:$(git rev-parse HEAD)" "0:$US_PRE"

# The same replant, its branch pushed past the run's second – though origin/main held m1 before
_ST_RUN --onto=main
US_T=$(_US_RUN_TIME)
_US_PUSH $(( US_T + 10 )) -f origin feat
_ST_RUN --undo
_ST_EQ "an undo over commits a ref gained since refuses" "$RC:$(git log -1 --format=%s)" "1:US f1"
_ST_OUT_HAS "naming that ref, not the one holding them before" "pushed since that run (on: origin/feat)"
_ST_RUN --undo --allow-pushed
_ST_EQ "and goes through once allowed" "$RC:$(git rev-parse HEAD)" "0:$US_PRE"

# Pushed inside the run's own second, which orders nothing – refused, as no reflog tells
_US_PUSH $(( EPOCHSECONDS - 80 )) -f origin main~1:feat
_ST_RUN --onto=main
US_T=$(_US_RUN_TIME)
_US_PUSH "$US_T" -f origin feat
_ST_RUN --undo
_ST_EQ "an undo over commits gained in the run's second refuses" "$RC:$(git log -1 --format=%s)" "1:US f1"
_ST_OUT_HAS "saying the reflog can't tell" "whose reflog doesn't show it there before that run"
_ST_RUN --undo --allow-pushed
_ST_EQ "and goes through once allowed" "$RC:$(git rev-parse HEAD)" "0:$US_PRE"

# A push on a clock behind the journal's, dated before the run though holding the run's commit
_US_PUSH $(( EPOCHSECONDS - 80 )) -f origin main~1:feat
_ST_RUN --onto=main
US_T=$(_US_RUN_TIME)
_US_PUSH $(( US_T - 50 )) -f origin feat
_ST_RUN --undo
_ST_EQ "an undo over a commit a reflog holds before it was made refuses" "$RC:$(git log -1 --format=%s)" "1:US f1"
_ST_OUT_HAS "saying the reflog can't tell" "whose reflog doesn't show it there before that run"
_ST_RUN --undo --allow-pushed
_ST_EQ "and goes through once allowed" "$RC:$(git rev-parse HEAD)" "0:$US_PRE"

# A land fast-forwarding to a branch pushed before the run
_ST_PZ_NEW us-land
git init -q --bare "$TMP/us-land.git" && git remote add origin "$TMP/us-land.git"
_ST_PZ_C a.txt a "US a" && _US_PUSH $(( EPOCHSECONDS - 100 )) origin main
git switch -q -c feature && _ST_PZ_C f.txt f "US F1" && _US_PUSH $(( EPOCHSECONDS - 100 )) origin feature
git switch -q main
US_PRE=$(git rev-parse HEAD)
_ST_RUN --land=feature
_ST_EQ "the land fast-forwards" "$RC:$(git rev-parse HEAD)" "0:$(git rev-parse feature)"
_ST_RUN --undo
_ST_EQ "its undo takes the branch's pushed commit back off" "$RC:$(git rev-parse HEAD)" "0:$US_PRE"

# The same land, the branch's ref keeping no reflog entry – no telling when it gained the commit
git reflog expire --expire=all refs/remotes/origin/feature
_ST_RUN --land=feature
_ST_RUN --undo
_ST_EQ "an undo over a commit on a ref without a reflog refuses" "$RC:$(git rev-parse HEAD)" "1:$(git rev-parse feature)"
_ST_OUT_HAS "saying the reflog can't tell" "(on: origin/feature), whose reflog doesn't show it there before that run"
_ST_RUN --undo --allow-pushed
_ST_EQ "and goes through once allowed" "$RC:$(git rev-parse HEAD)" "0:$US_PRE"
unset -f _US_PUSH _US_RUN_TIME
cd "$TMP/repo"
