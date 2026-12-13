# An edit pause's `--continue --text` giving the message its commit has, as the amend writes it,
# changes nothing:
# • With the worktree untouched it refuses as nothing to amend, the branch and pause as they were
# • A terminal's resume of a pause awaiting the editor alike, the message given standing in for it
# • A message that differs or an edit beside it amends
_ST_SCENARIO "\e[1;96m[383] an edit resume giving the message it has rewrites nothing\e[0m"
local NT_TIP NT_WT
_ST_PZ_NEW nt
_ST_PZ_C a.txt a "NT A"
print -r -- b > b.txt && git add b.txt && git commit -qm $'NT B\n\nIts body'
_ST_PZ_C c.txt c "NT C"
NT_TIP=$(git rev-parse HEAD)
_ST_RUN HEAD~1
NT_WT=$(_ST_PZ_WT)
_ST_RUN --continue --text $'NT B\n\nIts body'
_ST_EQ "the message it has, nothing edited, refuses with the branch unmoved" "$RC:$(git rev-parse HEAD)" "1:$NT_TIP"
_ST_OUT_HAS "as nothing to amend" "Nothing to amend – no changes in the worktree, and the commit's message already reads as --text gives it"
_ST_RUN --continue --text $'NT B\n\nIts body\n'
_ST_EQ "as does it with the last newline the amend would add" "$RC:$(git rev-parse HEAD)" "1:$NT_TIP"
_ST_RUN --continue --subject "NT B"
_ST_EQ "as does the subject it has" "$RC:$(git rev-parse HEAD)" "1:$NT_TIP"
_ST_RUN --continue --text "NT B"
_ST_EQ "while one dropping its body rewords" "$RC:$(git log -1 --format=%B HEAD~1)" "0:NT B"
_ST_EQ "the commit above as it was" "$(git log -1 --format=%s):$(git rev-parse 'HEAD^{tree}')" "NT C:$(git rev-parse "$NT_TIP^{tree}")"
_ST_RUN HEAD~1
NT_WT=$(_ST_PZ_WT)
print -r -- b2 > "${NT_WT:-$ST_NO_WT}/b.txt"
_ST_RUN --continue --text "NT B"
_ST_EQ "and an edit beside the message it has amends" "$RC:$(git show HEAD~1:b.txt):$(git log -1 --format=%B HEAD~1)" "0:b2:NT B"
# A pause asking for the editor takes the message given instead, so on a terminal too
NT_TIP=$(git rev-parse HEAD)
_ST_TTY_START -- -m HEAD~1
if _ST_TTY_AT 'Make your changes in'; then
	zpty -wn ST_TTY $'\e[A'
	_ST_TTY_AT 'Press Enter to continue' && zpty -wn ST_TTY q
fi
_ST_TTY_END
_ST_EQ "a terminal's edit awaiting the editor pauses" "$RC:$(git rev-parse HEAD)" "2:$NT_TIP"
_ST_TTY_START -- --continue --text "NT B"
_ST_TTY_AT 'to leave it paused' && zpty -wn ST_TTY q
_ST_TTY_END
_ST_EQ "and its terminal resume giving the message it has refuses alike" "$RC:$(git rev-parse HEAD)" "2:$NT_TIP"
_ST_OUT_HAS "as nothing to amend" "Nothing to amend – no changes in the worktree, and the commit's message already reads as --text gives it"
_ST_RUN --abort
cd "$TMP/repo"
