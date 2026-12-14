# `--selftest` refuses a flag it never reads, nothing run, as `--carry` does:
# • A placement, `-y`, a check or its skip, an allow flag – each named, several together
# • `--jobs` still goes with it, the pick read as before
# • The suite's own runs, each `git-edit --selftest=<ids>`, are untouched – this one among them
# • `--undo`, `--status` and `--carry` refuse a check's skip and the allow flags too, `--undo`
#   reading `--allow-pushed` alone
_ST_SCENARIO "\e[1;96m[405] a selftest refuses flags it never reads, as an undo, status or carry does\e[0m"
_ST_RUN --selftest=999 --at=cut
_ST_EQ "--selftest beside --at refuses" "$RC" "1"
_ST_OUT_HAS "naming it, not the pick" "^git-edit: error – --selftest never reads --at, so nothing was done\$"
_ST_OUT_HAS "with the run by itself" "Run it by itself: git edit --selftest=999\$"
_ST_RUN --selftest=999 --after=HEAD -y
_ST_OUT_HAS "a placement and -y named together" "^git-edit: error – --selftest never reads --after or -y, so nothing was done\$"
_ST_RUN --selftest=999 --before=HEAD --yes
_ST_OUT_HAS "--before and -y spelled out" "^git-edit: error – --selftest never reads --before or -y, so nothing was done\$"
_ST_RUN --selftest=999 --verify=true --jobs=2
_ST_OUT_HAS "a check, --jobs kept in the remedy" "^git-edit: error – --selftest never reads --verify, so nothing was done\$"
_ST_OUT_HAS "and kept" "Run it by itself: git edit --selftest=999 --jobs=2\$"
_ST_RUN --selftest=999 --no-verify --no-verify-span
_ST_OUT_HAS "the check's other flags" "^git-edit: error – --selftest never reads --no-verify or --no-verify-span, so nothing was done\$"
_ST_RUN --selftest=999 --verify-span
_ST_OUT_HAS "and the span check" "^git-edit: error – --selftest never reads --verify-span, so nothing was done\$"
_ST_RUN --selftest=999 --allow-pushed --allow-new-path --allow-mode-change
_ST_OUT_HAS "the allow flags" "^git-edit: error – --selftest never reads --allow-pushed or --allow-new-path or --allow-mode-change, so nothing was done\$"
_ST_RUN --selftest=999 --jobs=2
_ST_EQ "--jobs alone goes with it" "$RC" "1"
_ST_OUT_HAS "on to the pick" "^git-edit: error – --selftest names scenario '999', which the suite does not have\$"
_ST_PZ_NEW so
_ST_PZ_C a.txt a "SO a"
_ST_RUN --undo --no-verify --allow-new-path
_ST_EQ "--undo beside --no-verify refuses" "$RC" "1"
_ST_OUT_HAS "naming both" "^git-edit: error – --undo never reads --no-verify or --allow-new-path, so nothing was done\$"
_ST_RUN --undo --allow-pushed
_ST_OUT_LACKS "--allow-pushed it reads" 'never reads'
_ST_OUT_HAS "on to the undo" "Nothing to undo"
_ST_RUN --status --allow-pushed --no-verify-span
_ST_EQ "--status beside them refuses" "$RC" "1"
_ST_OUT_HAS "naming both" "^git-edit: error – --status never reads --no-verify-span or --allow-pushed, so nothing was done\$"
_ST_RUN --carry --allow-mode-change
_ST_EQ "--carry beside --allow-mode-change refuses" "$RC" "1"
_ST_OUT_HAS "naming it" "^git-edit: error – --carry never reads --allow-mode-change, so nothing was done\$"
cd "$TMP/repo"
