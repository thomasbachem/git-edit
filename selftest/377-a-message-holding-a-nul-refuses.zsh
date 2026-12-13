# A message read through `--text -` lands byte for byte or refuses – a NUL byte, which git takes in
# no message and an argument would end at, refuses, nothing done:
# • A reword, a records batch dumped with `-z`, UTF-16 text, a `--commit` and a fold
# • An edit pause's `--continue`, the pause kept
# • A message without one still lands as given
_ST_SCENARIO "\e[1;96m[377] a message holding a NUL refuses\e[0m"
local NB_TIP NB_MSG
_ST_PZ_NEW nb
_ST_PZ_C a.txt a "NB a" && _ST_PZ_C b.txt b "NB b"
NB_TIP=$(git rev-parse HEAD)
_ST_RUN_IN "$(printf 'NB b reworded\0x\n\nNB body\n')" -M --text - HEAD
_ST_EQ "a reword refuses, nothing reworded" "$RC:$(git rev-parse HEAD)" "1:${NB_TIP}"
_ST_OUT_HAS "naming the NUL" "^git-edit: error – --text - read a NUL byte from stdin, which no commit message can hold – nothing was done\$"
_ST_OUT_HAS "and where they come from" "most often UTF-16"
_ST_RUN_IN "$(git log -z -2 --format='--- %h%n%B')" -M --text -
_ST_EQ "a records batch dumped with -z refuses" "$RC:$(git rev-parse HEAD)" "1:${NB_TIP}"
_ST_RUN_IN "$(printf '\376\377\0N\0B\0 \0u\0t\0f\0\n')" -M --text - HEAD
_ST_EQ "as does UTF-16 text" "$RC:$(git rev-parse HEAD)" "1:${NB_TIP}"
print -r -- c > c.txt
_ST_RUN_IN "$(printf 'NB c\0x\n')" --commit --text - -- c.txt
_ST_EQ "a --commit refuses, nothing committed" "$RC:$(git rev-parse HEAD):$(git ls-files c.txt)" "1:${NB_TIP}:"
_ST_OUT_LACKS "blaming no hook" "hook"
print -r -- a2 > a.txt && git add a.txt
_ST_RUN_IN "$(printf 'NB a\0x\n')" --amend-into=HEAD~1 --text - -- a.txt
_ST_EQ "a fold refuses, nothing folded" "$RC:$(git rev-parse HEAD):$(git diff --cached --name-only)" "1:${NB_TIP}:a.txt"
git reset -q -- a.txt && git checkout -q -- a.txt
_ST_RUN HEAD~1
_ST_EQ "an edit pauses" "$RC:$([ -n "$(_ST_PZ_WT)" ] && echo paused)" "2:paused"
_ST_RUN_IN "$(printf 'NB a\0x\n')" --continue --text -
_ST_EQ "its --continue refuses, the pause kept" "$RC:$([ -n "$(_ST_PZ_WT)" ] && echo paused):$(git rev-parse HEAD)" "1:paused:${NB_TIP}"
_ST_RUN --abort
NB_MSG=$(printf 'NB b plain\n\nTab\there, ünïcode – kept\n')
_ST_RUN_IN "$NB_MSG" -M --text - HEAD
_ST_EQ "a message without one lands as given" "$RC:$(git log -1 --format=%B)" "0:${NB_MSG}"
cd "$TMP/repo"
