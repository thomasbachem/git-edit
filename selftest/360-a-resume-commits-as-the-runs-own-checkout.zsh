# A resume commits and signs as the checkout that started the run, as the first run does – the
# identity and signing key its `onbranch` include gives, never the main worktree's:
# • A drop's, a move's and a placed `--commit`'s pause, each resumed from the linked worktree
# • A drop's resumed from the main worktree, and one whose pause predates the recorded checkout
# • A pause taken in the main worktree resumes as that one's still
_ST_SCENARIO "\e[1;96m[360] a resume commits as the run's own checkout\e[0m"
local ID_FEAT=$TMP/id-feat ID_C1 ID_C2

# A gpg stand-in writing the key it was asked for into the signature
print -l '#!/bin/sh' 'cat >/dev/null' 'echo >&2' 'echo "[GNUPG:] SIG_CREATED D 1 8 00 1 X" >&2' \
	"printf -- '-----BEGIN PGP SIGNATURE-----\\n\\nkey=%s\\n-----END PGP SIGNATURE-----\\n' \"\$3\"" > "$TMP/id-gpg"
chmod +x "$TMP/id-gpg"
# Prints the committer and signing key of <n> commits from the tip
_S360_IDS () {
	local C
	for C in $(git rev-list -n "$1" HEAD); do
		print -rn -- "$(git log -1 --format=%ce "$C"):$(git cat-file commit "$C" | sed -n 's/^ key=//p') "
	done
}
# Makes a repo whose main and feat checkouts each read their own identity and key,
# feat holding c1 to c3 – c2 conflicting once c1 is gone or comes after it
_S360_NEW () {
	_ST_PZ_NEW "$1"
	printf '[user]\n\temail = main-id@x.invalid\n\tsigningkey = MAINKEY\n' > "$TMP/id-main.inc"
	printf '[user]\n\temail = feat-id@x.invalid\n\tsigningkey = FEATKEY\n' > "$TMP/id-feat.inc"
	git config includeIf.onbranch:main.path "$TMP/id-main.inc"
	git config includeIf.onbranch:feat.path "$TMP/id-feat.inc"
	git config commit.gpgSign true && git config gpg.program "$TMP/id-gpg"
	print -l 1 2 > f && git add f && git commit -qm "ID base"
	rm -rf "$ID_FEAT" && git worktree add -q -b feat "$ID_FEAT" 2>/dev/null && cd "$ID_FEAT" || return 1
	print -l 1 2 a > f && git commit -qam "ID c1"
	print -l 1 2 a b > f && git commit -qam "ID c2"
	print x > g && git add g && git commit -qm "ID c3"
	ID_C1=$(git rev-parse HEAD~2) ID_C2=$(git rev-parse HEAD~1)
}

# A drop resumed in the linked worktree
_S360_NEW id1
_ST_RUN -d HEAD~2
_ST_EQ "a drop in the linked worktree pauses" "$RC" "2"
_ST_RESOLVE "$(_ST_PZ_WT)" f $'1\n2\nb'
_ST_RUN --continue
_ST_EQ "its resume commits and signs as the linked worktree's" "$RC:$(_S360_IDS 2)" "0:feat-id@x.invalid:FEATKEY feat-id@x.invalid:FEATKEY "

# A move, its stop left for the hand
_S360_NEW id2
GIT_EDIT_NO_SELF_RESOLVE=1 _ST_RUN --move="$ID_C2" --before="$ID_C1"
_ST_EQ "a move pauses" "$RC" "2"
_ST_RESOLVE "$(_ST_PZ_WT)" f $'1\n2\nb'
GIT_EDIT_NO_SELF_RESOLVE=1 _ST_RUN --continue
[ "$RC" = 2 ] && _ST_RESOLVE "$(_ST_PZ_WT)" f $'1\n2\na\nb' && GIT_EDIT_NO_SELF_RESOLVE=1 _ST_RUN --continue
_ST_EQ "its resume does too" "$RC:$(git log -3 --format=%s | tr '\n' '|'):$(_S360_IDS 3)" \
	"0:ID c3|ID c1|ID c2|:feat-id@x.invalid:FEATKEY feat-id@x.invalid:FEATKEY feat-id@x.invalid:FEATKEY "

# A new commit placed where its change conflicts
_S360_NEW id3
print -l 1 2 a b z > f
_ST_RUN --commit --text "ID placed" --after="$ID_C1" -- f
_ST_EQ "a placed --commit pauses" "$RC" "2"
_ST_RESOLVE "$(_ST_PZ_WT)" f $'1\n2\na\nz'
_ST_RUN --continue
[ "$RC" = 2 ] && _ST_RESOLVE "$(_ST_PZ_WT)" f $'1\n2\na\nb\nz' && _ST_RUN --continue
_ST_EQ "its resume does too" "$RC:$(git log -1 --format=%s HEAD~2):$(_S360_IDS 3)" \
	"0:ID placed:feat-id@x.invalid:FEATKEY feat-id@x.invalid:FEATKEY feat-id@x.invalid:FEATKEY "

# Resumed from the main worktree, then from a pause recording no checkout
_S360_NEW id4
_ST_RUN -d HEAD~2
_ST_RESOLVE "$(_ST_PZ_WT)" f $'1\n2\nb'
cd "$TMP/pz-id4" && _ST_RUN --continue
cd "$ID_FEAT"
_ST_EQ "a resume run from the main worktree commits as the run's own checkout" "$RC:$(_S360_IDS 2)" "0:feat-id@x.invalid:FEATKEY feat-id@x.invalid:FEATKEY "
_S360_NEW id5
_ST_RUN -d HEAD~2
_ST_RESOLVE "$(_ST_PZ_WT)" f $'1\n2\nb'
local ID_SF=$(git rev-parse --git-common-dir)/git-edit-state
LC_ALL=C grep -v '^maindir=' "$ID_SF" > "$ID_SF.s360" && mv -f "$ID_SF.s360" "$ID_SF"
_ST_RUN --continue
_ST_EQ "a pause recording none takes the branch's checkout" "$RC:$(_S360_IDS 2)" "0:feat-id@x.invalid:FEATKEY feat-id@x.invalid:FEATKEY "

# The main worktree's own drop, resumed from the linked one
_S360_NEW id6
cd "$TMP/pz-id6"
print -l 1 2 a > f && git commit -qam "ID m1"
print -l 1 2 a b > f && git commit -qam "ID m2"
print x > g && git add g && git commit -qm "ID m3"
_ST_RUN -d HEAD~2
_ST_RESOLVE "$(_ST_PZ_WT)" f $'1\n2\nb'
cd "$ID_FEAT" && _ST_RUN --continue
cd "$TMP/pz-id6"
_ST_EQ "a pause the main worktree took resumes as its own" "$RC:$(_S360_IDS 2)" "0:main-id@x.invalid:MAINKEY main-id@x.invalid:MAINKEY "
cd "$TMP/repo"
