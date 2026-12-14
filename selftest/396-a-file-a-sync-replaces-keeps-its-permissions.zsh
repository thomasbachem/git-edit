# A file the sync writes whole over one still as its base has it keeps the rest of its permissions,
# as its merged write does, and a new one takes the umask's, as git writes one:
# • A write-protected file, its exec bit flipped in the checkout, takes what landed, still protected
# • A private one keeps group and others out, its own exec bit kept
# • A rename's new path, written beside edits left at the old one, takes the umask's permissions
_ST_SCENARIO "\e[1;96m[396] a file a sync replaces keeps its permissions\e[0m"
local CP_DROP CP_UMASK

_ST_PZ_NEW cp
print -l line{1..10} > ro.sh && print -l line{1..10} > own.sh && print -l g{1..10} > g.txt
git add ro.sh own.sh g.txt && git commit -qm "CP base"
sed 's/^line2$/L2/' ro.sh > x && mv x ro.sh && cp ro.sh own.sh && git mv g.txt f.txt
sed 's/^g2$/G2/' f.txt > x && mv x f.txt && git commit -qam "CP change"
CP_DROP=$(git rev-parse HEAD)
print -l o > o && git add o && git commit -qm "CP other"
sed 's/^G2$/MINE/' f.txt > x && mv x f.txt
chmod 555 ro.sh && chmod 700 own.sh
CP_UMASK=$(umask)
umask 077
_ST_RUN -d "$CP_DROP"
umask "$CP_UMASK"
_ST_EQ "a drop under flipped modes and a conflicting rename lands" "$RC" "0"
_ST_EQ "the write-protected file takes what landed" "$(sed -n 2p ro.sh):$(sed -n 2p own.sh)" "line2:line2"
_ST_EQ "still write-protected, its exec bit kept" "$(command ls -l ro.sh | cut -c1-10)" "-r-xr-xr-x"
_ST_EQ "the private one still private" "$(command ls -l own.sh | cut -c1-10)" "-rwx------"
_ST_OUT_HAS "the rename's edits left at its old path" 'f\.txt → g\.txt'
_ST_EQ "its new path written as it landed" "$(sed -n 2p g.txt 2>/dev/null):$(sed -n 2p f.txt)" "g2:MINE"
_ST_EQ "under the umask's permissions" "$(command ls -l g.txt | cut -c1-10)" "-rw-------"
chmod 755 ro.sh
cd "$TMP/repo"
