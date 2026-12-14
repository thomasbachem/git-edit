# A change the diff can place anywhere in a run of repeated lines is held wherever it sits there:
# • Edits holding a peer's drop of one of two adjacent copies, their diff removing the other,
#   take the entry alone, nothing named or recorded – and commit whole as they are
# • Edits removing a copy past the run's end, beside it, still conflict, kept on record
_ST_SCENARIO "\e[1;96m[419] a change sliding in a run of repeats is held wherever it sits\e[0m"
local SR_X

_ST_PZ_NEW sr-held
print -l a Z b c > f && git add f && git commit -qm "SR base"
print -l a Z Z b c > f && git commit -qam "SR add Z"
SR_X=$(git rev-parse HEAD)
# The drop diffs as removing the second Z, these edits as removing the first
print -l A Z b c > f
GIT_EDIT_ACTOR=sr-peer _ST_RUN -d "$SR_X"
_ST_EQ "a drop its edits hold already, at the other copy, lands" "$RC:$(git rev-parse :f)" "0:$(git rev-parse HEAD:f)"
_ST_OUT_LACKS "naming no conflict" 'conflict with what landed'
_ST_EQ "the file as it was" "$(print -l $(<f))" "$(print -l A Z b c)"
_ST_EQ "on no record" "$([ -s "$(git rev-parse --git-path git-edit-unbrought)" ] && echo kept)" ""
GIT_EDIT_ACTOR=sr-self _ST_RUN --commit --text "SR mine" -- f
_ST_EQ "committed whole past that peer's drop, it lands as it is" "$RC:$(git show HEAD:f | tr '\n' ' ')" "0:A Z b c "

_ST_PZ_NEW sr-past
print -l a Z b Z c > f && git add f && git commit -qm "SR base"
print -l a Z Z b Z c > f && git commit -qam "SR add Z"
SR_X=$(git rev-parse HEAD)
# Both copies of the run kept, the one past `b` removed beside it
print -l a Z Z B c > f
_ST_RUN -d "$SR_X"
_ST_EQ "a drop under edits beside the run lands" "$RC" "0"
_ST_OUT_HAS "naming them as conflicting, a copy past the run no stand-in for its own" 'conflict with what landed.*: f$'
_ST_EQ "the file as it was" "$(print -l $(<f))" "$(print -l a Z Z B c)"
_ST_EQ "and kept on record" "$(cut -f2 "$(git rev-parse --git-path git-edit-unbrought)" 2>/dev/null)" "f"
cd "$TMP/repo"
