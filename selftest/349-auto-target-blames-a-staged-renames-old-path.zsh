# Auto-target blames the lines a staged rename's old path loses, whatever `diff.renames` says:
# • Deleted lines a pushed commit wrote refuse, never following another path's owner
# • A rename of an unpushed commit's file folds there, never refused as an all-new file
_ST_SCENARIO "\e[1;96m[349] auto-target blames a staged rename's old path\e[0m"
_ST_PZ_NEW rn-pushed
_ST_PZ_C a.txt $'a1\na2\na3' "RN P adds a.txt"
git update-ref refs/remotes/origin/main HEAD
_ST_PZ_C m.txt $'m1\nm2\nm3' "RN X adds m.txt"
_ST_PZ_C z.txt z "RN Z later"
local RN_TIP=$(git rev-parse HEAD)
git mv a.txt c.txt && print -l m1 M2 m3 > m.txt && git add m.txt
_ST_RUN --amend-into=auto
_ST_EQ "a rename of pushed lines beside another fix refuses" "$RC:$(git rev-parse HEAD)" "1:$RN_TIP"
_ST_OUT_HAS "names the competing commits" 'different commits'

_ST_PZ_NEW rn-own
_ST_PZ_C base.txt b "RN base"
git update-ref refs/remotes/origin/main HEAD
_ST_PZ_C r.txt $'r1\nr2\nr3' "RN Y adds r.txt"
_ST_PZ_C z.txt z "RN Z later"
git mv r.txt s.txt && print -l r1 R2 r3 > s.txt && git add s.txt
_ST_RUN --amend-into=auto
_ST_EQ "a rename of an unpushed file folds" "$RC" "0"
_ST_OUT_HAS "reports the line-level basis" 'last touched the staged lines'
_ST_EQ "into the commit that wrote its lines" "$(git ls-tree --name-only HEAD~1 | tr '\n' ' ')" "base.txt s.txt "
_ST_EQ "later commit left alone" "$(git log -1 --format=%s)" "RN Z later"
cd "$TMP/repo"
