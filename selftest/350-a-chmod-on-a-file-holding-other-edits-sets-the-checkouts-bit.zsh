# A `--chmod` landing on a file whose checkout holds lines it never committed sets the bit
# there too, as on a clean one – no pending revert of it for a peer's `commit -a` to land:
# • `+x` and `-x` alike, the uncommitted lines kept
# • A bit the checkout flipped itself, its file then committed under the tip's, is its own, kept
_ST_SCENARIO "\e[1;96m[350] a chmod on a file holding other edits sets the checkout's bit\e[0m"

_ST_PZ_NEW cm1
print -l a b c > t.sh && print -l a b c > u.sh && chmod +x u.sh && git add -A && git commit -qm "CM1 base"
print peer >> t.sh && print peer >> u.sh
GIT_EDIT_ACTOR=cm1-self _ST_RUN --commit --text "CM1 bits" --chmod t.sh=+x --chmod u.sh=-x
_ST_EQ "both bits landed" "$RC:$(git ls-tree HEAD t.sh u.sh | cut -c1-6 | tr '\n' ' ')" "0:100755 100644 "
_ST_CHECK "the checkout taking +x" test -x t.sh
_ST_CHECK "and -x" test ! -x u.sh
_ST_EQ "no mode change pending, the peer's lines kept" \
	"$(git diff --summary | wc -l | tr -d ' '):$(tail -1 t.sh):$(tail -1 u.sh)" "0:peer:peer"

_ST_PZ_NEW cm2
print -l a b c > t.sh && git add -A && git commit -qm "CM2 base"
print peer >> t.sh && chmod +x t.sh
GIT_EDIT_ACTOR=cm2-self _ST_RUN --commit --text "CM2 a" --edits '{"t.sh": [["a\n", "A\n"]]}'
_ST_EQ "an edit lands under the tip's mode" "$RC:$(git ls-tree HEAD t.sh | cut -c1-6):$(head -1 t.sh)" "0:100644:A"
_ST_CHECK "the checkout's own flip kept" test -x t.sh
cd "$TMP/repo"
