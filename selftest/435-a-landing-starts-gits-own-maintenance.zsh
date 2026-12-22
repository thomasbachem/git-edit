# A landing ends by starting git's auto maintenance, as `git commit` does:
# • Once per landing, without git-edit's config pins, by the settings git asks
# • Never before git 2.98, nor where the run moved nothing
_ST_SCENARIO "\e[1;96m[435] a landing starts git's own maintenance\e[0m"
local MA_BIN="$TMP/ma-bin" MA_LOG="$TMP/ma-log" MA_GIT=$(whence -p git) MA_N MA_T
mkdir -p "$MA_BIN" "$TMP/ma-home"
# A git of the version `MA_VER` names, noting each maintenance started and the pins it came with
cat > "$MA_BIN/git" <<SH
#!/bin/sh
case \$1 in
	--version)   echo "git version \$MA_VER"; exit ;;
	maintenance) echo "\$*\${GIT_CONFIG_PARAMETERS:+ under \$GIT_CONFIG_PARAMETERS}" >> "$MA_LOG"; exit ;;
esac
exec "$MA_GIT" "\$@"
SH
chmod +x "$MA_BIN/git"
# Runs the script on that git with no config but the repo's and `MA_PINS`,
# as the suite's own pins would pass for a caller's – puts what it started into `MA_GOT`
_MA_RUN () {
	# Args: <version> <arg>...
	: > "$MA_LOG"
	OUT=$(env -u GIT_CONFIG_PARAMETERS ${MA_PINS:+"GIT_CONFIG_PARAMETERS=$MA_PINS"} "MA_VER=$1" "PATH=$MA_BIN:$PATH" \
		"HOME=$TMP/ma-home" "XDG_CONFIG_HOME=$TMP/ma-home" GIT_CONFIG_GLOBAL=/dev/null GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" "${@:2}" </dev/null 2>&1)
	RC=$?
	MA_GOT=$(<"$MA_LOG")
}
local MA_GOT MA_PINS="" MA_WANT="maintenance run --auto --quiet"
_ST_PZ_NEW ma1
_ST_PZ_C a a1 "MA a" && _ST_PZ_C a a2 "MA b"
for MA_N in "2.97.1:" "2.98.0:$MA_WANT --detach" "3.1.0:$MA_WANT --detach"; do
	_MA_RUN ${MA_N%%:*} -M --text "MA on ${MA_N%%:*}" HEAD
	_ST_EQ "a landing on git ${MA_N%%:*}" "$RC:$MA_GOT" "0:${MA_N#*:}"
done
_ST_OUT_HAS "its trailer last" "^git-edit: ok – refs/heads/main moved "
# The settings a `git commit` asks, `gc.auto` only where `maintenance.auto` is unset
for MA_N in "maintenance.auto=false:" "gc.auto=0:" "gc.auto=0 maintenance.auto=true:$MA_WANT --detach" \
		"gc.auto=5:$MA_WANT --detach" "maintenance.autoDetach=false:$MA_WANT --no-detach" \
		"gc.autoDetach=false:$MA_WANT --no-detach" "gc.autoDetach=false maintenance.autoDetach=true:$MA_WANT --detach"; do
	for MA_T in ${=MA_N%%:*}; do git config "${MA_T%%=*}" "${MA_T#*=}"; done
	_MA_RUN 2.98.0 -M --text "MA under ${MA_N%%:*}" HEAD
	_ST_EQ "under ${MA_N%%:*}" "$RC:$MA_GOT" "0:${MA_N#*:}"
	for MA_T in ${=MA_N%%:*}; do git config --unset "${MA_T%%=*}"; done
done
MA_PINS="'maintenance.auto=false'"
_MA_RUN 2.98.0 -M --text "MA under -c" HEAD
_ST_EQ "a caller's own -c counts" "$RC:$MA_GOT" "0:"
MA_PINS="'color.ui=never'"
_MA_RUN 2.98.0 -M --text "MA with -c" HEAD
_ST_EQ "and goes along alone" "$RC:$MA_GOT" "0:$MA_WANT --detach under $MA_PINS"
MA_PINS=""
# Nothing moved – a pause, its status and its abort, a refusal
_MA_RUN 2.98.0 -d -y HEAD~1
_ST_EQ "a pause starts none" "$RC:$MA_GOT" "2:"
_MA_RUN 2.98.0 --abort
_ST_EQ "nor does its abort" "$RC:$MA_GOT" "0:"
_MA_RUN 2.98.0 -M --text "MA none" 0123456789
_ST_EQ "nor a refusal" "$RC:$MA_GOT" "1:"
# What it starts keeps no descriptor of the run's, which a caller's pipe would wait on
printf '#!/bin/sh\ncase $1 in\n\t--version) echo "git version 2.98.0"; exit ;;\n\tmaintenance) sleep 20 & echo $! > "%s"; exit ;;\nesac\nexec "%s" "$@"\n' "$MA_LOG" "$MA_GIT" > "$MA_BIN/git"
print a3 > a
MA_N=$SECONDS
_MA_RUN 2.98.0 --commit --text "MA piped" -- a
_ST_EQ "a caller's pipe ends with the run" "$RC:$(( SECONDS - MA_N < 15 )):$(kill "$MA_GOT" 2>/dev/null && echo running)" "0:1:running"
# The real thing, where this git is new enough
if [[ "$(git --version)" =~ '^git version ([0-9]+)\.([0-9]+)' ]] && (( match[1] > 2 || match[2] >= 98 )); then
	git config maintenance.auto true && git config maintenance.autoDetach false && git config maintenance.geometric-repack.auto -1
	OUT=$(env -u GIT_CONFIG_PARAMETERS GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" -M --text "MA packed" HEAD </dev/null 2>&1)
	RC=$?
	_ST_EQ "a landing due for it packs the repo" "$RC:$(git count-objects -v | grep '^count: ')" "0:count: 0"
fi
cd "$TMP/repo"
