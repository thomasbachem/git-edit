# `--carry=<name>` reading as two commits refuses, naming both, as 305 pins for every other flag
# – it took the tag silently, as git does, carrying from a tip not meant:
# • A branch and a tag of that name on different commits, or a tag named like a SHA prefix
# • Named in full, or a name reading as one commit either way, it carries
_ST_SCENARIO "\e[1;96m[426] a carry from a name read two ways refuses\e[0m"
local CA_P
_ST_PZ_NEW ca
_ST_PZ_C f.txt f F && _ST_PZ_C g.txt g G && _ST_PZ_C h.txt h H
git branch x HEAD~1 && git tag x HEAD~2
print -r -- h2 > h.txt
_ST_RUN --carry=x
_ST_EQ "a branch and a tag of one name refuse --carry" "${RC}:$(<h.txt):$(git status --porcelain)" "1:h2: M h.txt"
_ST_OUT_HAS "naming both" "^git-edit: error – --carry=x names more than one commit: refs/heads/x marks $(git rev-parse --short=12 HEAD~1) (G), refs/tags/x marks $(git rev-parse --short=12 HEAD~2) (F) – nothing was done\$"
_ST_OUT_HAS "and how to name one" "^  Name the one you mean in full – refs/tags/x, refs/heads/x or a longer SHA\.\$"
_ST_RUN --carry=refs/tags/x
_ST_EQ "named in full it carries from that commit" "${RC}:$(<h.txt)" "0:h2"
_ST_OUT_HAS "as its trailer says" "^git-edit: ok – carried .* across $(git rev-parse --short=7 HEAD~2)\.\."
git tag -f x HEAD~1 >/dev/null
_ST_RUN --carry=x
_ST_EQ "one name on one commit carries" "$RC" "0"
_ST_OUT_HAS "from it" "^git-edit: ok – carried .* across $(git rev-parse --short=7 HEAD~1)\.\."
CA_P=$(git rev-parse --short=9 HEAD~1)
git tag "$CA_P" HEAD~2
_ST_RUN --carry="$CA_P"
_ST_EQ "a tag named like a SHA prefix refuses it too" "${RC}:$(<h.txt)" "1:h2"
_ST_OUT_HAS "naming both readings" "^git-edit: error – --carry=$CA_P names more than one commit: refs/tags/$CA_P marks "
cd "$TMP/repo"
