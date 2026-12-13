# The man page's span-campaign recipe lands as printed, its placeholders filled in – `<tip>` the
# tip the sweep reads, `<base>` below it, `transform` a command on `PATH` – and so does the landing
# its `--dry-run` prints, as the section says
# • Without its `--base` it refuses as building below the tip, as the section says
# • A tip moved since refuses all the same, nothing landed
_ST_SCENARIO "\e[1;96m[387] the man page's span-campaign recipe lands as printed\e[0m"
local SC_MAN="$(dirname "$SELF")/man/man1/git-edit.1"
[ -f "$SC_MAN" ] || SC_MAN="$(dirname "$SELF")/../share/man/man1/git-edit.1"
local SC_RECIPE SC_B SC_T SC_LAND
local -a SC_ARGS
# The recipe's lines, between the section's first `.RS` and `.RE`, roff escapes undone
SC_RECIPE=$(sed -n '/^\.SS Span campaigns$/,/^\.RE$/p' "$SC_MAN" | sed '1,/^\.RS$/d;/^\.RE$/d;s/\\-/-/g;s/\\\\/\\/g')
_ST_EQ "the section prints its recipe as one git edit --exec" "${${(f)SC_RECIPE}[1]%% zsh -c*}" "git edit --exec --base=<tip> --"
mkdir -p "$TMP/sc-bin"
print -r -- '#!/bin/sh
for f in *.txt; do tr a-z A-Z < "$f" > "$f.up" && mv "$f.up" "$f"; done' > "$TMP/sc-bin/transform"
chmod +x "$TMP/sc-bin/transform"
# Fills in <tip> and <base> and puts the words after `git edit` into `SC_ARGS`
_SC_ARGS () {
	SC_ARGS=(${(Q)${(z)${${SC_RECIPE//<tip>/$1}//<base>/$SC_B}}})
	SC_ARGS=("${(@)SC_ARGS[3,-1]}")
}
_ST_PZ_NEW sc
_ST_PZ_C a.txt base "SC base"
SC_B=$(git rev-parse HEAD)
_ST_PZ_C a.txt "base one" "SC one" && _ST_PZ_C b.txt two "SC two"
SC_T=$(git rev-parse HEAD)
_SC_ARGS "$SC_T"
PATH="$TMP/sc-bin:$PATH" _ST_RUN "${SC_ARGS[@]}"
_ST_EQ "the recipe lands as printed, every commit above <base> swept" \
	"$RC:$(git log --format=%s "$SC_B..HEAD" | tr '\n' '|'):$(git show HEAD~1:a.txt):$(git show HEAD:b.txt):$(git rev-parse HEAD~2)" \
	"0:SC two|SC one|:BASE ONE:TWO:$SC_B"

git reset -q --hard "$SC_T"
PATH="$TMP/sc-bin:$PATH" _ST_RUN "${SC_ARGS[1]}" --dry-run "${(@)SC_ARGS[2,-1]}"
SC_LAND=$(sed -n 's/^Land it: git edit //p' <<<"$OUT")
_ST_EQ "its --dry-run lands nothing, printing the landing" "$RC:$(git rev-parse HEAD):${SC_LAND%% *}" "0:$SC_T:--exec"
_ST_RUN ${(z)SC_LAND}
_ST_EQ "which lands the sweep as printed" "$RC:$(git log --format=%s "$SC_B..HEAD" | tr '\n' '|'):$(git show HEAD:b.txt)" "0:SC two|SC one|:TWO"

git reset -q --hard "$SC_T"
PATH="$TMP/sc-bin:$PATH" _ST_RUN "${SC_ARGS[1]}" "${(@)SC_ARGS[3,-1]}"
_ST_EQ "without its --base the recipe refuses, nothing landed" "$RC:$(git rev-parse HEAD)" "1:$SC_T"
_ST_OUT_HAS "as building below the tip" "was built on ${SC_B:0:7}, below the tip this run started on"
_ST_PZ_C c.txt three "SC three"
PATH="$TMP/sc-bin:$PATH" _ST_RUN "${SC_ARGS[@]}"
_ST_EQ "a tip moved since its <tip> refuses all the same" "$RC:$(git log -1 --format=%s)" "1:SC three"
_ST_OUT_HAS "naming what reached it" "^git-edit: error – main moved past --base ${SC_T:0:7} – 1 commit(s) reached it since"

unfunction _SC_ARGS
cd "$TMP/repo"
