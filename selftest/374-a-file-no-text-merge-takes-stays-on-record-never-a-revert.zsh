# A file no text merge takes – here a `-merge` one – keeps its edits as changes to what landed,
# never as a staged revert, and is kept on record, as no sync brought it along:
# • Edited in place, its entry takes what landed
# • Staged as neither side has it, its staging stays, named
# • Renamed, its new path takes what landed, the edits left untracked at the old one
_ST_SCENARIO "\e[1;96m[374] a file no text merge takes stays on record, never a revert\e[0m"
local NM_F NM_DROP NM_STAGED

_ST_PZ_NEW nm
print -r -- '*.lock -merge' > .gitattributes
for NM_F in a.lock s.lock; do print -l dep{1..12} > "$NM_F"; done
git add -A && git commit -qm "NM base"
for NM_F in a.lock s.lock; do sed 's/^dep2$/dep2-new/' "$NM_F" > "$NM_F.new" && mv "$NM_F.new" "$NM_F"; done
git commit -qam "NM regenerate"
NM_DROP=$(git rev-parse HEAD)
print o > o.txt && git add o.txt && git commit -qm "NM other"
for NM_F in a.lock s.lock; do sed 's/^dep11$/dep11-mine/' "$NM_F" > "$NM_F.new" && mv "$NM_F.new" "$NM_F"; done
git add s.lock
NM_STAGED=$(git rev-parse :s.lock)
_ST_RUN -d "$NM_DROP"
_ST_EQ "a drop under edits no text merge takes lands" "$RC" "0"
_ST_OUT_HAS "naming one edited in place" 'no merge could take them onto: a\.lock (no text merge)$'
_ST_EQ "its entry taking what landed" "$(git rev-parse :a.lock)" "$(git rev-parse HEAD:a.lock)"
_ST_OUT_HAS "naming one staged as neither side has it" 's\.lock – no text merge, staged as neither side has it'
_ST_EQ "its staging kept" "$(git rev-parse :s.lock)" "$NM_STAGED"
_ST_EQ "both kept on record" "$(cut -f2 "$(git rev-parse --git-path git-edit-unbrought)" 2>/dev/null | sort | tr '\n' ' ')" "a.lock s.lock "

_ST_PZ_NEW nm-mv
print -r -- '*.lock -merge' > .gitattributes
print -l dep{1..12} > a.lock && git add -A && git commit -qm "NM base"
git mv a.lock b.lock && sed 's/^dep2$/dep2-new/' b.lock > b.lock.new && mv b.lock.new b.lock && git commit -qam "NM rename"
NM_DROP=$(git rev-parse HEAD)
print o > o.txt && git add o.txt && git commit -qm "NM other"
sed 's/^dep11$/dep11-mine/' b.lock > b.lock.new && mv b.lock.new b.lock
_ST_RUN -d "$NM_DROP"
_ST_EQ "a drop renaming back a file no text merge takes lands" "$RC" "0"
_ST_OUT_HAS "naming it, the edits left at the old path" 'b\.lock → a\.lock – no text merge, the edits left at b\.lock'
_ST_EQ "its new path as it landed" "$(cmp -s a.lock <(git show HEAD:a.lock) && echo landed)" "landed"
_ST_EQ "the edits at the old path, untracked" "$(sed -n '2p;11p' b.lock | tr '\n' ' '):$(git ls-files b.lock)" "dep2-new dep11-mine :"
_ST_EQ "no staged revert of the rename" "$(git diff --cached --name-only HEAD | tr '\n' ' ')" ""
cd "$TMP/repo"
