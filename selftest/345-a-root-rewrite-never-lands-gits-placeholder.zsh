# A drop, reorder or move taking the root from its place never lands git's `--root` placeholder
# – parentless, empty tree and message:
# • One whose other commits all empty refuses, naming them
# • One whose first replayed commit conflicts lands that commit, once resolved, as the root
# • One replaying cleanly lands its next commit as the root, as before
# • A reorder's or move's first commit does too, resumed or finished by hand – and a commit gone
#   empty is named, where the placeholder in its place kept the count
_ST_SCENARIO "\e[1;96m[345] a root rewrite never lands git's placeholder\e[0m"
local RP_TIP RP_WT
_ST_PZ_NEW rp1
_ST_PZ_C a.txt a "RP adds a"
git rm -q a.txt && git commit -qm "RP removes a"
RP_TIP=$(git rev-parse HEAD)
_ST_RUN -d -y HEAD~1
_ST_EQ "a root drop emptying the rest refuses" "$RC:$(git rev-parse HEAD)" "1:$RP_TIP"
_ST_OUT_HAS "naming what went empty" 'emptied: .* RP removes a'
_ST_PZ_NEW rp2
_ST_PZ_C a.txt one "RP root"
_ST_PZ_C a.txt two "RP two"
_ST_PZ_C c.txt c "RP c"
_ST_RUN -d -y HEAD~2
_ST_EQ "a root drop conflicting with the next commit pauses" "$RC" "2"
RP_WT=$(_ST_PZ_WT)
_ST_RESOLVE "${RP_WT:-$ST_NO_WT}" a.txt two
_ST_RUN --continue
_ST_EQ "its resolution lands as the root" \
	"$RC:$(git log --format=%s | tr '\n' ' '):$(git rev-list --max-parents=0 HEAD | wc -l | tr -d ' '):$(git log -1 --format=%P HEAD~1)" "0:RP c RP two :1:"
# One whose rest replays cleanly lands as before, its next commit the root
_ST_PZ_NEW rp3
_ST_PZ_C r.txt r "RP3 root"
_ST_PZ_C a.txt a "RP3 a"
_ST_PZ_C b.txt b "RP3 b"
_ST_RUN -d -y HEAD~2
_ST_EQ "a clean root drop lands its next commit as the root" \
	"$RC:$(git log --format=%s | tr '\n' ' '):$(git rev-list --max-parents=0 HEAD | wc -l | tr -d ' '):$(git log --format=%s --max-parents=0 HEAD)" "0:RP3 b RP3 a :1:RP3 a"
# The root moved above a commit rewriting its line, whose stop comes first
local RP_MODE
for RP_MODE in reorder move hand; do
	_ST_PZ_NEW "rp-$RP_MODE"
	echo one > a.txt && echo r > r.txt && git add a.txt r.txt && git commit -qm "RP root"
	_ST_PZ_C a.txt two "RP two"
	_ST_PZ_C c.txt c "RP c"
	if [ $RP_MODE = move ]; then _ST_RUN --move=HEAD~2 --after=HEAD~1; else _ST_RUN --reorder HEAD~1 HEAD~2 HEAD; fi
	RP_WT=$(_ST_PZ_WT)
	_ST_RESOLVE "${RP_WT:-$ST_NO_WT}" a.txt two
	if [ $RP_MODE = hand ]; then GIT_EDITOR=true git -C "${RP_WT:-$ST_NO_WT}" rebase --continue >/dev/null 2>&1; else _ST_RUN --continue; fi
	# A move resolves the root's own stop itself
	if [ $RP_MODE != move ]; then
		_ST_RESOLVE "${RP_WT:-$ST_NO_WT}" a.txt two
		[ $RP_MODE = hand ] && GIT_EDITOR=true git -C "${RP_WT:-$ST_NO_WT}" rebase --continue >/dev/null 2>&1
		_ST_RUN --continue
	fi
	_ST_EQ "a root moved up lands the commit below it as the root ($RP_MODE)" \
		"$RC:$(git log --format=%s | tr '\n' ' '):$(git log --format=%s --max-parents=0 HEAD):$(git show HEAD:r.txt)" "0:RP c RP root RP two :RP two:r"
done
_ST_PZ_NEW rp-emptied
_ST_PZ_C a.txt one "RP root"
_ST_PZ_C a.txt two "RP two"
_ST_PZ_C c.txt c "RP c"
_ST_RUN --move=HEAD~2 --after=HEAD~1
_ST_RESOLVE "$(_ST_PZ_WT)" a.txt two
_ST_RUN --continue
_ST_EQ "a moved root gone empty lands the rest" "$RC:$(git log --format=%s | tr '\n' ' ')" "0:RP c RP two "
_ST_OUT_HAS "and is named" 'dropped: .* RP root'
cd "$TMP/repo"
