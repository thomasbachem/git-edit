# A dead run's index lock is broken only while it still names that run – one git took in its place
# while the break stalled, its file naming no holder and past the journal lock's 10 s, stays,
# as breaking it would lose the index git writes there – a stand-in `ps`, asked whether the dead
# run lives, swaps in git's lock at the break's first ask, then at its second:
# • Either way git's lock stays, the landing naming its entry left locked
# • Unswapped, the dead run's lock is broken and the landing re-syncs as ever
_ST_SCENARIO "\e[1;96m[411] a dead run's index lock break never takes git's own\e[0m"
local GL_DEAD GL_AT GL_INO
mkdir -p "$TMP/gl-bin"

# Makes repo `pz-gl<at>`, its index locked by a dead run, `f2` edited for a whole-file commit
_P411_REPO () {
	# Args: <at>
	_ST_PZ_NEW "gl$1"
	print -r -- a > f1 && print -r -- b > f2 && git add -A && git commit -qm "GL base"
	print -r -- landed >> f2
	sh -c 'exit 0' &
	GL_DEAD=$!
	wait $GL_DEAD
	print -r -- "$GL_DEAD Mon Jan  1 00:00:00 2024" > .git/index.lock
	{
		print -r -- '#!/bin/sh'
		print -r -- 'case " $* " in'
		print -r -- '	*" -o "*) ;;'
		print -r -- "	*\" -p $GL_DEAD \"*)"
		print -r -- "		n=\$(cat ${(q)TMP}/gl-n 2>/dev/null || echo 0); n=\$((n+1)); echo \$n > ${(q)TMP}/gl-n"
		print -r -- "		if [ \"\$n\" = ${(q)1} ]; then"
		print -r -- "			rm -f ${(q)PWD}/.git/index.lock && : > ${(q)PWD}/.git/index.lock && touch -t 200001010000 ${(q)PWD}/.git/index.lock"
		print -r -- "			ls -i ${(q)PWD}/.git/index.lock | awk '{print \$1}' > ${(q)TMP}/gl-ino"
		print -r -- '		fi ;;'
		print -r -- 'esac'
		print -r -- "exec ${(q)commands[ps]} \"\$@\""
	} > "$TMP/gl-bin/ps"
	chmod +x "$TMP/gl-bin/ps"
	rm -f "$TMP/gl-n" "$TMP/gl-ino"
	OUT=$(PATH="$TMP/gl-bin:$PATH" GIT_EDIT_NO_AUTO_OPEN=1 "$SELF" --commit --text "GL f2" -- f2 </dev/null 2>&1)
	RC=$?
}

# Git's lock swapped in at the break's first ask, then at its second – the link's check
for GL_AT in 1 2; do
	_P411_REPO $GL_AT
	GL_INO=$(cat "$TMP/gl-ino" 2>/dev/null)
	_ST_EQ "git's lock taken in the dead one's place at ask $GL_AT stays, the commit landed" \
		"$RC:$([ -n "$GL_INO" ] && echo swapped):$(ls -i .git/index.lock 2>/dev/null | awk '{print $1}'):$(git show HEAD:f2 | tail -1)" \
		"0:swapped:${GL_INO}:landed"
	_ST_OUT_HAS "its entry named as left locked (ask $GL_AT)" '^Index locked – entries still on the previous tip: f2$'
	_ST_EQ "f2's entry left as before the commit (ask $GL_AT)" "$(git diff --cached --name-only)" "f2"
done

# No swap, the dead run's lock goes and the commit re-syncs as ever
_P411_REPO 0
_ST_EQ "a dead run's lock with no swap is broken, the commit landed, nothing staged" \
	"$RC:$([ -e .git/index.lock ] && echo held):$(git show HEAD:f2 | tail -1):$(git diff --cached --name-only)" "0::landed:"
_ST_OUT_LACKS "never naming the index as locked" 'locked'
cd "$TMP/repo"
