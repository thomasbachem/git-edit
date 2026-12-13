# A stale SHA never resolves to its own ancestor – the original a cherry-pick re-applied shares its
# author date, diff and subject, yet predates the pick, so it is no rewrite of it:
# • A pick a fold changed refuses, naming the fold's result, the original left alone
# • A pick only rebuilt resolves to its rebuild, its original beside it no rival
# • A rebuild already pushed is named, never acted on, not even under `--allow-pushed`
_ST_SCENARIO "\e[1;96m[354] a stale SHA never resolves to its own ancestor\e[0m"
local SA_F SA_F2 SA_HEAD

_ST_PZ_NEW sa-fold
_ST_PZ_C f.txt a "SA base"
_ST_PZ_C f.txt b "SA retry"
SA_F=$(git rev-parse HEAD)
git revert --no-edit HEAD >/dev/null
git cherry-pick "$SA_F" >/dev/null
SA_F2=$(git rev-parse HEAD)
_ST_PZ_C g.txt t "SA tip"
print c > f.txt && git add f.txt
_ST_RUN --amend-into="$SA_F2"
_ST_EQ "the fold changes the pick" "$RC:$(git show HEAD~1:f.txt)" "0:c"
SA_HEAD=$(git rev-parse HEAD)
_ST_RUN -M --text "SA retry reworded" "$SA_F2"
_ST_EQ "a reword of the stale pick refuses, the branch unmoved" "$RC:$(git rev-parse HEAD)" "1:$SA_HEAD"
_ST_OUT_HAS "naming the fold's result, never the original" "rewritten as $(git rev-parse --short=12 HEAD~1) (same subject, changed content)$"
_ST_RUN -d -y "$SA_F2"
_ST_EQ "a drop refuses too" "$RC:$(git rev-parse HEAD)" "1:$SA_HEAD"
_ST_OUT_HAS "as rewritten" 'likely rewritten as'
_ST_OUT_LACKS "never substituting the original" 'current identity'

_ST_PZ_NEW sa-shift
_ST_PZ_C f.txt a "SB base"
_ST_PZ_C f.txt b "SB cache"
SA_F=$(git rev-parse HEAD)
git revert --no-edit HEAD >/dev/null
_ST_PZ_C m.txt m "SB middle"
git cherry-pick "$SA_F" >/dev/null
SA_F2=$(git rev-parse HEAD)
print m2 > m.txt && git add m.txt
_ST_RUN --amend-into=HEAD~1
_ST_RUN -M --text "SB cache reworded" "$SA_F2"
_ST_EQ "a pick only rebuilt resolves to its rebuild" "$RC:$(git log -1 --format=%s HEAD)" "0:SB cache reworded"
_ST_OUT_HAS "as its current identity" 'current identity'
_ST_EQ "its original keeps its subject" "$(git log -1 --format=%s HEAD~3)" "SB cache"

_ST_PZ_NEW sa-pushed
_ST_PZ_C f.txt a "SC base"
_ST_PZ_C h.txt h "SC anchor"
_ST_PZ_C g.txt s "SC shared"
SA_F=$(git rev-parse HEAD)
print h2 > h.txt && git add h.txt
_ST_RUN --amend-into=HEAD~1
git update-ref refs/remotes/origin/main HEAD
SA_HEAD=$(git rev-parse HEAD)
_ST_RUN -M --text "SC should not land" --allow-pushed "$SA_F"
_ST_EQ "a pushed rebuild is refused under --allow-pushed, the branch unmoved" "$RC:$(git rev-parse HEAD)" "1:$SA_HEAD"
_ST_OUT_HAS "naming it as pushed" "rewritten as $(git rev-parse --short=12 HEAD), already pushed$"
cd "$TMP/repo"
