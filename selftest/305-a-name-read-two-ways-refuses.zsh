# A name the command line gives that reads as two commits refuses, naming both, nothing done – a tag
# named like a SHA prefix in either case, or like the branch – as git warns and takes the ref:
# • For a positional commit, a range's end, a flag's value and a record's header alike
# • A name reading as one commit either way passes
_ST_SCENARIO "\e[1;96m[305] a name read two ways refuses\e[0m"
local AM_TIP AM_P AM_U
# Prints the branch's subjects oldest first
_AM_LINE () {
	git log --reverse --format=%s | paste -sd' ' -
}

_ST_PZ_NEW am-prefix
_ST_PZ_C a.txt a A && _ST_PZ_C b.txt b B && _ST_PZ_C c.txt c C && _ST_PZ_C d.txt d D
AM_TIP=$(git rev-parse HEAD) AM_P=$(git rev-parse --short=9 HEAD~1)
git tag "$AM_P" HEAD~2
_ST_RUN -d -y "$AM_P"
_ST_EQ "a SHA prefix a tag shadows refuses, nothing dropped" "${RC}:$(git rev-parse HEAD)" "1:${AM_TIP}"
_ST_OUT_HAS "naming both readings" "^git-edit: error – <commit> $AM_P names more than one commit: refs/tags/$AM_P marks $(git rev-parse --short=12 HEAD~2) (B), the SHA $(git rev-parse --short=12 HEAD~1) (C) – nothing was done\$"
_ST_OUT_HAS "and how to name one" "^  Name the one you mean in full – refs/tags/$AM_P, refs/heads/$AM_P or a longer SHA\.\$"
_ST_RUN -M --text=x "$(git rev-parse --short=9 HEAD~3)..$AM_P"
_ST_EQ "as does a range's end" "${RC}:$(git rev-parse HEAD)" "1:${AM_TIP}"
_ST_RUN --move="$(git rev-parse HEAD)" --after="$AM_P"
_ST_EQ "and a flag's value" "${RC}:$(git rev-parse HEAD)" "1:${AM_TIP}"
_ST_OUT_HAS "named by its flag" "^git-edit: error – --after=$AM_P names more than one commit"
_ST_RUN -M --text=$'--- '"$AM_P"$'\nBee\n--- '"$(git rev-parse --short=9 HEAD)"$'\nDee'
_ST_EQ "and a record's header" "${RC}:$(git rev-parse HEAD)" "1:${AM_TIP}"
_ST_OUT_HAS "named as one" "^git-edit: error – Record header $AM_P names more than one commit"
# In uppercase, as git reads a SHA prefix too – up to a letter, as digits have no case
AM_U=$(git rev-parse HEAD~1)
AM_U=${${AM_U[1,$(( ${AM_U[(i)[a-f]]} > 9 ? ${AM_U[(i)[a-f]]} : 9 ))]}:u}
git tag -d "$AM_P" >/dev/null && git tag "$AM_U" HEAD~2
_ST_RUN -d -y "$AM_U"
_ST_EQ "as does a tag named like an uppercase SHA prefix" "${RC}:$(git rev-parse HEAD)" "1:${AM_TIP}"
_ST_OUT_HAS "naming both readings" "^git-edit: error – <commit> $AM_U names more than one commit: refs/tags/$AM_U marks "
_ST_RUN --move="$(git rev-parse HEAD)" --after="$AM_U"
_ST_EQ "as its flag's value" "${RC}:$(git rev-parse HEAD)" "1:${AM_TIP}"
git tag -d "$AM_U" >/dev/null
git tag -f "$AM_P" HEAD~1 >/dev/null
_ST_RUN -d -y "$AM_P"
_ST_EQ "one marking the same commit passes" "${RC}:$(_AM_LINE)" "0:A B D"

_ST_PZ_NEW am-onto
_ST_PZ_C a.txt a A && git tag main && _ST_PZ_C b.txt b B
git checkout -q -b side && _ST_PZ_C s.txt s S && git checkout -q main && _ST_PZ_C m.txt m M && git checkout -q side
AM_TIP=$(git rev-parse HEAD)
_ST_RUN --onto=main
_ST_EQ "a tag named like the branch refuses --onto" "${RC}:$(git rev-parse HEAD)" "1:${AM_TIP}"
_ST_OUT_HAS "naming both" "^git-edit: error – --onto=main names more than one commit: refs/heads/main marks $(git rev-parse --short=12 refs/heads/main) (M), refs/tags/main marks "
_ST_RUN --onto=refs/heads/main
_ST_EQ "named in full it replants" "${RC}:$(_AM_LINE)" "0:A B M S"

unfunction _AM_LINE
cd "$TMP/repo"
