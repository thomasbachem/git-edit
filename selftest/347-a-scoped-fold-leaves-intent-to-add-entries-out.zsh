# A scoped fold leaves an intent-to-add entry under its pathspec out, as the unscoped fold's
# `write-tree` does – it stages nothing, so the target gains no empty file and the entry stays
_ST_SCENARIO "\e[1;96m[347] a scoped fold leaves intent-to-add entries out\e[0m"
local IA_B
_ST_PZ_NEW ia
_ST_PZ_C a.txt a "IA A"
_ST_PZ_C b.txt b "IA B"
_ST_PZ_C c.txt c "IA C"
print b2 >> b.txt && git add b.txt
print 'new module' > new.txt && git add -N new.txt
_ST_RUN --amend-into=HEAD~1 -- b.txt new.txt
IA_B=$(git log --format=%H --grep='^IA B$' -1)
_ST_EQ "the fold lands" "$RC" "0"
_ST_EQ "the staged change folded" "$(git show "${IA_B}:b.txt" | tr '\n' ' ')" "b b2 "
_ST_CHECK "the intent-to-add file stays out of the target" sh -c "! git cat-file -e ${IA_B}:new.txt 2>/dev/null"
_ST_CHECK "and out of the tip" sh -c "! git cat-file -e HEAD:new.txt 2>/dev/null"
_ST_EQ "its entry stays intent-to-add" "$(git status --porcelain -- new.txt)" " A new.txt"
cd "$TMP/repo"
