# A records batch reads every line it is given:
# • A mistyped header among good ones refuses – read as text, it landed in the message above
#   and left its own commit unreworded under ok
# • So does text before the first header, which was skipped unread
# • A UTF-8 BOM before the first header is stripped – it hid that record as such text
# • A body line opening on two dashes but no SHA, a signature's, stays text
_ST_SCENARIO "\e[1;96m[344] a records batch refuses a mistyped header among good ones\e[0m"
local MH
_ST_PZ_NEW mh
_ST_PZ_C base.txt base "MH base"
for MH in one two; do
	echo "$MH" > "mh_$MH.txt" && git add "mh_$MH.txt" && git commit -qm "MH $MH"
done
local MH_ONE=$(git rev-parse --short ':/MH one') MH_TWO=$(git rev-parse --short ':/MH two') MH_TIP=$(git rev-parse HEAD)
_ST_RUN_IN "$(printf -- '--- %s\nMH one new\n\n-- %s\nMH two new\n' "$MH_ONE" "$MH_TWO")" -M --text -
_ST_EQ "a two-dash header after a good one refuses" "$RC" "1"
_ST_OUT_HAS "naming its line" "^Records line 4 reads as a header"
_ST_EQ "and rewords nothing" "$(git rev-parse HEAD)" "$MH_TIP"
_ST_RUN_IN "$(printf -- '--- %s\nMH one new\n---%s\nMH two new\n' "$MH_ONE" "$MH_TWO")" -M --text -
_ST_EQ "as does one lacking its space" "$RC:$(git rev-parse HEAD)" "1:$MH_TIP"
_ST_RUN_IN "$(printf -- 'My rewords\n--- %s\nMH one new\n--- %s\nMH two new\n' "$MH_ONE" "$MH_TWO")" -M --text -
_ST_EQ "text before the first header refuses" "$RC:$(git rev-parse HEAD)" "1:$MH_TIP"
_ST_OUT_HAS "naming its line" "^Records line 1 comes before the first"
_ST_RUN_IN "$(printf -- '\xef\xbb\xbf--- %s\nMH one bom\n--- %s\nMH two bom\n' "$MH_ONE" "$MH_TWO")" -M --text -
_ST_EQ "a BOM before the first header is stripped" "$RC" "0"
_ST_EQ "both records landing" "$(git log -2 --format=%s | LC_ALL=C sort | tr '\n' ' ')" "MH one bom MH two bom "
_ST_RUN_IN "$(printf -- '--- %s\nMH one signed\n\n-- Ann\n--- %s\nMH two signed\n' "$MH_ONE" "$MH_TWO")" -M --text -
_ST_EQ "a body line opening on two dashes and no SHA is message text" "$RC:$(git log -2 --format=%s | LC_ALL=C sort | tr '\n' ' ')" "0:MH one signed MH two signed "
cd "$TMP/repo"
