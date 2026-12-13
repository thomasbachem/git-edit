# A sync that can't write a file leaves it as it was, never as a staged revert or as brought along:
# • A write-protected file is replaced as git replaces one, its edits merged, still write-protected
# • One in a directory not writable keeps its edits on the old content, its entry taking what
#   landed, kept on record with the mark held – named with the carry that brings it along later
_ST_SCENARIO "\e[1;96m[365] a sync that can't write a file leaves it on record\e[0m"
local UW_DROP UW_OLD

_ST_PZ_NEW uw
mkdir ro && print -l line{1..10} > f && print -l line{1..10} > ro/g && git add f ro/g && git commit -qm "UW base"
sed 's/^line2$/LINE2/' f > f.new && mv f.new f && cp f ro/g && git commit -qam "UW change line2"
UW_DROP=$(git rev-parse HEAD)
print -l o > o && git add o && git commit -qm "UW other"
UW_OLD=$(git rev-parse HEAD)
sed 's/^line8$/E8/' f > f.new && mv f.new f && cp f ro/g
chmod 444 f && chmod 555 ro
_ST_RUN -d "$UW_DROP"
_ST_EQ "a drop under edits in files it can't write in place lands" "$RC" "0"
# Root writes into any directory, so the one there merges alike
if [ -w ro ]; then
	_ST_OUT_HAS "merging a write-protected file's edits" 'merged onto what landed: f, ro/g$'
else
	_ST_OUT_HAS "merging a write-protected file's edits" 'merged onto what landed: f$'
fi
_ST_EQ "onto what landed" "$(sed -n '2p;8p' f | tr '\n' ' ')" "line2 E8 "
_ST_EQ "the file still write-protected" "$(command ls -l f | cut -c1-4)" "-r--"
_ST_EQ "its entry what landed" "$(git rev-parse :f)" "$(git rev-parse HEAD:f)"
# Root writes into any directory – the rest is moot there
if [ ! -w ro ]; then
	_ST_OUT_HAS "naming one in a directory not writable as not brought along" 'Not brought along – left as they were.*: ro/g (not writable)$'
	_ST_OUT_HAS "with the carry that brings it along" 'git edit --carry'
	_ST_EQ "its edits left on the old content" "$(sed -n '2p;8p' ro/g | tr '\n' ' ')" "LINE2 E8 "
	_ST_EQ "its entry taking what landed, no staged revert" "$(git rev-parse :ro/g)" "$(git rev-parse HEAD:ro/g)"
	_ST_EQ "kept on record" "$(cut -f2 "$(git rev-parse --git-path git-edit-unbrought)" 2>/dev/null)" "ro/g"
	_ST_EQ "the mark held at the old tip" "$(head -1 "$(git rev-parse --git-path git-edit-brought)" 2>/dev/null | cut -d' ' -f2)" "$UW_OLD"
	chmod 755 ro
	_ST_RUN --carry
	_ST_EQ "a bare carry once writable brings it along" "$RC:$(sed -n '2p;8p' ro/g | tr '\n' ' ')" "0:line2 E8 "
	_ST_EQ "off the record" "$([ -s "$(git rev-parse --git-path git-edit-unbrought)" ] && echo kept)" ""
fi
chmod 755 ro && chmod 644 f
cd "$TMP/repo"
