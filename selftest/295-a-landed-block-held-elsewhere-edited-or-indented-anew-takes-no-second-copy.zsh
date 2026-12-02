# A landed block the checkout holds elsewhere as a near copy takes no second
# one, the file kept, named and recorded as for an exact copy – a line edited,
# another indentation, the landed copy with a comment more – while a method
# shaped like it, two of its lines differing, merges in
_ST_SCENARIO "\e[1;96m[295] a landed block held elsewhere edited or indented anew takes no second copy\e[0m"
local NC_X NC_V

# Prints method <variant> of the scenario's class and the blank line after it
_NC295_M () {
	# Args: <variant>
	case $1 in
		(fetch) printf '\tfetch(id) {\n\t\treturn this.request(id);\n\t}\n\n' ;;
		(list) printf '\tlist() {\n\t\treturn "list";\n\t}\n\n' ;;
		(upgrade) printf '\tstatic upgrade(url) {\n\t\tif (!url) return url;\n\t\treturn url.replace("/16/", "/64/");\n\t}\n\n' ;;
		(edited) printf '\tstatic upgrade(url) {\n\t\tif (!url) return url;\n\t\treturn url.replace("/16/", "/128/");\n\t}\n\n' ;;
		(spaces) printf '    static upgrade(url) {\n        if (!url) return url;\n        return url.replace("/16/", "/64/");\n    }\n\n' ;;
		(nested) printf '\t\tstatic upgrade(url) {\n\t\t\tif (!url) return url;\n\t\t\treturn url.replace("/16/", "/64/");\n\t\t}\n\n' ;;
		(commented) printf '\t// Upgrades a favicon URL\n\tstatic upgrade(url) {\n\t\tif (!url) return url;\n\t\treturn url.replace("/16/", "/64/");\n\t}\n\n' ;;
		(downgrade) printf '\tstatic downgrade(url) {\n\t\tif (!url) return url;\n\t\treturn url.replace("/64/", "/16/");\n\t}\n\n' ;;
	esac
}
# Writes <file> as the class holding each <variant>'s method in order
_NC295_FILE () {
	# Args: <file> <variant>...
	local F=$1 N
	shift
	{ print 'export class Drive {'; for N in "$@"; do _NC295_M "$N"; done; print '}'; } > "$F"
}

# The checkout's variant at the class end, the peer's put landing its own at the top
for NC_V in edited:upgrade spaces:upgrade nested:upgrade upgrade:commented downgrade:upgrade; do
	_ST_PZ_NEW "nc-${NC_V/:/-}"
	_NC295_FILE n.js fetch list && git add n.js && git commit -qm "NC base"
	NC_X=$(git rev-parse HEAD)
	_NC295_FILE n.js fetch list "${NC_V%%:*}"
	cp n.js "$TMP/nc-wip.js"
	_NC295_FILE "$TMP/nc-put.js" "${NC_V#*:}" fetch list
	GIT_EDIT_ACTOR=nc-peer _ST_RUN --commit --base="$NC_X" --text "NC landed" --put n.js="$TMP/nc-put.js"
	if [ "${NC_V%%:*}" = downgrade ]; then
		_ST_EQ "a method shaped like the landed one, two lines differing, merges in" \
			"$RC:$(grep -c 'static upgrade' n.js):$(grep -c 'static downgrade' n.js)" "0:1:1"
		_ST_OUT_LACKS "naming no version of it" 'own version of a block that landed'
		continue
	fi
	_ST_EQ "a block held elsewhere as $NC_V lands, the checkout keeping its file as it was" \
		"$RC:$(git show HEAD:n.js | grep -c 'static upgrade'):$(cmp -s n.js "$TMP/nc-wip.js" && print same)" "0:1:same"
	_ST_OUT_HAS "naming it" 'own version of a block that landed'
	_ST_EQ "and recording it" "$(cut -f2 .git/git-edit-unbrought 2>/dev/null)" "n.js"
done
unfunction _NC295_M _NC295_FILE
cd "$TMP/repo"
