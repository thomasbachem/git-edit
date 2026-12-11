# A landing brings the checkout along where its git dir sits outside it – git names the git dir
# as the main worktree there, which read as the checkout left every file as it was:
# • `--separate-git-dir`, the checkout found as the one the run starts in
# • The same with `core.worktree` naming it, as a submodule's absorbed git dir does
_ST_SCENARIO "\e[1;96m[342] a separate git dir's checkout comes along\e[0m"
local SG_L

for SG_L in plain core; do
	cd "$TMP" && rm -rf "pz-sg-$SG_L" "sg-$SG_L.gitdir" && git init -q -b main --separate-git-dir="$TMP/sg-$SG_L.gitdir" "pz-sg-$SG_L" && \
		cd "pz-sg-$SG_L" && git config user.email p@x.invalid && git config user.name P
	[ $SG_L = core ] && git config core.worktree "../pz-sg-$SG_L"
	_ST_PZ_C f 1 "SG A" && git branch feat
	_ST_PZ_C g g "SG B"
	git switch -q feat && _ST_PZ_C f 2 "SG F" && print h > h && git add h && git commit -qm "SG H" && git switch -q main
	_ST_RUN --land=feat
	_ST_EQ "the landing brings the checkout along ($SG_L)" "$RC:$(cat f h 2>&1 | tr '\n' ' ')[$(git status --porcelain)]" "0:2 h []"
	_ST_OUT_HAS "naming what came along ($SG_L)" "^Your checkout came along – now as they landed: f, h$"
	_ST_OUT_LACKS "never the checkout as current ($SG_L)" "your checkout is current"
done
cd "$TMP/repo"
