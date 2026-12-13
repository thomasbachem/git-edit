# `help` is the usage only as the first word, where it names no commit:
# • `help` and `help <topic>` print the usage and the entry where no commit is named `help`
# • Past a flag it is the commit or path it names – the tag `help` reworded, a file `help` committed
# • First with a commit named `help` here, it refuses, nothing done, `-h` still the usage
_ST_SCENARIO "\e[1;96m[375] help is the usage only as the first word\e[0m"
local HW_OUT HW_RC HW_TIP
_ST_PZ_NEW hw
_ST_PZ_C a.txt a "HW a" && _ST_PZ_C b.txt b "HW b" && _ST_PZ_C c.txt c "HW c"
HW_OUT=$("$SELF" help </dev/null 2>&1); HW_RC=$?
_ST_EQ "help alone prints the usage" "$HW_RC:$(grep -c '^usage: git edit' <<<"$HW_OUT")" "0:1"
HW_OUT=$("$SELF" help drop </dev/null 2>&1); HW_RC=$?
_ST_EQ "help <topic> prints its entry" "$HW_RC:$(grep -c '^-d, --drop' <<<"$HW_OUT")" "0:1"
print -r -- h > help
_ST_RUN --commit --text "HW help file" help
_ST_EQ "a file named help, past a flag, commits" "$RC:$(git log -1 --format=%s):$(git ls-files help)" "0:HW help file:help"
git tag help HEAD~3
_ST_RUN -M --text "HW a reworded" help
_ST_EQ "a commit named help, past a flag, is reworded" "$RC:$(git log --format=%s | tr '\n' '|')" "0:HW help file|HW c|HW b|HW a reworded|"
HW_TIP=$(git rev-parse HEAD)
git tag -f help HEAD~3 >/dev/null
_ST_RUN help
_ST_EQ "help alone with a commit named so refuses, nothing done" "$RC:$(git rev-parse HEAD)" "1:${HW_TIP}"
_ST_OUT_HAS "naming both readings" "^git-edit: error – 'help' names a commit here as well as the usage, so nothing was done\$"
_ST_OUT_HAS "and the ways on" "'git edit -h' prints the usage – the commit takes its mode's flag first (git edit -e help) or its SHA"
_ST_RUN help drop
_ST_EQ "as does help <topic>" "$RC:$(git rev-parse HEAD)" "1:${HW_TIP}"
HW_OUT=$("$SELF" -h </dev/null 2>&1); HW_RC=$?
_ST_EQ "-h still prints the usage" "$HW_RC:$(grep -c '^usage: git edit' <<<"$HW_OUT")" "0:1"
cd "$TMP/repo"
