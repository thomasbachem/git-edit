# A commit a branch, tag or remote branch holds that the checked-out branch never held, by its
# reflog, is no stale SHA – refused, naming where it lives and any copy here, never acted on:
# • By SHA or by the branch's name – a drop, a reword, a fold and an anchor alike
# • A tag or a remote branch holding it, the branch gone, refuses the same
# • One no ref holds is an orphan and resolves as before
# • One the branch held before a rewrite resolves, another branch holding it all the same – by the
#   journal once its reflog is gone, refusing once neither tells
_ST_SCENARIO "\e[1;96m[355] a commit another branch holds is no stale SHA\e[0m"
local SL_HOT SL_COPY SL_HEAD SL_W

_ST_PZ_NEW sl-live
_ST_PZ_C a.txt a "SL base"
git switch -qc topic
_ST_PZ_C h.txt h "SL hotfix"
SL_HOT=$(git rev-parse HEAD)
git switch -q main
_ST_PZ_C m.txt m "SL main work"
git cherry-pick topic >/dev/null
SL_COPY=$(git rev-parse HEAD)
SL_HEAD=$SL_COPY
_ST_RUN -d -y "$SL_HOT"
_ST_EQ "a drop of another branch's commit refuses, both branches unmoved" "$RC:$(git rev-parse main):$(git rev-parse topic)" "1:${SL_HEAD}:${SL_HOT}"
_ST_OUT_HAS "naming where it lives and the copy here" "is on topic, never in main's history by its reflog – no rewrite orphaned it, and ${SL_COPY:0:12} here is a copy of it (identical diff)$"
_ST_OUT_LACKS "never calling it rewritten" 'current identity'
_ST_RUN -M --text "SL reworded" topic
_ST_EQ "a reword by the branch's name refuses too" "$RC:$(git rev-parse main)" "1:${SL_HEAD}"
_ST_OUT_HAS "on the same ground" "^git-edit: error – Commit ${SL_HOT:0:7} (SL hotfix) is on topic, never in main's history"
print h2 > h.txt && git add h.txt
_ST_RUN --amend-into="$SL_HOT"
_ST_EQ "and a fold, its change left staged" "$RC:$(git rev-parse main):$(git diff --cached --name-only)" "1:${SL_HEAD}:h.txt"
_ST_OUT_HAS "on the same ground" "is on topic, never in main's history"
_ST_RUN --commit --text "SL new" --after="$SL_HOT" -- h.txt
_ST_EQ "and an anchor" "$RC:$(git rev-parse main)" "1:${SL_HEAD}"
_ST_OUT_HAS "on the same ground" "is on topic, never in main's history"
git checkout -q HEAD -- h.txt
git tag sl-hot topic && git branch -qD topic
_ST_RUN -d -y "$SL_HOT"
_ST_EQ "a tag holding it, the branch gone, refuses the same" "$RC:$(git rev-parse main)" "1:${SL_HEAD}"
_ST_OUT_HAS "naming the tag" "is on sl-hot, never in main's history"
git update-ref refs/remotes/origin/topic "$SL_HOT" && git tag -d sl-hot >/dev/null
_ST_RUN -d -y "$SL_HOT"
_ST_EQ "and a remote branch" "$RC:$(git rev-parse main)" "1:${SL_HEAD}"
_ST_OUT_HAS "naming it" "is on origin/topic, never in main's history"
git update-ref -d refs/remotes/origin/topic
_ST_RUN -M --text "SL hotfix reworded" "$SL_HOT"
_ST_EQ "an orphan no ref holds resolves as before" "$RC:$(git log -1 --format=%s main)" "0:SL hotfix reworded"
_ST_OUT_HAS "to the one commit of its diff" 'current identity'

_ST_PZ_NEW sl-held
_ST_PZ_C a.txt a "SM base"
_ST_PZ_C b.txt b "SM anchor"
_ST_PZ_C w.txt w "SM wide"
SL_W=$(git rev-parse HEAD)
git branch keep
print b2 > b.txt && git add b.txt
_ST_RUN --amend-into=HEAD~1
_ST_RUN -M --text "SM wide reworded" "$SL_W"
_ST_EQ "one the branch held before a rewrite resolves, another branch holding it" "$RC:$(git log -1 --format=%s main):$(git rev-parse keep)" "0:SM wide reworded:${SL_W}"
_ST_OUT_HAS "as its current identity" 'current identity'
git reflog expire --expire=now --all
_ST_RUN -M --text "SM again" "$SL_W"
_ST_EQ "with the branch's reflog gone, the journal of that rewrite still places it" "$RC:$(git log -1 --format=%s main)" "0:SM again"
git reflog expire --expire=now --all
rm -f "$(git rev-parse --git-common-dir)/git-edit-journal"
SL_HEAD=$(git rev-parse HEAD)
_ST_RUN -M --text "SM third" "$SL_W"
_ST_EQ "and with neither telling it refuses rather than guess" "$RC:$(git rev-parse HEAD)" "1:${SL_HEAD}"
_ST_OUT_HAS "naming the copy" "is on keep, and neither main's reflog, empty, nor the journal of its moves tells whether a rewrite here orphaned it – $(git rev-parse --short=12 HEAD) here is a copy of it (identical diff)$"
cd "$TMP/repo"
