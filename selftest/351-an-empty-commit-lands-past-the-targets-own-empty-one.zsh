# An empty commit is no copy of an unrelated empty one the target gained,
# every empty diff sharing one patch id – `--land` and `--onto` replay it,
# as `git rebase` does, a land's copy of it still held
_ST_SCENARIO "\e[1;96m[351] an empty commit lands past the target's own empty one\e[0m"
_ST_PZ_NEW em1
_ST_PZ_C a.txt a "EM base"
git checkout -q -b feat
_ST_PZ_C f.txt f "EM feat work"
git commit -q --allow-empty -m "EM release marker"
git checkout -q main
git commit -q --allow-empty -m "EM trigger CI"
_ST_RUN --land=feat
_ST_EQ "a land replays the branch's empty commit" "$RC:$(git log --format=%s -2 | tr '\n' ' ')" "0:EM release marker EM feat work "
_ST_OUT_LACKS "naming none of it as on the target" 'already on main'
_ST_RUN --land=feat
_ST_EQ "landed again, its copy is held" "$RC:$(git log --format=%s main | grep -c 'EM release marker')" "0:1"
_ST_OUT_HAS "as already landed" 'feat is already landed'
# The empty commit alone – no "already landed" verdict
_ST_PZ_NEW em2
_ST_PZ_C a.txt a "EM2 base"
git checkout -q -b feat
git commit -q --allow-empty -m "EM2 release marker"
git checkout -q main
git commit -q --allow-empty -m "EM2 trigger CI"
_ST_RUN --land=feat
_ST_EQ "a branch of an empty commit alone lands it" "$RC:$(git log -1 --format=%s)" "0:EM2 release marker"
_ST_OUT_LACKS "never called landed already" 'already landed'
# A replant keeps it too
_ST_PZ_NEW em3
_ST_PZ_C a.txt a "EM3 base"
git checkout -q -b feat
_ST_PZ_C f.txt f "EM3 feat work"
git commit -q --allow-empty -m "EM3 release marker"
git checkout -q main
git commit -q --allow-empty -m "EM3 trigger CI"
git checkout -q feat
_ST_RUN --onto=main
_ST_EQ "a replant keeps the empty commit" "$RC:$(git log --format=%s -3 | tr '\n' ' ')" "0:EM3 release marker EM3 feat work EM3 trigger CI "
_ST_OUT_LACKS "naming none of it as on the target" 'already on main'
# A replay's copy on the target is the empty commit's own, a replant after its land keeping one
_ST_PZ_NEW em4
_ST_PZ_C a.txt a "EM4 base"
git checkout -q -b feat
_ST_PZ_C f.txt f "EM4 feat work"
git commit -q --allow-empty -m 'EM4 marker `x` $(exit 3)'
git checkout -q main
_ST_PZ_C m.txt m "EM4 main"
_ST_RUN --land=feat
git checkout -q feat
_ST_PZ_C g.txt g "EM4 more"
_ST_RUN --onto=main
_ST_EQ "a replant after a land keeps one copy of it" "$RC:$(git log --format=%s | grep -c '^EM4 marker')" "0:1"
cd "$TMP/repo"
