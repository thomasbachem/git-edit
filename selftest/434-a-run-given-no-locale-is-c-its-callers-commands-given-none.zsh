# Homebrew's git asks macOS for the language on each start no locale is set for, so a run given
# none sets `LANG=C` for its own – what it runs for the caller still finds none, a re-run's too
_ST_SCENARIO "\e[1;96m[434] a run given no locale is C, its caller's commands given none\e[0m"
local LO_BIN="$TMP/lo-bin" LO_LOG="$TMP/lo-log"
mkdir -p "$LO_BIN"
# Bar git's own maintenance, run as the caller's, and the settings read for it
printf '#!/bin/sh\ncase "$*" in *maintenance*) ;; *) echo "git:${LANG-unset}" >> "%s" ;; esac\nexec "%s" "$@"\n' \
	"$LO_LOG" "$(whence -p git)" > "$LO_BIN/git"
# Notes the locale it finds as <name>, writing <message> where an editor is asked for one
printf '#!/bin/sh\necho "$1:${LANG-unset}" >> "%s"\n[ -z "$3" ] || echo "$2" > "$3"\n' "$LO_LOG" > "$TMP/lo-note"
chmod +x "$LO_BIN/git" "$TMP/lo-note"
# Runs the script under `env <arg>...`, putting into `LO_SEEN` the locale each found
_LO_RUN () {
	# Args: <env arg>... -- <arg>...
	local -a ENVS
	while [ "$1" != -- ]; do ENVS+=("$1"); shift; done
	shift
	: > "$LO_LOG"
	OUT=$(env "${ENVS[@]}" GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" "$@" </dev/null 2>&1)
	RC=$?
	LO_SEEN=$(sort -u "$LO_LOG" | tr '\n' ' ')
}
local LO_SEEN
_ST_PZ_NEW lo1
_ST_PZ_C a a1 "LO a"
printf '#!/bin/sh\nexec "%s" hook\n' "$TMP/lo-note" > .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
print a2 > a
_LO_RUN -u LANG -u LC_ALL -- --commit --text "LO b" --verify="'$TMP/lo-note' check" -- a
_ST_EQ "a pre-commit hook and a check find none" "$RC:$LO_SEEN" "0:check:unset hook:unset "
rm -f .git/hooks/pre-commit
_LO_RUN -u LANG -u LC_ALL -- --exec -- "$TMP/lo-note" exec
_ST_EQ "as does an --exec command" "$RC:$LO_SEEN" "0:exec:unset "
_LO_RUN -u LANG -u LC_ALL "PATH=$LO_BIN:$PATH" -- -M --text "LO b2" HEAD
_ST_EQ "every git the run starts reads C" "$RC:$LO_SEEN" "0:git:C "
print a3 > a
_LO_RUN -u LC_ALL LANG=en_US.UTF-8 "PATH=$LO_BIN:$PATH" -- --commit --text "LO b3" --verify="'$TMP/lo-note' check" -- a
_ST_EQ "a LANG given reaches both" "$RC:$LO_SEEN" "0:check:en_US.UTF-8 git:en_US.UTF-8 "
print a4 > a
_LO_RUN -u LANG LC_ALL=en_US.UTF-8 "PATH=$LO_BIN:$PATH" -- --commit --text "LO b4" --verify="'$TMP/lo-note' check" -- a
_ST_EQ "an LC_ALL alone leaves LANG as it was" "$RC:$LO_SEEN" "0:check:unset git:unset "
# An editor, which git starts through a stand-in
: > "$LO_LOG"
_ST_TTY LANG= LC_ALL= "GIT_EDITOR='$TMP/lo-note' editor 'LO squashed'" -- -S -m -y HEAD~1 HEAD
_ST_EQ "a message's editor finds none" "$RC:$(git log -1 --format=%s):$(sort -u "$LO_LOG")" "0:LO squashed:editor:unset"
# A race lost once, to a peer adding a file, as a re-run checks no commit alike again
# – the re-run, started in the run's place, gives its check none either
_ST_PZ_C b b1 "LO c"
cat > "$TMP/lo-race" <<SH
#!/bin/sh
"$TMP/lo-note" check
[ -e "$TMP/lo-raced" ] && exit 0
: > "$TMP/lo-raced"
T=\$({ git ls-tree refs/heads/main; printf '100644 blob %s\tpeer\n' "\$(git hash-object -w /dev/null)"; } | git mktree)
git update-ref refs/heads/main "\$(git commit-tree -p refs/heads/main -m "LO peer" "\$T")"
SH
chmod +x "$TMP/lo-race"
print b2 > b
_LO_RUN -u LANG -u LC_ALL GIT_EDIT_NO_RERUN= -- --commit --text "LO d" --verify="$TMP/lo-race" -- b
_ST_EQ "nor does a re-run's check find one" "$RC:$(git log -3 --format=%s | tr '\n' '|')$(grep -c . "$LO_LOG"):$LO_SEEN" \
	"0:LO d|LO peer|LO c|2:check:unset "
cd "$TMP/repo"
