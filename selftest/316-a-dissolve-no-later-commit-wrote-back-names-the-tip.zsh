# A fold dissolving where no later commit wrote the lines back – a repeated line reordered later
# comes back blamed to the target – names committing that part at the tip, landing as printed
_ST_SCENARIO "\e[1;96m[316] a dissolve no later commit wrote back names the tip\e[0m"
local NT_T NT_CMD
local NT_FN="git () { if [ \"\$1\" = edit ]; then shift; GIT_EDIT_NO_AUTO_OPEN=1 ${(qq)SELF} \"\$@\"; else command git \"\$@\"; fi; }"
_ST_PZ_NEW nt
print head > f && git add f && git commit -qm "NT root"
print -l x "{" l2 y x x > f && git commit -qam "NT target"
NT_T=$(git rev-parse HEAD)
print -l x "{" l2 x y x > f && git commit -qam "NT later"
print g > g && git add g && git commit -qm "NT other"
print -l x "{" l2 y x > f
_ST_RUN --amend-into="$NT_T" --whole -- f
_ST_EQ "a fold whose lines come back blamed to its target refuses" "$RC:$(git log -1 --format=%s)" "1:NT other"
_ST_OUT_HAS "naming the commit at the tip" "^  Commit that part at the tip instead – 'git edit --commit --text <msg> -- f'"
_ST_OUT_HAS "its trailer too" "^git-edit: error – .* – commit that part at the tip instead$"
NT_CMD=$(print -r -- "$OUT" | sed -n "s/^  Commit that part at the tip instead – '\(.*\)' – only its lines.*/\1/p")
OUT=$(sh -c "$NT_FN; ${NT_CMD//<msg>/NT\ at\ tip}" </dev/null 2>&1)
RC=$?
_ST_EQ "which, run as printed, lands it" "$RC:$(git show HEAD:f | tr '\n' ' '):$(git log -1 --format=%s)" "0:x { l2 y x :NT at tip"
cd "$TMP/repo"
