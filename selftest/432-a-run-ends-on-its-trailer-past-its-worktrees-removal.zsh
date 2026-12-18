# A run removing the worktree it stands in starts nothing more there, where an `sh`
# script, as an agent's `rm` stand-in is, warns past the trailer – a squash's resume
# past a failing gate, and an abort run from inside the pause worktree
_ST_SCENARIO "\e[1;96m[432] a run ends on its trailer past its worktree's removal\e[0m"
# An `rm` saying it started in a removed directory – by an empty `pwd -P`, dash's exiting 0 there
mkdir -p "$TMP/cw-bin"
{
	print -r -- '#!/bin/sh'
	print -r -- '[ -n "$(pwd -P 2>/dev/null)" ] || echo "rm: started in a removed directory" >&2'
	print -r -- 'exec /bin/rm "$@"'
} > "$TMP/cw-bin/rm"
chmod +x "$TMP/cw-bin/rm"
_ST_PZ_NEW cw
git config notes.rewriteRef 'refs/notes/*'
_ST_PZ_C a a1 "CW gated"
git notes --ref=cw add -m "CW meta" HEAD
_ST_PZ_C b b1 "CW after"
print a2 > a && git commit -qam "amend! CW gated" -m "CW gated reworded"
PATH="$TMP/cw-bin:$PATH" _ST_RUN -s=auto HEAD --verify="test -f '$TMP/cw-gate-ok'"
_ST_EQ "a failing gate pauses the squash" "$RC:$(git log -1 --format=%s HEAD)" "2:amend! CW gated"
: > "$TMP/cw-gate-ok"
PATH="$TMP/cw-bin:$PATH" _ST_RUN --continue
_ST_EQ "its resume lands" "$RC:$(git log --format=%s | tr '\n' '|'):$(git show HEAD~1:a)" "0:CW after|CW gated reworded|:a2"
_ST_OUT_LACKS "starting nothing in the worktree it removed" "started in a removed directory"
_ST_OUT_HAS "its trailer last" "^git-edit: ok – refs/heads/main moved "
# An abort run from inside the pause worktree it removes steps out of it first
local CW_WT
_ST_PZ_NEW cw-abort
_ST_PZ_C a a1 "CWA a" && _ST_PZ_C b b1 "CWA b"
_ST_RUN HEAD~1
CW_WT=$(_ST_PZ_WT)
cd "$CW_WT"
PATH="$TMP/cw-bin:$PATH" _ST_RUN --abort
cd "$TMP/pz-cw-abort"
_ST_EQ "an abort from inside the pause worktree removes it" "$RC:$([ -e "$CW_WT" ] && echo kept)" "0:"
_ST_OUT_LACKS "starting nothing there once it is gone" "started in a removed directory"
_ST_OUT_HAS "its trailer last" "^git-edit: ok – refs/heads/main unchanged"
cd "$TMP/repo"
