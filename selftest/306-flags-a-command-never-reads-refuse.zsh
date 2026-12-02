# Flags a command never reads refuse rather than pass unheard, nothing done:
# • `--undo` and `--status` beside `--at`, `--after`, `--before` or `-y`
#   – `--status` beside `--verify` too
# • A word opening with `--at`, or a flag given where `--at`'s value goes, read as such
_ST_SCENARIO "\e[1;96m[306] flags a command never reads refuse\e[0m"
local FN_TIP FN_OLD
_ST_PZ_NEW fn-undo
git config edit.followTag 'cut-*'
_ST_PZ_C a.txt a A && _ST_PZ_C b.txt b B && git tag cut-1 && _ST_PZ_C c.txt c C
FN_OLD=$(git rev-parse HEAD)
_ST_RUN -M --text=A2 "$(git rev-parse HEAD~2)"
FN_TIP=$(git rev-parse HEAD)
_ST_RUN --undo --at=cut-1 -y
_ST_EQ "--undo beside --at and -y refuses, nothing undone" "${RC}:$(git rev-parse HEAD)" "1:${FN_TIP}"
_ST_OUT_HAS "naming both" "^git-edit: error – --undo never reads --at or -y, so nothing was done\$"
_ST_RUN --undo --after=HEAD~1
_ST_EQ "as does --after" "${RC}:$(git rev-parse HEAD)" "1:${FN_TIP}"
_ST_RUN --undo --before=HEAD~1
_ST_EQ "and --before" "${RC}:$(git rev-parse HEAD)" "1:${FN_TIP}"
_ST_RUN --status --after=nonsense
_ST_EQ "--status beside --after refuses" "$RC" "1"
_ST_OUT_HAS "naming it" "^git-edit: error – --status never reads --after, so nothing was done\$"
_ST_RUN --status --verify=false
_ST_OUT_HAS "as it does --verify" "^git-edit: error – --status never reads --verify, so nothing was done\$"
_ST_RUN --undo
_ST_EQ "by itself the undo runs" "${RC}:$(git rev-parse HEAD)" "0:${FN_OLD}"

# `--at` read by the scan as the value flag it is
_ST_RUN --move="$(git rev-parse HEAD)" --attach="$(git rev-parse HEAD~2)"
_ST_EQ "--attach refuses as unknown, nothing moved" "${RC}:$(git rev-parse HEAD)" "1:${FN_OLD}"
_ST_OUT_HAS "named so" "^git-edit: error – Unknown option: --attach="
_ST_RUN --move="$(git rev-parse HEAD)" --at --after="$(git rev-parse HEAD~2)"
_ST_EQ "a flag where --at's value goes refuses" "${RC}:$(git rev-parse HEAD)" "1:${FN_OLD}"
_ST_OUT_HAS "named so" "^git-edit: error – --at takes a value, and got the flag --after="
cd "$TMP/repo"
