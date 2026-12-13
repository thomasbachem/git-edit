# A fold or split pathspec naming a file whose name holds a backslash is that file alone – git
# reads `a\b.txt` as a pattern matching `ab.txt` too, which a peer may have staged:
# • Read against the index, a `--tree` and the commit split alike
# • A backslashed pattern naming no path stays as git reads it
_ST_SCENARIO "\e[1;96m[379] a pathspec naming a file with a backslash takes that file alone\e[0m"
local BS_T
_ST_PZ_NEW bs
print -r v1 > 'a\b.txt' && print -r v1 > ab.txt && git add -A && git commit -qm "BS T"
print -r later > l.txt && git add l.txt && git commit -qm "BS later"
BS_T=$(git rev-parse HEAD~1)
print -r mine > 'a\b.txt' && print -r peer > ab.txt && git add -A
_ST_RUN --amend-into="$BS_T" -- 'a\b.txt'
_ST_EQ "a fold takes the named file alone, the peer's sibling left staged" \
	"$RC:$(git show 'HEAD~1:a\b.txt'):$(git show HEAD~1:ab.txt):$(git diff --cached --name-only)" "0:mine:v1:ab.txt"
# One naming no path is the pattern the caller meant – `\a` spells `a`
print -r peer2 > ab.txt && git add ab.txt
_ST_RUN --amend-into=HEAD~1 -- '\ab.txt'
_ST_EQ "a backslashed pattern naming no path stays a pattern" "$RC:$(git show HEAD~1:ab.txt):$(git diff --cached --name-only)" "0:peer2:"
# Against a `--tree`, a path the tree changes
_ST_PZ_NEW bs-tree
print -r v1 > 'a\b.txt' && print -r v1 > ab.txt && git add -A && git commit -qm "BS T"
print -r later > l.txt && git add l.txt && git commit -qm "BS later"
_ST_RUN --amend-into=HEAD~1 --tree="$(_ST_COMPOSE 'a\b.txt' mine ab.txt peer)" -- 'a\b.txt'
_ST_EQ "a fold of a --tree takes the named file alone" "$RC:$(git show 'HEAD~1:a\b.txt'):$(git show HEAD~1:ab.txt)" "0:mine:v1"
# A split extracts the named file alone
_ST_PZ_NEW bs-split
print -r base > base.txt && git add -A && git commit -qm "BS base"
print -r v1 > 'a\b.txt' && print -r v1 > ab.txt && print -r v1 > c.txt && git add -A && git commit -qm "BS T"
_ST_RUN --split=HEAD --text "BS extracted" -- 'a\b.txt'
_ST_EQ "a split extracts the named file alone" "$RC:$(git show --format= --name-only -z HEAD~1 | tr '\0' ' ')" '0:a\b.txt '
cd "$TMP/repo"
