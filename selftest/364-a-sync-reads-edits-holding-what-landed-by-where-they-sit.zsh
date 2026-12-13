# A sync reads edits as holding what landed by where they sit, never by their text alone:
# • Edits on the old content beside a dropped line, its text removed elsewhere too, still conflict
#   – named with their merge, the file as it was, its entry on what landed, kept on record
# • Edits holding the drop already, beside its line, take the entry alone, nothing named
# • A landing that can't sync names such edits on the old content as taking it back
_ST_SCENARIO "\e[1;96m[364] a sync reads edits holding what landed by where they sit\e[0m"
local HM_X HM_OLD HM_NEW HM_UF

_ST_PZ_NEW hm-old
print -l a1 b1 b2 b3 Z c1 > f && git add f && git commit -qm "HM base"
print -l a1 Z b1 b2 b3 Z c1 > f && git commit -qam "HM add Z"
HM_X=$(git rev-parse HEAD)
print -l A1 Z b1 b2 b3 c1 > f
_ST_RUN -d "$HM_X"
_ST_EQ "a drop under edits on its old content lands" "$RC" "0"
_ST_OUT_HAS "naming them as conflicting, the later Z's removal no stand-in for the dropped one's" 'conflict with what landed.*: f$'
_ST_OUT_HAS "with their merge" 'git merge-file -- f '
_ST_EQ "the file as it was" "$(print -l $(<f))" "$(print -l A1 Z b1 b2 b3 c1)"
_ST_EQ "its entry on what landed" "$(git rev-parse :f)" "$(git rev-parse HEAD:f)"
HM_UF=$(git rev-parse --git-path git-edit-unbrought)
_ST_EQ "and kept on record" "$(cut -f2 "$HM_UF" 2>/dev/null)" "f"

_ST_PZ_NEW hm-new
print -l a1 b1 b2 b3 Z c1 > f && git add f && git commit -qm "HM base"
print -l a1 Z b1 b2 b3 Z c1 > f && git commit -qam "HM add Z"
HM_X=$(git rev-parse HEAD)
print -l A1 b1 b2 b3 Z c1 > f
_ST_RUN -d "$HM_X"
_ST_EQ "a drop its edits hold already, beside its line, lands" "$RC:$(git rev-parse :f)" "0:$(git rev-parse HEAD:f)"
_ST_OUT_LACKS "naming no conflict" 'conflict with what landed'
_ST_EQ "the file as it was, its edit alone a change" "$(git diff HEAD -- f | grep '^[-+][^-+]' | tr '\n' ' ')" "-a1 +A1 "
_ST_EQ "on no record" "$([ -s "$(git rev-parse --git-path git-edit-unbrought)" ] && echo kept)" ""

_ST_PZ_NEW hm-guard
print -l h1 h2 h3 h1 > g && print -l k1 k2 k3 > k && git add g k && git commit -qm "HM base"
HM_OLD=$(git rev-parse HEAD)
git checkout -qb hm-side
print -l H1 h2 h3 h1 > g && print -l K1 k2 k3 > k && git commit -qam "HM landing"
HM_NEW=$(git rev-parse HEAD)
git checkout -q main
# Beside the landed line on the old content, its rewrite made on another line of the same text
print -l h1 H2 h3 H1 > g
# Beside it on the new content
print -l K1 K2 k3 > k
_ST_RUN_UNSYNCED --exec --base="$HM_OLD" --no-verify -- git reset -q --hard "$HM_NEW"
_ST_EQ "a landing that can't sync lands" "$RC:$(git rev-parse HEAD)" "0:$HM_NEW"
_ST_OUT_HAS "naming edits beside its line on the old content as taking it back" 'back there: g$'
_ST_OUT_HAS "never those on the new content" 'your own): k$'
cd "$TMP/repo"
