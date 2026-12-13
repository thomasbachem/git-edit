# A sync or carry merges no file as text that git never merges as text – its `merge` attribute unset
# by `-merge` or the `binary` macro, or naming a driver configured of its own – its edits staying as
# changes to what landed, named, while a plain file or one naming a driver configured nowhere merges
_ST_SCENARIO "\e[1;96m[366] a sync merges no file git never merges as text\e[0m"
local MA_F MA_DROP MA_OLD

_ST_PZ_NEW ma
git config merge.mine.driver false
print -l '*.lock -merge' '*.bin binary' '*.drv merge=mine' '*.nodrv merge=nowhere' > .gitattributes
for MA_F in deps.lock deps.bin deps.drv deps.nodrv plain.txt; do print -l dep{1..12} > "$MA_F"; done
git add -A && git commit -qm "MA base"
for MA_F in deps.lock deps.bin deps.drv deps.nodrv plain.txt; do sed 's/^dep2$/dep2-new/' "$MA_F" > "$MA_F.new" && mv "$MA_F.new" "$MA_F"; done
git commit -qam "MA regenerate"
MA_DROP=$(git rev-parse HEAD)
print -l o > o && git add o && git commit -qm "MA other"
for MA_F in deps.lock deps.bin deps.drv deps.nodrv plain.txt; do sed 's/^dep11$/dep11-mine/' "$MA_F" > "$MA_F.new" && mv "$MA_F.new" "$MA_F"; done
_ST_RUN -d "$MA_DROP"
_ST_EQ "a drop under edits to files git merges no text of lands" "$RC" "0"
_ST_OUT_HAS "naming them as no text merge takes" 'no merge could take them onto: deps.bin (no text merge), deps.drv (no text merge), deps.lock (no text merge)$'
for MA_F in deps.lock deps.bin deps.drv; do
	_ST_EQ "$MA_F keeping its edits on the old content" "$(sed -n '2p;11p' "$MA_F" | tr '\n' ' ')" "dep2-new dep11-mine "
	_ST_EQ "its entry taking what landed" "$(git rev-parse ":$MA_F")" "$(git rev-parse "HEAD:$MA_F")"
done
_ST_OUT_HAS "while a plain file and one naming a driver configured nowhere merge" 'merged onto what landed: deps.nodrv, plain.txt$'
for MA_F in deps.nodrv plain.txt; do
	_ST_EQ "$MA_F onto what landed" "$(sed -n '2p;11p' "$MA_F" | tr '\n' ' ')" "dep2 dep11-mine "
done

# A carry over one, its checkout left on the old content as a landing no sync ran leaves it
git reset -q --hard
MA_OLD=$(git rev-parse HEAD)
sed 's/^dep5$/dep5-new/' deps.lock > deps.lock.new && mv deps.lock.new deps.lock && git commit -qam "MA regenerate again"
git show "$MA_OLD:deps.lock" | sed 's/^dep11$/dep11-mine/' > deps.lock
_ST_RUN --carry="$MA_OLD"
_ST_EQ "a carry over such a file refuses it" "$RC:$(sed -n '5p;11p' deps.lock | tr '\n' ' ')" "1:dep5 dep11-mine "
_ST_OUT_HAS "naming it" 'deps.lock – no text merge'
cd "$TMP/repo"
