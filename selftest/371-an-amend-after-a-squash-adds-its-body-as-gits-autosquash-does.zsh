# A squash folding several markers into one target gives the message git's autosquash does
# (from 2.32) – an `amend!` after a `squash!` adding its body as one, not taking the place:
# • The target's own, the `squash!` body and the `amend!` one – by `-s=<target>` and bare `-s=auto`
# • A `squash!` with no body makes a later `amend!` add its own too
# • An `amend!` before any `squash!` still takes the target's place, as do two with none between
_ST_SCENARIO "\e[1;96m[371] an amend! after a squash! adds its body as git's autosquash does\e[0m"
local AS_T AS_S AS_A AS_WANT=$'AS target\n\nAS own body\n\nAS note\n\nAS reworded\n\nAS amend body'
local AS_HOW
for AS_HOW in target auto; do
	_ST_PZ_NEW as-$AS_HOW
	print a1 > a && git add a && git commit -qm "AS target" -m "AS own body" && AS_T=$(git rev-parse HEAD)
	print a2 > a && git commit -qam "squash! AS target" -m "AS note" && AS_S=$(git rev-parse HEAD)
	print a3 > a && git commit -qam "amend! AS target" -m "AS reworded" -m "AS amend body" && AS_A=$(git rev-parse HEAD)
	if [ $AS_HOW = target ]; then _ST_RUN -s="$AS_T" "$AS_S" "$AS_A"; else _ST_RUN -s=auto; fi
	_ST_EQ "-s=$AS_HOW: the squash! body and the target's own message stay" \
		"$RC:$(git rev-list --count HEAD):$(git log -1 --format=%B | git stripspace)" "0:1:$AS_WANT"
done
_ST_OUT_HAS "naming both markers followed" "follows squash! ${AS_S:0:7}, amend! ${AS_A:0:7}, as git's autosquash would"
# A squash! with no body before the amend!
_ST_PZ_NEW as-bare
print a1 > a && git add a && git commit -qm "AS target" -m "AS own body" && AS_T=$(git rev-parse HEAD)
print a2 > a && git commit -qam "squash! AS target"
print a3 > a && git commit -qam "amend! AS target" -m "AS reworded"
_ST_RUN -s="$AS_T" HEAD~1 HEAD
_ST_EQ "a squash! with no body still has the amend! add its own" \
	"$RC:$(git log -1 --format=%B | git stripspace)" "0:AS target"$'\n\n'"AS own body"$'\n\n'"AS reworded"
# An amend! first takes the place, the squash! and a later amend! adding to it
_ST_PZ_NEW as-first
print a1 > a && git add a && git commit -qm "AS target" -m "AS own body" && AS_T=$(git rev-parse HEAD)
print a2 > a && git commit -qam "amend! AS target" -m "AS first"
print a3 > a && git commit -qam "squash! AS target" -m "AS note"
print a4 > a && git commit -qam "amend! AS target" -m "AS second"
_ST_RUN -s=auto
_ST_EQ "an amend! before any squash! still takes the target's place" \
	"$RC:$(git log -1 --format=%B | git stripspace)" "0:AS first"$'\n\n'"AS note"$'\n\n'"AS second"
# Two amend!s with only a fixup! between, the later one's message alone
_ST_PZ_NEW as-amends
print a1 > a && git add a && git commit -qm "AS target" -m "AS own body" && AS_T=$(git rev-parse HEAD)
print a2 > a && git commit -qam "amend! AS target" -m "AS first"
print a3 > a && git commit -qam "fixup! AS target"
print a4 > a && git commit -qam "amend! AS target" -m "AS second"
_ST_RUN -s=auto
_ST_EQ "with no squash! between, the later amend! takes it" "$RC:$(git log -1 --format=%B | git stripspace)" "0:AS second"
cd "$TMP/repo"
