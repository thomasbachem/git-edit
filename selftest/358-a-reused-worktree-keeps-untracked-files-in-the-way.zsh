# A reused `-C` worktree keeps an untracked file where the commit the run starts from has a path
# – never stored, the reset there lost it for good while the run still ended ok:
# • One at a file of the commit's, at a directory of its or under a file of its refuses, naming
#   each – in the default path too, and spelled in another case where the filesystem folds it
# • One at no path of the commit's stays and the run lands, as does an ignored one, which git
#   itself treats as expendable
# • One at a path only a commit the replay passes has is git's replay's to refuse
_ST_SCENARIO "\e[1;96m[358] a reused worktree keeps untracked files in the way\e[0m"
local UW_P UW_D UW_T

_ST_PZ_NEW uw
print -r -- 'ign*' > .gitignore && git add .gitignore && _ST_PZ_C a.txt a "UW A"
mkdir g && print -r -- g > g/f && print -r -- h > h && print -r -- tracked > ign.txt && git add -f g h ign.txt && _ST_PZ_C d.txt d "UW D"
_ST_PZ_C e.txt e "UW E"
UW_P=$TMP/uw-wt
rm -rf "$UW_P" && git worktree add -q --detach "$UW_P" HEAD~2
print -r -- precious > "$UW_P/d.txt"
UW_T=$(git rev-parse HEAD)
_ST_RUN -C "$UW_P" -d -y HEAD
_ST_EQ "an untracked file where the start commit has one refuses, the branch unmoved" "${RC}:$(git rev-parse HEAD)" "1:$UW_T"
_ST_OUT_HAS "naming it" "holds untracked files where [0-9a-f]* has its own, which a reset there would overwrite: d.txt – nothing ran"
_ST_EQ "the file kept as it was" "$(cat "$UW_P/d.txt")" "precious"
# A file under one the commit has, and one where the commit has a directory
rm "$UW_P/d.txt" && mkdir "$UW_P/h" && print -r -- mine > "$UW_P/h/x" && print -r -- mine > "$UW_P/g"
_ST_RUN -C "$UW_P" -d -y HEAD
_ST_EQ "a file under the commit's file or in place of its directory refuses" "${RC}:$(git rev-parse HEAD)" "1:$UW_T"
_ST_OUT_HAS "naming both" "would overwrite: g, h/x – nothing ran"
_ST_EQ "both kept" "$(cat "$UW_P/g" "$UW_P/h/x" | tr '\n' ' ')" "mine mine "
rm -r "$UW_P/g" "$UW_P/h"
if [ "$(git config --type=bool core.ignorecase)" = true ]; then
	print -r -- mine > "$UW_P/D.TXT"
	_ST_RUN -C "$UW_P" -d -y HEAD
	_ST_EQ "one spelled in another case refuses where the filesystem folds it" "${RC}:$(git rev-parse HEAD):$(cat "$UW_P/D.TXT")" "1:$UW_T:mine"
	_ST_OUT_HAS "naming it as spelled" "would overwrite: D.TXT – nothing ran"
	rm "$UW_P/D.TXT"
fi
# One the commit has no path at stays, an ignored one gives way – an older git reads an ignored
# one in `reset --keep`'s way as untracked and refuses, kept, the run landing once it is gone
local UW_PROBE=$TMP/uw-probe UW_IGN_GIVES=""
git init -q "$UW_PROBE" && print -r -- 'i*' > "$UW_PROBE/.gitignore" && print -r -- a > "$UW_PROBE/i" && \
	git -C "$UW_PROBE" add .gitignore && git -C "$UW_PROBE" add -f i && git -C "$UW_PROBE" -c user.name=P -c user.email=p@x.invalid commit -qm a && \
	git -C "$UW_PROBE" rm -q --cached i && git -C "$UW_PROBE" -c user.name=P -c user.email=p@x.invalid commit -qm b && \
	print -r -- b > "$UW_PROBE/i" && git -C "$UW_PROBE" reset -q --keep HEAD~1 2>/dev/null && UW_IGN_GIVES=1
print -r -- notes > "$UW_P/notes.txt" && print -r -- old > "$UW_P/ign.txt"
_ST_RUN -C "$UW_P" -d -y HEAD
if [ -z "$UW_IGN_GIVES" ]; then
	_ST_EQ "where git takes an ignored file for an untracked one, the run refuses" "${RC}:$(git rev-parse HEAD):$(cat "$UW_P/ign.txt")" "1:$UW_T:old"
	_ST_OUT_HAS "in git's own words" "Untracked working tree file 'ign.txt' would be overwritten"
	rm "$UW_P/ign.txt"
	_ST_RUN -C "$UW_P" -d -y HEAD
fi
_ST_EQ "an untracked file in no way and an ignored one let the run land" "${RC}:$(git log --format=%s | tr '\n' '|')" "0:UW D|UW A|"
_ST_EQ "the one in no way kept, the ignored one the commit's" "$(cat "$UW_P/notes.txt" "$UW_P/ign.txt" | tr '\n' ' ')" "notes tracked "

# The default path, which a run made, refuses the same
_ST_PZ_C f.txt f "UW F" && _ST_PZ_C k.txt k "UW K"
_ST_RUN -C -d -y HEAD
_ST_EQ "a run makes the default path" "${RC}:$(git log -1 --format=%s)" "0:UW F"
UW_D=$(git rev-parse --show-toplevel).git-edit
_ST_PZ_C hh.txt hh "UW H" && _ST_PZ_C i.txt i "UW I"
print -r -- precious > "$UW_D/hh.txt"
UW_T=$(git rev-parse HEAD)
_ST_RUN -C -d -y HEAD
_ST_EQ "an untracked file in the way in the default path refuses" "${RC}:$(git rev-parse HEAD):$(cat "$UW_D/hh.txt")" "1:$UW_T:precious"
_ST_OUT_HAS "naming it" "would overwrite: hh.txt – nothing ran"
rm "$UW_D/hh.txt"

# One at a path only a commit the replay passes has: the reset leaves it, git's replay keeps it
_ST_PZ_C j.txt j "UW J" && git rm -q j.txt && git commit -qm "UW J gone" && _ST_PZ_C l.txt l "UW L"
rm -rf "$UW_P" && git worktree prune && git worktree add -q --detach "$UW_P" HEAD~4
print -r -- mine > "$UW_P/j.txt"
UW_T=$(git rev-parse HEAD)
_ST_RUN -C "$UW_P" -d -y HEAD~1
_ST_EQ "one only a replayed commit has is kept, the branch unmoved" "${RC}:$(git rev-parse HEAD):$(cat "$UW_P/j.txt")" "1:$UW_T:mine"
_ST_OUT_HAS "nothing applied" "Nothing was applied – the branch is as it was"
cd "$TMP/repo"
