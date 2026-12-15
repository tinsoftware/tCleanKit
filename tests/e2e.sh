#!/usr/bin/env bash
# tCleanKit – chạy thử bản dòng lệnh trên thư mục giả (không đụng dữ liệu thật của máy):
# HOME + TCK_DATA trỏ vào thư mục tạm, tạo bộ nhớ đệm giả (thumbnails, Chrome, pip, npm, Thùng rác…) rồi quét → dọn → hoàn tác → xả,
# thử máy chủ MCP 2 bước (plan_clean → clean_confirm). Chạy trên Linux: bash tests/e2e.sh  (cần bin/tckcli – xem CLAUDE.md).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
CLI=${CLI:-$ROOT/bin/tckcli}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export HOME=$T/home TCK_DATA=$T/data XDG_CACHE_HOME=$T/home/.cache XDG_DATA_HOME=$T/home/.local/share LANG=C.UTF-8
mkdir -p "$HOME" "$TCK_DATA"
fail() { echo "LỖI: $*" >&2; exit 1; }
mk() { mkdir -p "$(dirname "$1")"; head -c "$2" /dev/urandom > "$1"; touch -d '10 days ago' "$1"; }

# rác giả
mk "$HOME/.cache/thumbnails/large/a.png" 300000
mk "$HOME/.cache/thumbnails/normal/b.png" 200000
mk "$HOME/.cache/google-chrome/Default/Cache/Cache_Data/f_000001" 500000
mk "$HOME/.cache/pip/http-v2/x/y.body" 400000
mk "$HOME/.npm/_cacache/content-v2/sha512/aa/bb" 350000
mk "$HOME/.local/share/Trash/files/old.txt" 120000
mkdir -p "$HOME/.local/share/Trash/info"; printf '[Trash Info]\nPath=/tmp/old.txt\nDeletionDate=2026-01-01T00:00:00\n' > "$HOME/.local/share/Trash/info/old.txt.trashinfo"
# không được đụng: tài liệu của người dùng
mk "$HOME/Documents/bao-cao.docx" 1000
mk "$HOME/.config/google-chrome/Default/Login Data" 1000

"$CLI" --version
"$CLI" --rules --lang vi > "$T/rules.txt"
grep -q 'lin.thumbs' "$T/rules.txt" || fail '--rules thiếu lin.thumbs'

echo '== quét'
"$CLI" --scan --json --rules lin.thumbs,br.chrome.unix,ai.pip,dev.npm > "$T/scan.json"
python3 - "$T/scan.json" <<'EOF'
import json, sys
d = json.load(open(sys.argv[1]))
tot = sum(max(r['bytes'], 0) for r in d['rules'])
assert tot >= 1_700_000, 'tổng quét quá nhỏ: %r' % tot
print('quét được', tot, 'byte')
EOF

echo '== dọn thiếu --yes → chỉ in kế hoạch (mã 3)'
set +e
"$CLI" --clean --rules lin.thumbs > /dev/null
rc=$?
set -e
[ $rc -eq 3 ] || fail "--clean thiếu --yes phải trả mã 3, được $rc"
[ -f "$HOME/.cache/thumbnails/large/a.png" ] || fail 'chưa --yes mà đã xoá'

echo '== dọn vào cách ly → hoàn tác'
"$CLI" --clean --rules lin.thumbs,ai.pip --mode quarantine --yes
[ ! -f "$HOME/.cache/thumbnails/large/a.png" ] || fail 'tệp chưa vào cách ly'
run=$("$CLI" --history | grep -oE '[0-9]{8}-[0-9]{6}(-[0-9]+)?' | head -1)
[ -n "$run" ] || fail 'không thấy lần dọn trong --history'
ls "$TCK_DATA"/clean-log/*.csv > /dev/null || fail 'thiếu nhật ký CSV'
"$CLI" --undo "$run"
[ -f "$HOME/.cache/thumbnails/large/a.png" ] || fail 'hoàn tác không trả lại tệp'
[ -f "$HOME/.cache/pip/http-v2/x/y.body" ] || fail 'hoàn tác không trả lại tệp pip'

echo '== dọn theo mức an toàn (An toàn xoá hẳn) + Thùng rác'
"$CLI" --clean --rules dev.npm,lin.trash --yes
[ ! -f "$HOME/.npm/_cacache/content-v2/sha512/aa/bb" ] || fail 'npm cache còn'
[ ! -f "$HOME/.local/share/Trash/files/old.txt" ] || fail 'Thùng rác chưa dọn'

echo '== cách ly → xả'
"$CLI" --clean --rules br.chrome.unix --mode quarantine --yes
run=$("$CLI" --history | grep -oE '[0-9]{8}-[0-9]{6}(-[0-9]+)?' | head -1)
"$CLI" --purge "$run"
[ -z "$(ls -A "$TCK_DATA/quarantine/$run" 2>/dev/null)" ] || fail 'xả cách ly chưa xoá'

echo '== không đụng dữ liệu người dùng'
[ -f "$HOME/Documents/bao-cao.docx" ] || fail 'mất tài liệu người dùng!'
[ -f "$HOME/.config/google-chrome/Default/Login Data" ] || fail 'mất Login Data của Chrome!'

echo '== MCP: plan_clean → clean_confirm'
mk "$HOME/.cache/thumbnails/large/c.png" 300000
out=$( { printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"e2e","version":"1"}}}' \
  '{"jsonrpc":"2.0","method":"notifications/initialized"}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"plan_clean","arguments":{"rules":"lin.thumbs"}}}'; } | "$CLI" --mcp)
echo "$out" | grep -q 'clean_confirm' || fail 'tools/list thiếu clean_confirm'
code=$(echo "$out" | grep -oE '[0-9]{6} \(' | head -1 | cut -c1-6)
[ -n "$code" ] || fail 'plan_clean không trả mã xác nhận'
out2=$(printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"e2e","version":"1"}}}' \
  "{\"jsonrpc\":\"2.0\",\"id\":4,\"method\":\"tools/call\",\"params\":{\"name\":\"clean_confirm\",\"arguments\":{\"confirm_code\":\"$code\"}}}" | "$CLI" --mcp)
echo "$out2" | grep -qE '"isError" *: *true' && fail "clean_confirm lỗi: $out2"
[ ! -f "$HOME/.cache/thumbnails/large/c.png" ] || fail 'clean_confirm không dọn'
out3=$(printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"e2e","version":"1"}}}' \
  "{\"jsonrpc\":\"2.0\",\"id\":5,\"method\":\"tools/call\",\"params\":{\"name\":\"clean_confirm\",\"arguments\":{\"confirm_code\":\"$code\"}}}" | "$CLI" --mcp)
echo "$out3" | grep -qE '"isError" *: *true' || fail 'mã xác nhận dùng lại được – phải bị từ chối'

echo "OK – mọi bước chạy đúng"
