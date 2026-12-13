# Pending fixups are found whatever `grep.*` setting the caller has, as git-edit reads
# its markers as basic regexps itself – its config pins untouched for what it runs for them:
# • `grep.patternType=fixed` in the repo's config – `--status` lists the caller's own
#   pending fixup, a bare `-s=auto` squashes it
# • The same set by the caller's `git -c`, which outranks every config file
# • A command run for the caller – an `--exec` – still reads their own setting
_ST_SCENARIO "\e[1;96m[370] pending fixups are found whatever grep config the caller set\e[0m"
_ST_PZ_NEW gp
git config grep.patternType fixed
_ST_PZ_C a a1 "GP target"
print a2 > a
GIT_EDIT_ACTOR=gp _ST_RUN --commit --text "fixup! GP target" -- a
GIT_EDIT_ACTOR=gp _ST_RUN --status
_ST_OUT_HAS "--status lists the caller's pending fixup under grep.patternType=fixed" \
	"Pending fixups on main, unpushed: 1 – 1 of them yours"
GIT_EDIT_ACTOR=gp _ST_RUN -s=auto
_ST_EQ "a bare -s=auto squashes it" "$RC:$(git log --format=%s | tr '\n' '|'):$(git show HEAD:a)" "0:GP target|:a2"
# The caller's `git -c`, past the pins git-edit's selftest itself runs under
_ST_PZ_NEW gp-c
_ST_PZ_C a a1 "GP target"
print a2 > a
git commit -qam "squash! GP target" -m "GP note"
GIT_CONFIG_PARAMETERS="${GIT_CONFIG_PARAMETERS:+$GIT_CONFIG_PARAMETERS }'grep.patternType=fixed'" _ST_RUN -s=auto
_ST_EQ "one set by git -c is read past too" \
	"$RC:$(git log --format=%s | tr '\n' '|'):$(git log -1 --format=%b)" "0:GP target|:GP note"
# Pinned on its own `--grep`s alone – an `--exec` command still sees the caller's
_ST_PZ_NEW gp-exec
git config grep.patternType fixed
_ST_PZ_C a a1 "GP target"
_ST_RUN --exec -- sh -c 'git config --get grep.patternType > "$1"' sh "$TMP/gp-seen"
_ST_EQ "an --exec command reads the caller's own grep.patternType" "$RC:$(cat "$TMP/gp-seen" 2>/dev/null)" "0:fixed"
cd "$TMP/repo"
