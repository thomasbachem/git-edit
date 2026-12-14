# A binary edited on what a peer landed through the checkout lands past commits made
# there since, a commit or an amend leaving its files as they were – while a switch
# away and back, which rewrites them, still leaves nothing showing what it was built on
_ST_SCENARIO "\e[1;96m[420] a binary built on a landing lands past commits made in the checkout\e[0m"

# Makes and enters repo <name>: `b.bin` and `o`, and a peer's whole commit of the checkout's
# `b.bin`, edited there – its sync's mark showing the checkout brought past it
_BC420_REPO () {
	# Args: <name>
	_ST_PZ_NEW "$1"
	printf 'BIN\0v1\0' > b.bin && print x > o && git add b.bin o && git commit -qm "BC base"
	printf 'BIN\0v2\0' > b.bin
	GIT_EDIT_ACTOR=bc-peer _ST_RUN --commit --text "BC peer" -- b.bin
}
export GIT_EDIT_ACTOR=bc-self

_BC420_REPO bc-commit
print y > o && git commit -qam "BC plain"
printf 'BIN\0v2-mine\0' > b.bin
_ST_RUN --commit --text "BC mine" -- b.bin
_ST_EQ "a binary edited on what landed, past a plain commit, lands" "$RC:$(git show HEAD:b.bin | tr '\0' ' ')" "0:BIN v2-mine "

_BC420_REPO bc-amend
print y > o && git commit -qam "BC plain" && print z > o && git commit -q --amend -am "BC amended"
printf 'BIN\0v2-mine\0' > b.bin
_ST_RUN --commit --text "BC mine" -- b.bin
_ST_EQ "as does one past an amend" "$RC:$(git show HEAD:b.bin | tr '\0' ' ')" "0:BIN v2-mine "

_BC420_REPO bc-switch
print y > o && git commit -qam "BC plain"
printf 'BIN\0v2-mine\0' > b.bin
git checkout -q -b bc-side && git checkout -q main
_ST_RUN --commit --text "BC mine" -- b.bin
_ST_EQ "while one past a switch away and back refuses" "$RC:$(git show HEAD:b.bin | tr '\0' ' ')" "1:BIN v2 "
_ST_OUT_HAS "naming nothing showing what it was built on" "b\.bin – bc-peer's commit run .*, nothing showing the binary you took was built on what landed"
export GIT_EDIT_ACTOR=
unfunction _BC420_REPO
cd "$TMP/repo"
