# Pending fixups git can't read refuse a bare `-s=auto` – once read as none, the run ended `ok`:
# • A fixup whose tree is gone, as a partial clone's that can't be fetched – the squash refuses,
#   `--status` names the list unreadable under its own trailer, and with it back the squash lands
# • A run the journal names whose old tip is gone brings none, refusing nothing – a later run's
#   fixup still its caller's, squashed by it
_ST_SCENARIO "\e[1;96m[401] a squash refuses pending fixups it can't read\e[0m"
local KL_T KL_O
_ST_PZ_NEW kl
_ST_PZ_C a a1 "KL target"
_ST_PZ_C a a2 "fixup! KL target"
_ST_PZ_C b b1 "KL after"
KL_T=$(git cat-file -p HEAD~1 | LC_ALL=C sed -n 's/^tree //p')
KL_O=$(git rev-parse --git-path "objects/${KL_T:0:2}/${KL_T:2}")
mv "$KL_O" "$TMP/kl-tree"
_ST_EQ "the fixup's tree is gone" "$([ -e "$TMP/kl-tree" ] && ! git cat-file -e "$KL_T" 2>/dev/null && echo gone)" "gone"
_ST_RUN -s=auto
_ST_EQ "a bare -s=auto refuses a fixup it can't read" "$RC:$(git log --format=%s | tr '\n' '|')" "1:KL after|fixup! KL target|KL target|"
_ST_OUT_HAS "naming the list it couldn't read" "Could not read the pending fixups on main"
_ST_OUT_HAS "and that nothing was squashed" "nothing was squashed"
_ST_OUT_LACKS "never as none pending" "No pending fixups"
_ST_RUN --status
_ST_OUT_HAS "--status names the list unreadable" "Pending fixups on main: could not be read"
_ST_OUT_HAS "under its own trailer" "^git-edit: ok – no operation in flight"
mv "$TMP/kl-tree" "$KL_O"
_ST_RUN -s=auto
_ST_EQ "with the tree back it squashes" "$RC:$(git log --format=%s | tr '\n' '|'):$(git show HEAD~1:a)" "0:KL after|KL target|:a2"
# The journal's old tip of a placement gone, as a reflog expiry and prune leave it
_ST_PZ_NEW kl-gone
_ST_PZ_C a a1 "KL target"
_ST_PZ_C b b1 "KL b"
KL_O=$(git rev-parse HEAD)
print -r -- a2 > a
GIT_EDIT_ACTOR=kl-1 _ST_RUN --commit --text "fixup! KL target" --after=HEAD~1 -- a
print -r -- b2 > b
GIT_EDIT_ACTOR=kl-2 _ST_RUN --commit --text "fixup! KL b" -- b
_ST_EQ "a placement and a fixup at the tip" "$RC:$(git log --format=%s | tr '\n' '|')" "0:fixup! KL b|KL b|fixup! KL target|KL target|"
mv "$(git rev-parse --git-path "objects/${KL_O:0:2}/${KL_O:2}")" "$TMP/kl-old"
GIT_EDIT_ACTOR=kl-2 _ST_RUN -s=auto
_ST_EQ "a run whose old tip is gone refuses nothing, a later one's fixup squashed by its caller" \
	"$RC:$(git log --format=%s | tr '\n' '|'):$(git show HEAD:b)" "0:KL b|fixup! KL target|KL target|:b2"
cd "$TMP/repo"
