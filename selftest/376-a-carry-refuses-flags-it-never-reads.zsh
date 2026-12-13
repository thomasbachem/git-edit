# `--carry` refuses a flag it never reads, nothing carried, as `--undo` and `--status` do:
# • `--verify` and `--verify-span` – the check never runs – `--at`, `--after`, `--before` and `-y`
# • `--status` refuses `--verify-span` as it does `--verify`, `--undo` keeping its own refusal
# • The carry by itself still runs, carrying the edit
_ST_SCENARIO "\e[1;96m[376] a carry refuses flags it never reads\e[0m"
local CR_OLD CR_CK=$TMP/cr-check.sh CR_LOG=$TMP/cr-check.log
_ST_PZ_NEW cr
printf 'a 1\nmid\nmid\nmid\na end\n' > a.txt && git add a.txt && git commit -qm "CR a"
printf 'b 1\nmid\nmid\nmid\nb end\n' > b.txt && git add b.txt && git commit -qm "CR b"
CR_OLD=$(git rev-parse HEAD)
printf 'b 1\nmid\nmid\nmid\nb end EDIT\n' > b.txt
printf 'b 2\nmid\nmid\nmid\nb end\n' > "$TMP/cr-b.new"
_ST_RUN_UNSYNCED --amend-into="$CR_OLD" --put "b.txt=$TMP/cr-b.new"
_ST_EQ "a fold the checkout can't follow lands" "$RC:$(git show HEAD:b.txt | head -1):$(head -1 b.txt)" "0:b 2:b 1"
printf '#!/bin/sh\necho ran >> "%s"\nexit 1\n' "$CR_LOG" > "$CR_CK" && chmod +x "$CR_CK"
_ST_RUN --carry="$CR_OLD" --verify="$CR_CK"
_ST_EQ "--carry beside --verify refuses, the check never run, nothing carried" \
	"$RC:$([ -e "$CR_LOG" ] && echo ran):$(head -1 b.txt)" "1::b 1"
_ST_OUT_HAS "naming it" "^git-edit: error – --carry never reads --verify, so nothing was done\$"
_ST_OUT_HAS "with the carry by itself" "Run it by itself: git edit --carry=${CR_OLD}\$"
_ST_RUN --carry --verify-span
_ST_EQ "as does --verify-span" "$RC:$(head -1 b.txt)" "1:b 1"
_ST_OUT_HAS "named so" "^git-edit: error – --carry never reads --verify-span, so nothing was done\$"
_ST_RUN --carry --after=HEAD~1 -y
_ST_EQ "a placement and -y" "$RC:$(head -1 b.txt)" "1:b 1"
_ST_OUT_HAS "named together" "^git-edit: error – --carry never reads --after or -y, so nothing was done\$"
_ST_RUN --carry --before=HEAD~1
_ST_EQ "--before" "$RC:$(head -1 b.txt)" "1:b 1"
_ST_RUN --carry --at=no-such-cut
_ST_EQ "and --at" "$RC:$(head -1 b.txt)" "1:b 1"
_ST_OUT_HAS "named so" "^git-edit: error – --carry never reads --at, so nothing was done\$"
_ST_RUN --status --verify-span
_ST_EQ "--status refuses --verify-span" "$RC" "1"
_ST_OUT_HAS "named so" "^git-edit: error – --status never reads --verify-span, so nothing was done\$"
_ST_RUN --undo --verify-span
_ST_OUT_HAS "--undo keeps its own refusal" "^git-edit: error – --verify cannot gate --undo – nothing was undone\$"
_ST_RUN --carry="$CR_OLD"
_ST_EQ "by itself the carry runs" "$RC:$(head -1 b.txt):$(tail -1 b.txt)" "0:b 2:b end EDIT"
_ST_OUT_HAS "its trailer ok" "^git-edit: ok – carried 1 path(s) across "
cd "$TMP/repo"
