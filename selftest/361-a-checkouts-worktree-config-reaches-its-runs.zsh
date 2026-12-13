# The identity and signing key a linked worktree sets in its own config scope (`git config
# --worktree`) reach every commit a run from it makes, first run and resume alike, over the repo's
# – while its sparse cone, set in that scope too, stays its own: a drop outside it lands every file
_ST_SCENARIO "\e[1;96m[361] a checkout's worktree-scoped identity reaches its runs\e[0m"
local WC_LINK=$TMP/wc-link

# A gpg stand-in writing the key it was asked for into the signature
print -l '#!/bin/sh' 'cat >/dev/null' 'echo >&2' 'echo "[GNUPG:] SIG_CREATED D 1 8 00 1 X" >&2' \
	"printf -- '-----BEGIN PGP SIGNATURE-----\\n\\nkey=%s\\n-----END PGP SIGNATURE-----\\n' \"\$3\"" > "$TMP/wc-gpg"
chmod +x "$TMP/wc-gpg"
# Prints the committer and signing key of <n> commits from the tip
_S361_IDS () {
	local C
	for C in $(git rev-list -n "$1" HEAD); do
		print -rn -- "$(git log -1 --format='%cn <%ce>' "$C"):$(git cat-file commit "$C" | sed -n 's/^ key=//p') "
	done
}

_ST_PZ_NEW wc1
git config extensions.worktreeConfig true
git config user.name Repo && git config user.email repo@x.invalid && git config user.signingkey REPOKEY
git config commit.gpgSign true && git config gpg.program "$TMP/wc-gpg"
mkdir in out && print 1 > in/i && print 1 > out/o && print -l 1 2 > f && git add -A && git commit -qm "WC base"
rm -rf "$WC_LINK" && git worktree add -q -b feat "$WC_LINK" 2>/dev/null
cd "$WC_LINK"
git config --worktree user.name WT && git config --worktree user.email wt@x.invalid && git config --worktree user.signingkey WTKEY
print -l 1 2 a > f && git commit -qam "WC c1"
print -l 1 2 a b > f && git commit -qam "WC c2"
print x > g && git add g && git commit -qm "WC c3"
_ST_PZ_C h h "WC c4"

# A first run, then a pause's resume
_ST_RUN -d HEAD~1
_ST_EQ "a drop commits and signs as the worktree scope says" "$RC:$(git log -1 --format=%s):$(_S361_IDS 1)" "0:WC c4:WT <wt@x.invalid>:WTKEY "
_ST_RUN -d HEAD~2
_ST_RESOLVE "$(_ST_PZ_WT)" f $'1\n2\nb'
_ST_RUN --continue
_ST_EQ "as does a pause's resume" "$RC:$(_S361_IDS 2)" "0:WT <wt@x.invalid>:WTKEY WT <wt@x.invalid>:WTKEY "

# Sparse there, a drop outside the cone lands every file whole
print 2 > out/o && git commit -qam "WC c5"
print 2 > in/i && git commit -qam "WC c6"
git sparse-checkout set --cone in 2>/dev/null
_ST_EQ "the cone is the worktree scope's" "$(git config --worktree --bool core.sparseCheckout):$(git -C "$TMP/pz-wc1" config --bool core.sparseCheckout || echo unset)" "true:unset"
_ST_RUN -d HEAD~1
_ST_EQ "a sparse worktree's drop outside its cone lands every file" \
	"$RC:$(git ls-tree -r --name-only HEAD | tr '\n' ' '):$(git show HEAD:out/o):$(git show HEAD:in/i):$(_S361_IDS 1)" \
	"0:f h in/i out/o :1:2:WT <wt@x.invalid>:WTKEY "
cd "$TMP/repo"
