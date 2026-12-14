# A replant following its upstream's own rewrite leaves the old commits that rewrite replaced:
# • Unpushed, it lands though another remote branch still holds them – a resume of its stop too
# • Pushed where it stands, the branch still refuses, as moving it rewrites its own pushed history
# • A pushed commit below a `--base` the upstream never held still refuses, named as the fork
_ST_SCENARIO "\e[1;96m[414] a replant follows its upstream's rewrite past commits another remote branch holds\e[0m"
local OR_U3 OR_TIP OR_WT OR_S
# Builds upstream main – U1 U2 U3 – with other on U3, then a clone's feature on U3 carrying
# <commits>, then rewrites U3 upstream, fetched – origin/other still on the old U3
_OR_REPO () {
	# Args: <name> <commit>... as "<path>:<content>"
	local C
	_ST_PZ_NEW or$1-up
	_ST_PZ_C u1 1 "OR U1" && _ST_PZ_C u2 2 "OR U2" && _ST_PZ_C u3 3 "OR U3"
	git switch -q -c other && _ST_PZ_C o o "OR O1" && git switch -q main
	cd "$TMP" && rm -rf "pz-or$1" && git clone -q "file://$TMP/pz-or$1-up" "pz-or$1" 2>/dev/null && cd "pz-or$1" || return
	git config user.email p@x.invalid && git config user.name P
	OR_U3=$(git rev-parse HEAD)
	git switch -q -c feature
	for C in "${@:2}"; do _ST_PZ_C "${C%%:*}" "${C#*:}" "OR ${C%%:*}"; done
	OR_TIP=$(git rev-parse HEAD)
}
_OR_REWRITE () {
	print -r -- 3x > "$TMP/pz-or$1-up/u3" && git -C "$TMP/pz-or$1-up" commit -q -a --amend -m "OR U3 rewritten"
	git fetch -q origin
}

_OR_REPO 1 f1:f1 f2:f2
_OR_REWRITE 1
_ST_EQ "the old U3 stays on another remote branch" "$(git for-each-ref --contains "$OR_U3" --format='%(refname:short)' refs/remotes)" "origin/other"
_ST_RUN --onto=origin/main
_ST_EQ "an unpushed branch follows its upstream's rewrite" "$RC:$(git log --format=%s | tr '\n' '|')" "0:OR f2|OR f1|OR U3 rewritten|OR U2|OR U1|"
_ST_OUT_LACKS "naming nothing pushed" 'pushed'

# F1 conflicting with the rewrite – its resume passes over the old U3 as the start did
_OR_REPO 2 u3:3f f2:f2
_OR_REWRITE 2
_ST_RUN --onto=origin/main
_ST_EQ "one conflicting with the rewrite pauses" "$RC" "2"
OR_WT=$(_ST_PZ_WT)
_ST_RESOLVE "${OR_WT:-$ST_NO_WT}" u3 3xf
_ST_RUN --continue
_ST_EQ "and its resume lands" "$RC:$(git log --format=%s | tr '\n' '|'):$(<u3)" "0:OR f2|OR u3|OR U3 rewritten|OR U2|OR U1|:3xf"

# Feature pushed at U3, none of its own – moving it off U3 rewrites what origin/feature holds
_OR_REPO 3
git push -q origin feature 2>/dev/null
_OR_REWRITE 3
_ST_RUN --onto=origin/main
_ST_EQ "a branch pushed where it stands refuses its upstream's rewrite" "$RC:$(git rev-parse HEAD)" "1:$OR_U3"
_ST_OUT_HAS "naming the commit as the fork, not below itself" "^git-edit: error – Commit ${OR_U3:0:7} is already pushed (on: origin/feature origin/other) – it is the fork the replant starts above, which origin/main doesn't hold, so it leaves feature\$"

# S1 on U3, pushed as origin/side – a `--base` at S1 leaves it out, the rewrite passing U3 alone
_OR_REPO 4 s1:s1 f1:f1
OR_S=$(git rev-parse HEAD~1)
git push -q origin "${OR_S}:refs/heads/side" 2>/dev/null
_OR_REWRITE 4
_ST_RUN --onto=origin/main --base="$OR_S"
_ST_EQ "a base leaving a pushed commit out still refuses" "$RC:$(git rev-parse HEAD)" "1:$OR_TIP"
_ST_OUT_HAS "naming it, not U3" "^git-edit: error – Commit ${OR_S:0:7} is already pushed (on: origin/side) – it is the fork the replant starts above, which origin/main doesn't hold, so it leaves feature\$"
_ST_RUN --onto=origin/main --base="$OR_S" --allow-pushed
_ST_EQ "and lands once allowed" "$RC:$(git log --format=%s | tr '\n' '|')" "0:OR f1|OR U3 rewritten|OR U2|OR U1|"
unset -f _OR_REPO _OR_REWRITE
cd "$TMP/repo"
