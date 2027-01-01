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
# liên kết trong thư mục cache trỏ ra tài liệu: quét / dọn KHÔNG được đi theo (Linux / macOS cần faSymLink trong FindFirst)
mk "$HOME/Private/khong-xoa.txt" 2000
ln -s "$HOME/Private" "$HOME/.cache/pip/http-v2/link-ra-ngoai"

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

echo '== tìm & khôi phục từng tệp (--restore): trùng tên không ghi đè, trả vào thư mục khác'
"$CLI" --clean --rules lin.thumbs,ai.pip --mode quarantine --yes > /dev/null
set +e; "$CLI" --restore a.png > /dev/null; rc=$?; set -e
[ $rc -eq 3 ] || fail "--restore thiếu --yes phải trả mã 3, được $rc"
mkdir -p "$HOME/.cache/thumbnails/large" && echo moi > "$HOME/.cache/thumbnails/large/a.png"
"$CLI" --restore thumbnails/large/a.png --yes > /dev/null || fail '--restore lỗi'
[ "$(cat "$HOME/.cache/thumbnails/large/a.png")" = moi ] || fail '--restore ghi đè tệp đang có'
ls "$HOME/.cache/thumbnails/large/" | grep -q '(' || fail '--restore không đặt tên mới khi trùng'
[ ! -f "$HOME/.cache/pip/http-v2/x/y.body" ] || fail '--restore trả cả tệp không chọn'
mkdir -p "$T/nhan"
"$CLI" --restore y.body --to "$T/nhan" --yes > /dev/null || fail '--restore --to lỗi'
[ -f "$T/nhan/y.body" ] || fail '--restore --to không trả vào thư mục chọn'
rm -f "$HOME/.cache/thumbnails/large/a.png"

echo '== dọn theo mức an toàn (An toàn xoá hẳn) + Thùng rác'
"$CLI" --clean --rules dev.npm,lin.trash --yes
[ ! -f "$HOME/.npm/_cacache/content-v2/sha512/aa/bb" ] || fail 'npm cache còn'
[ ! -f "$HOME/.local/share/Trash/files/old.txt" ] || fail 'Thùng rác chưa dọn'

echo '== cách ly → xả'
"$CLI" --clean --rules br.chrome.unix --mode quarantine --yes
run=$("$CLI" --history | grep -oE '[0-9]{8}-[0-9]{6}(-[0-9]+)?' | head -1)
"$CLI" --purge "$run"
[ -z "$(ls -A "$TCK_DATA/quarantine/$run" 2>/dev/null)" ] || fail 'xả cách ly chưa xoá'

echo '== báo cáo dọn (HTML / CSV, báo cáo sạch)'
"$CLI" --report "$T/r.html" > /dev/null || fail '--report html lỗi'
grep -q 'tCleanKit' "$T/r.html" || fail 'báo cáo thiếu thương hiệu'
grep -q 'lin.thumbs\|ai.pip\|Pip\|pip' "$T/r.html" || fail 'báo cáo thiếu mục dọn'
"$CLI" --report "$T/r.csv" --run "$run" > /dev/null || fail '--report csv lỗi'
head -1 "$T/r.csv" | grep -q 'run_id' || fail 'CSV thiếu dòng tiêu đề'
grep -q "$run" "$T/r.csv" || fail 'CSV thiếu lần dọn'
"$CLI" --report "$T/c.html" --clean-report --org 'Cong ty A' > /dev/null || fail '--clean-report lỗi'
grep -q 'Cong ty A' "$T/c.html" || fail 'báo cáo sạch thiếu tên đơn vị'
! grep -q 'generator' "$T/c.html" || fail 'báo cáo sạch (dùng thử Pro) còn thương hiệu'
TCK_PRO_TEST=locked "$CLI" --report "$T/l.html" --clean-report > /dev/null
grep -q 'generator' "$T/l.html" || fail 'hết Pro mà báo cáo sạch vẫn bỏ thương hiệu'

echo '== không đụng dữ liệu người dùng'
[ -f "$HOME/Documents/bao-cao.docx" ] || fail 'mất tài liệu người dùng!'
[ -f "$HOME/.config/google-chrome/Default/Login Data" ] || fail 'mất Login Data của Chrome!'

echo '== chốt chặn đường dẫn thật: biến môi trường trỏ vào gốc ổ / thư mục người dùng → quy tắc bỏ qua (quét chỉ đọc)'
cat > "$T/rules-bad.json" <<'EOF2'
{"version":1,"date":"2000-01-01","groups":[{"id":"system","vi":"Hệ thống","en":"System"}],"rules":[
{"id":"x.root","group":"system","os":["linux","mac"],"vi":"Gốc","paths":["%TCK_E2E_ROOT%"],"risk":0,"on":true},
{"id":"x.home","group":"system","os":["linux","mac"],"vi":"Nhà","paths":["%TCK_E2E_HOME%"],"risk":0,"on":true},
{"id":"x.ok","group":"system","os":["linux","mac"],"vi":"Được","paths":["%TCK_E2E_HOME%/.cache/thumbnails"],"risk":0,"on":true}]}
EOF2
mk "$HOME/.cache/thumbnails/large/c.png" 1000
TCK_RULES="$T/rules-bad.json" TCK_E2E_ROOT=/ TCK_E2E_HOME="$HOME" "$CLI" --scan --json --rules x.root,x.home,x.ok > "$T/bad.json"
python3 - "$T/bad.json" <<'EOF2'
import json, sys
d = {r['id']: r for r in json.load(open(sys.argv[1]))['rules']}
assert d['x.root']['bytes'] <= 0 and d['x.home']['bytes'] <= 0, 'quy tắc trỏ vào / hoặc HOME vẫn quét được: %r' % d
assert d['x.ok']['bytes'] > 0, 'quy tắc hợp lệ không quét được: %r' % d['x.ok']
EOF2
# dọn chỉ với HOME tạm của bài thử (không bao giờ trỏ vào / thật)
TCK_RULES="$T/rules-bad.json" TCK_E2E_HOME="$HOME" "$CLI" --clean --rules x.home --yes > /dev/null || true
[ -f "$HOME/Documents/bao-cao.docx" ] || fail 'chốt chặn hỏng: mất tài liệu người dùng!'

echo '== Thùng rác (freedesktop): Path= trong .trashinfo mã hoá URL'
mk "$HOME/.cache/thumbnails/large/có dấu %.png" 1000
"$CLI" --clean --rules lin.thumbs --mode recycle --yes > /dev/null
grep -rq '^Path=.*/c%C3%B3%20d%E1%BA%A5u%20%25\.png$' "$HOME/.local/share/Trash/info/" || fail '.trashinfo chưa mã hoá đường dẫn'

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

echo '== Thêm vào trợ lý AI (--mcp-install): tệp Claude Desktop hai khối { } + mcpServers đặt nhầm trong preferences'
H2=$T/mcphome; mkdir -p "$H2/.config/Claude" "$H2/.cursor" "$H2/.codex"
printf '{"preferences":{"z":1.25,"mcpServers":{"tcleankit":{}}}}\n{"mcpServers":{"x":{"command":"y"}}}\n' > "$H2/.config/Claude/claude_desktop_config.json"
printf 'model = "m"\n' > "$H2/.codex/config.toml"
M="env HOME=$H2 XDG_CONFIG_HOME= PATH=/usr/bin:/bin"
$M "$CLI" --mcp-install all > "$T/mi.txt" || { cat "$T/mi.txt"; fail '--mcp-install lỗi'; }
python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['mcpServers']['tcleankit']['args']==['--mcp'] and 'x' in d['mcpServers'] and 'mcpServers' not in d['preferences'] and d['preferences']['z']==1.25, d" "$H2/.config/Claude/claude_desktop_config.json" || fail '--mcp-install Claude Desktop sai'
python3 -c "import json,sys; assert 'tcleankit' in json.load(open(sys.argv[1]))['mcpServers']" "$H2/.cursor/mcp.json" && grep -q '^\[mcp_servers.tcleankit\]' "$H2/.codex/config.toml" || fail '--mcp-install Cursor / Codex sai'
ls "$H2/.config/Claude/" | grep -q 'bak-tck-' || fail '--mcp-install không sao lưu'
$M "$CLI" --lang vi --mcp-clients > "$T/mc.txt"; grep -q '^claude-desktop .*đã thêm' "$T/mc.txt" || fail '--mcp-clients sai'
$M "$CLI" --mcp-uninstall cursor > /dev/null && ! grep -q tcleankit "$H2/.cursor/mcp.json" || fail '--mcp-uninstall sai'

echo '== Ứng dụng › Dung lượng ứng dụng (--apps: danh mục + tự phát hiện, không đi theo symlink)'
H4=$T/apphome; mkdir -p "$H4/.config/discord/Cache" "$H4/.config/BigThing" "$H4/.config/tiny" "$H4/.local/share"
head -c 3000000 /dev/urandom > "$H4/.config/discord/Cache/a"; head -c 2500000 /dev/urandom > "$H4/.config/BigThing/b"
echo x > "$H4/.config/tiny/c"; ln -s "$H4/.config/BigThing" "$H4/.local/share/LinkToBig"
env HOME=$H4 "$CLI" --lang vi --apps --min 2 > "$T/apps.txt"
grep -q '^Discord .*Liên lạc' "$T/apps.txt" && grep -q '^BigThing .*Tự phát hiện' "$T/apps.txt" || fail '--apps thiếu ứng dụng'
! grep -q -e '^tiny' -e 'LinkToBig' "$T/apps.txt" || fail '--apps hiện mục nhỏ / đi theo symlink'

echo '== Phần mềm › tệp còn sót sau khi gỡ (--leftovers → cách ly → hoàn tác)'
H5=$T/lefthome; mkdir -p "$H5/.config/foobar-studio/sub" "$H5/.cache/FooBar Studio" "$H5/.local/share/Acme Soft/FooBar Studio" "$H5/.config/foobar-studio-x"
echo a > "$H5/.config/foobar-studio/sub/a.txt"; echo b > "$H5/.cache/FooBar Studio/b.bin"; echo c > "$H5/.local/share/Acme Soft/FooBar Studio/c"
echo keep > "$H5/.local/share/Acme Soft/other.txt"; ln -s "$H5/.local/share/Acme Soft" "$H5/.config/foobar-studio/lnk"
L="env HOME=$H5"
set +e; $L "$CLI" --lang vi --leftovers "FooBar Studio 2.1 (x64)" --publisher "Acme Soft" > "$T/left.txt"; rc=$?; set -e
[ $rc = 3 ] || fail "--leftovers thiếu --yes phải trả mã 3 (được $rc)"
[ "$(grep -c "^ .*$H5" "$T/left.txt")" = 3 ] && ! grep -q 'foobar-studio-x' "$T/left.txt" || fail '--leftovers tìm sai'
$L "$CLI" --leftovers "FooBar Studio 2.1 (x64)" --publisher "Acme Soft" --yes > "$T/left2.txt" || fail '--leftovers --yes lỗi'
[ ! -e "$H5/.config/foobar-studio/sub" ] && [ ! -e "$H5/.cache/FooBar Studio" ] && [ ! -e "$H5/.local/share/Acme Soft/FooBar Studio" ] || fail 'tệp còn sót chưa dọn hết'
[ -f "$H5/.local/share/Acme Soft/other.txt" ] && [ -d "$H5/.config/foobar-studio-x" ] || fail '--leftovers dọn nhầm thư mục khác / đi theo symlink'
run=$(grep -oE '[0-9]{8}-[0-9]{6}(-[0-9]+)?' "$T/left2.txt" | head -1)
$L "$CLI" --undo "$run" > /dev/null
[ "$(cat "$H5/.config/foobar-studio/sub/a.txt")" = a ] && [ -f "$H5/.local/share/Acme Soft/FooBar Studio/c" ] || fail 'hoàn tác tệp còn sót không trả lại'

echo '== Hệ thống (--system-apps --name: lời khuyên theo danh mục · --startup-apps: autostart, tệp người dùng ghi đè)'
"$CLI" --lang vi --system-apps --name Microsoft.BingWeather | grep -q '^Gỡ được' || fail 'BingWeather phải là Gỡ được'
"$CLI" --lang vi --system-apps --name Microsoft.WindowsStore | grep -q '^Nên giữ' || fail 'Microsoft Store phải là Nên giữ'
"$CLI" --lang vi --system-apps --name Microsoft.HEVCVideoExtension | grep -q '^Nên giữ' || fail 'bộ giải mã phải là Nên giữ'
"$CLI" --lang vi --system-apps --name Microsoft.XboxIdentityProvider | grep -q '^Nên giữ' || fail 'Xbox Identity phải là Nên giữ'
"$CLI" --lang vi --system-apps --name Microsoft.GamingApp | grep -q '^Cân nhắc' || fail 'Xbox phải là Cân nhắc'
"$CLI" --lang vi --system-apps --name MicrosoftWindows.Client.CBS | grep -q '^Nên giữ' || fail 'thành phần Windows phải là Nên giữ'
H6=$T/autohome; mkdir -p "$H6/cfg/autostart"
printf '[Desktop Entry]\nName=Chat App\nExec=/opt/chat --min\n' > "$H6/cfg/autostart/chat.desktop"
printf '[Desktop Entry]\nName=Updater\nExec=/opt/upd\nHidden=true\n' > "$H6/cfg/autostart/upd.desktop"
env XDG_CONFIG_HOME="$H6/cfg" "$CLI" --lang vi --startup-apps > "$T/start.txt"
grep -q 'Chat App' "$T/start.txt" && grep -q '/opt/chat --min' "$T/start.txt" || fail '--startup-apps thiếu mục'
grep 'Updater' "$T/start.txt" | grep -qv 'bật' || fail 'mục Hidden=true phải là đã tắt'

echo '== Dung lượng › Chuyển sang ổ khác (--move / --move-back, /dev/shm làm "ổ khác")'
if [ -d /dev/shm ] && [ "$(stat -c %d /dev/shm)" != "$(stat -c %d "$T")" ]; then
  H3=$T/relhome; mkdir -p "$H3/.gradle/caches/x" "$H3/.gradle/wrapper"
  head -c 300000 /dev/urandom > "$H3/.gradle/caches/x/a.jar"; echo hi > "$H3/.gradle/wrapper/b.txt"
  ln -s ../wrapper/b.txt "$H3/.gradle/caches/lnk"; chmod +x "$H3/.gradle/wrapper/b.txt"
  SUM0=$(cd "$H3/.gradle" && find . -type f -exec sha256sum {} + | sort | sha256sum)
  DST=$(mktemp -d /dev/shm/tck-e2e.XXXX); trap 'rm -rf "$T" "$DST"' EXIT
  R="env HOME=$H3 PATH=/usr/bin:/bin"
  $R "$CLI" --lang vi --relocate > "$T/rel.txt"; grep -q '^gradle ' "$T/rel.txt" || fail '--relocate không thấy gradle'
  set +e; $R "$CLI" --move gradle --to "$DST" > /dev/null; rc=$?; set -e
  [ $rc = 3 ] || fail "--move thiếu --yes phải trả mã 3 (được $rc)"
  $R "$CLI" --move gradle --to "$DST" --yes > /dev/null || fail '--move lỗi'
  [ -L "$H3/.gradle" ] && [ -d "$DST/Gradle/.gradle/caches" ] || fail '--move chưa tạo liên kết / chưa chép'
  [ ! -e "$H3/.gradle.tck-old" ] || fail '--move còn để lại .tck-old'
  [ "$(cat "$H3/.gradle/caches/lnk")" = hi ] && [ -x "$H3/.gradle/wrapper/b.txt" ] || fail '--move làm hỏng liên kết / quyền tệp'
  $R "$CLI" --move-back gradle --yes > /dev/null || fail '--move-back lỗi'
  [ -d "$H3/.gradle" ] && [ ! -L "$H3/.gradle" ] && [ ! -e "$DST/Gradle" ] || fail '--move-back chưa trả về chỗ cũ'
  SUM1=$(cd "$H3/.gradle" && find . -type f -exec sha256sum {} + | sort | sha256sum)
  [ "$SUM0" = "$SUM1" ] && [ -L "$H3/.gradle/caches/lnk" ] || fail 'dữ liệu sau khi đưa về không khớp'
  grep -q 'back$' "$TCK_DATA/moves.tsv" || fail 'thiếu nhật ký moves.tsv'
else
  echo '  (bỏ qua – không có /dev/shm khác phân vùng)'
fi

echo '== AI & Lập trình › Dự án ít dùng (--projects: cần tệp dự án bên cạnh, dự án cũ đánh dấu *)'
P=$T/proj; mkdir -p "$P/old/node_modules/a" "$P/new/.venv" "$P/loose/node_modules" "$P/rs/target"
echo '{}' > "$P/old/package.json"; head -c 20000 /dev/zero > "$P/old/node_modules/a/x.js"; touch -d '2020-01-01' "$P/old/package.json"
echo x > "$P/new/main.py"; echo 'home=/usr' > "$P/new/.venv/pyvenv.cfg"; echo z > "$P/loose/node_modules/z"
echo '[package]' > "$P/rs/Cargo.toml"; echo b > "$P/rs/target/b"
"$CLI" --lang vi --projects "$P" > "$T/proj.txt" || fail '--projects lỗi'
grep -q "^\* $P/old " "$T/proj.txt" || fail '--projects không đánh dấu dự án ít dùng'
grep -q "$P/new " "$T/proj.txt" && grep -q "$P/rs " "$T/proj.txt" || fail '--projects thiếu .venv / target'
grep -q "$P/loose" "$T/proj.txt" && fail '--projects nhận node_modules không có package.json'

echo '== Phần mềm › Đang chạy (--running: chỉ xem)'
"$CLI" --lang vi --running > "$T/run.txt" || fail '--running lỗi'
grep -q "^Thời gian hoạt động:" "$T/run.txt" && grep -q "^RAM:" "$T/run.txt" || fail '--running thiếu thời gian hoạt động / RAM'

echo '== Bảng tạm (--clipboard: chỉ xem, không in nội dung)'
rc=0; "$CLI" --lang vi --clipboard > "$T/clip.txt" || rc=$?
[ $rc -eq 0 ] || [ $rc -eq 3 ] || fail '--clipboard lỗi'
grep -q "^Bảng tạm:" "$T/clip.txt" || fail '--clipboard thiếu dòng Bảng tạm'
[ -d "$P/old/node_modules" ] || fail '--projects không được xoá gì'

echo '== extension trình duyệt tKit tinsoftware (--browser-install vào HOME tạm, chương trình nhận Native Messaging)'
H7=$T/home7; mkdir -p "$H7/.config/google-chrome" "$H7/.mozilla"
B="env HOME=$H7 XDG_CONFIG_HOME="
$B "$CLI" --lang vi --browser-status > "$T/bs.txt" || fail '--browser-status lỗi'
grep -q '^Google Chrome *chưa kết nối' "$T/bs.txt" && grep -q '^Microsoft Edge *không có' "$T/bs.txt" || { cat "$T/bs.txt"; fail '--browser-status sai'; }
$B "$CLI" --lang vi --browser-install > "$T/bi.txt" || { cat "$T/bi.txt"; fail '--browser-install lỗi'; }
MF="$H7/.config/google-chrome/NativeMessagingHosts/net.tinsoftware.tck.json"
python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['name']=='net.tinsoftware.tck' and d['type']=='stdio' and d['allowed_origins']==['chrome-extension://nijjajgpikhdjfnophlofihfamkgcmfd/'] and d['path'].endswith(('tckcli','tCleanKit-cli')), d" "$MF" || fail '--browser-install: tệp khai báo Chrome sai'
[ -f "$H7/.mozilla/native-messaging-hosts/net.tinsoftware.tck.json" ] || fail '--browser-install: thiếu tệp khai báo Firefox'
[ ! -e "$H7/.config/microsoft-edge" ] || fail '--browser-install: không được tạo thư mục trình duyệt không có'
$B "$CLI" --lang vi --browser-install chromium > "$T/bi2.txt" || fail '--browser-install chromium lỗi'
[ -f "$H7/.config/chromium/NativeMessagingHosts/net.tinsoftware.tck.json" ] || fail '--browser-install chromium: thiếu tệp khai báo'
$B "$CLI" --lang vi --browser-status | grep -q '^Google Chrome *đã kết nối' || fail '--browser-status sau khi kết nối sai'
$B "$CLI" --lang vi --browser-uninstall > /dev/null || fail '--browser-uninstall lỗi'
[ ! -f "$MF" ] || fail '--browser-uninstall không gỡ tệp khai báo'
python3 "$ROOT/scripts/test_nativehost.py" "$CLI" "$T/nh" || fail 'chương trình nhận Native Messaging (scripts/test_nativehost.py)'

echo '== USB & thẻ nhớ (--usb-junk): chỉ tệp ẩn do hệ điều hành tạo'
U=$T/usb; mkdir -p "$U/.Trashes/501" "$U/.Spotlight-V100/Store" "$U/anh" "$U/System Volume Information"
echo a > "$U/.DS_Store"; echo b > "$U/._IMG_1.jpg"; echo c > "$U/anh/Thumbs.db"; echo d > "$U/.Trashes/501/x"; echo e > "$U/.Spotlight-V100/Store/y"
echo giu > "$U/anh/IMG_1.jpg"; echo giu > "$U/desktop.ini"; echo giu > "$U/System Volume Information/z"; ln -s "$HOME/Documents" "$U/lienket"
"$CLI" --lang vi --usb-junk "$U" | grep -q ': 5 tệp ẩn hệ thống' || { "$CLI" --lang vi --usb-junk "$U"; fail '--usb-junk đếm sai'; }
set +e; "$CLI" --lang vi --usb-junk "$U" --clean > /dev/null; rc=$?; set -e; [ $rc -eq 2 ] || fail '--usb-junk --clean thiếu --yes phải trả mã 2'
[ -f "$U/.DS_Store" ] || fail '--usb-junk --clean không --yes đã xoá'
"$CLI" --lang vi --usb-junk "$U" --clean --yes > /dev/null || fail '--usb-junk --clean --yes lỗi'
[ ! -e "$U/.DS_Store" ] && [ ! -e "$U/._IMG_1.jpg" ] && [ ! -e "$U/anh/Thumbs.db" ] && [ ! -e "$U/.Trashes/501/x" ] || fail '--usb-junk còn sót tệp ẩn'
[ -f "$U/anh/IMG_1.jpg" ] && [ -f "$U/desktop.ini" ] && [ -f "$U/System Volume Information/z" ] || fail '--usb-junk đụng tệp người dùng / hệ thống'

echo '== Sẵn sàng cập nhật · Dự báo dung lượng · Runtime & SDK (chỉ đọc)'
set +e; "$CLI" --lang vi --upgrade-ready > "$T/ur.txt"; rc=$?; set -e; [ $rc -eq 0 ] || [ $rc -eq 3 ] || fail '--upgrade-ready lỗi'
grep -q 'Chỗ trống ổ hệ thống' "$T/ur.txt" || fail '--upgrade-ready thiếu mục chỗ trống'
set +e; "$CLI" --lang vi --forecast > /dev/null; rc=$?; set -e; [ $rc -eq 0 ] || [ $rc -eq 3 ] || fail '--forecast lỗi'
[ -s "$TCK_DATA/space-history.tsv" ] || fail '--forecast không ghi space-history.tsv'
H8=$T/home8; mkdir -p "$H8/.pyenv/versions/3.11.4" "$H8/.pyenv/versions/3.11.9"; echo 3.11.9 > "$H8/.pyenv/version"
env HOME=$H8 "$CLI" --lang vi --sdks --suggested > "$T/sdk.txt" || fail '--sdks lỗi'
grep -q '3.11.4' "$T/sdk.txt" && ! grep -q '3.11.9' "$T/sdk.txt" || { cat "$T/sdk.txt"; fail '--sdks gợi ý sai'; }
[ -d "$H8/.pyenv/versions/3.11.4" ] || fail '--sdks không được xoá gì'

echo '== Chính sách của tổ chức (TCK_POLICY)'
cp "$TCK_DATA/settings.json" "$T/settings.before" 2>/dev/null || true
mkdir -p "$T/rep"
printf '{"org":"Demo","denyRules":["browser"],"cleanMode":"quarantine","quarantineDays":14,"reportDir":"%s"}' "$T/rep" > "$T/policy.json"
TCK_POLICY=$T/policy.json "$CLI" --lang vi --policy | grep -q 'Chính sách của tổ chức: Demo' || fail '--policy không đọc tệp'
echo f > "$U/.DS_Store"
TCK_POLICY=$T/policy.json "$CLI" --lang vi --usb-junk "$U" --clean --yes > /dev/null || fail 'dọn khi có chính sách lỗi'
grep -q ',Demo' "$T/rep/"*.csv || fail 'chính sách: không ghi báo cáo tập trung'
python3 -c "import json,sys; r=json.load(open(sys.argv[1])); r=r if isinstance(r,list) else r.get('runs',r); last=max(r,key=lambda x:x['id']); assert last.get('quarantined',0)>0, last" "$TCK_DATA/runs.json" || fail 'chính sách cleanMode=quarantine không áp dụng'
python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d.get('quarantineDays',7)!=14 and d.get('cleanMode',0)!=1, d" "$TCK_DATA/settings.json" || fail 'chính sách bị lưu đè vào settings.json'
echo '{hong' > "$T/policy.json"
set +e; TCK_POLICY=$T/policy.json "$CLI" --lang vi --policy > /dev/null; rc=$?; set -e; [ $rc -eq 1 ] || fail '--policy tệp lỗi phải trả mã 1'

echo '== Tiện ích trình duyệt (--extensions): liệt kê + dọn dữ liệu của tiện ích đã gỡ'
H9=$T/home9; CP=$H9/.config/google-chrome/Default
IDA=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa; IDB=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb; IDO=cccccccccccccccccccccccccccccccc
mkdir -p "$CP/Extensions/$IDA/1.0_0" "$CP/Extensions/$IDA/2.0_0" "$CP/Extensions/$IDB/3.1_0" "$CP/Extensions/$IDO/9.9_0" "$CP/Local Extension Settings/$IDO" "$CP/Local Extension Settings/$IDA"
printf '{"manifest_version":3,"name":"Cua hang","version":"2.0","update_url":"https://clients2.google.com/service/update2/crx"}' > "$CP/Extensions/$IDA/2.0_0/manifest.json"
cp "$CP/Extensions/$IDA/2.0_0/manifest.json" "$CP/Extensions/$IDA/1.0_0/manifest.json"; head -c 4000 /dev/urandom > "$CP/Extensions/$IDA/1.0_0/old.js"
printf '{"manifest_version":3,"name":"Ngoai cua hang","version":"3.1","permissions":["proxy"],"host_permissions":["<all_urls>"]}' > "$CP/Extensions/$IDB/3.1_0/manifest.json"
head -c 3000 /dev/urandom > "$CP/Local Extension Settings/$IDO/000003.log"; echo giu > "$CP/Local Extension Settings/$IDA/000003.log"
printf '{"extensions":{"settings":{"%s":{"state":1,"location":1,"from_webstore":true,"path":"%s/2.0_0"},"%s":{"state":1,"location":1,"path":"%s/3.1_0"}}}}' $IDA $IDA $IDB $IDB > "$CP/Preferences"
X="env HOME=$H9 XDG_CONFIG_HOME=$H9/.config TCK_EXT_POLICY_DIR=$T/nopol"
$X "$CLI" --lang vi --extensions > "$T/ext.txt" || fail '--extensions lỗi'
grep -q 'Ngoai cua hang' "$T/ext.txt" && grep -q 'ngoài cửa hàng' "$T/ext.txt" || { cat "$T/ext.txt"; fail '--extensions không gắn cờ tiện ích ngoài cửa hàng'; }
$X "$CLI" --lang vi --extensions --junk | grep -q 'Dữ liệu thừa của tiện ích: 3 mục' || { $X "$CLI" --lang vi --extensions --junk; fail '--extensions --junk đếm sai (bản cũ + tiện ích đã gỡ + dữ liệu)'; }
$X "$CLI" --lang vi --extensions --clean-junk --yes > /dev/null || fail '--extensions --clean-junk lỗi'
[ ! -e "$CP/Extensions/$IDA/1.0_0" ] && [ ! -e "$CP/Local Extension Settings/$IDO" ] && [ ! -e "$CP/Extensions/$IDO" ] || fail 'dữ liệu thừa của tiện ích còn sót'
[ -f "$CP/Extensions/$IDA/2.0_0/manifest.json" ] && [ -f "$CP/Extensions/$IDB/3.1_0/manifest.json" ] && [ -f "$CP/Local Extension Settings/$IDA/000003.log" ] || fail 'đã đụng tiện ích đang cài'
[ -f "$CP/Preferences" ] || fail 'đã đụng Preferences'

echo '== Trình duyệt bị đổi cài đặt (--browser-check): chỉ đọc'
R=$T/hijroot; mkdir -p "$R/etc"
printf '127.0.0.1 localhost\n1.2.3.4 www.vietcombank.com.vn\n' > "$R/etc/hosts"
printf '{"search_provider":{}}' > /dev/null
python3 - "$CP/Preferences" <<'PY'
import json,sys; p=sys.argv[1]; d=json.load(open(p)); d['default_search_provider_data']={'template_url_data':{'url':'https://search.example-find.net/?q={searchTerms}','short_name':'Find'}}; json.dump(d,open(p,'w'))
PY
cp "$CP/Preferences" "$T/prefs.before"; cp "$R/etc/hosts" "$T/hosts.before"
set +e; env HOME=$H9 XDG_CONFIG_HOME=$H9/.config TCK_HIJACK_ROOT=$R "$CLI" --lang vi --browser-check > "$T/hij.txt"; rc=$?; set -e
[ $rc -eq 3 ] || { cat "$T/hij.txt"; fail '--browser-check phải trả mã 3 khi có mục nên xem lại'; }
grep -q 'search.example-find.net' "$T/hij.txt" && grep -q 'vietcombank' "$T/hij.txt" || { cat "$T/hij.txt"; fail '--browser-check thiếu mục'; }
cmp -s "$CP/Preferences" "$T/prefs.before" && cmp -s "$R/etc/hosts" "$T/hosts.before" || fail '--browser-check đã sửa tệp'

echo '== Phần mềm độc hại (--malware / --malware-scan qua ClamAV giả – tCleanKit không xoá gì)'
FK=$T/fakeav; mkdir -p "$FK" "$T/avscan"; echo x > "$T/avscan/eicar.com"
printf '#!/bin/sh\nif [ "$1" = "--version" ]; then echo "ClamAV 1.0.3/27150/Tue Dec 29 09:00:00 2026"; exit 0; fi\nfor a in "$@"; do case "$a" in --remove*|--move*) echo BAD; exit 9;; esac; done\necho "%s/avscan/eicar.com: Win.Test.EICAR_HDB-1 FOUND"\necho "Infected files: 1"\nexit 1\n' "$T" > "$FK/clamscan"; chmod +x "$FK/clamscan"
TCK_CLAMSCAN=$FK/clamscan "$CLI" --lang vi --malware | grep -q 'ClamAV 1.0.3' || fail '--malware không đọc được ClamAV'
set +e; TCK_CLAMSCAN=$FK/clamscan "$CLI" --lang vi --malware-scan "$T/avscan" > "$T/av.txt"; rc=$?; set -e
[ $rc -eq 3 ] && grep -q 'phát hiện 1 mục' "$T/av.txt" || { cat "$T/av.txt"; fail '--malware-scan sai'; }
[ -f "$T/avscan/eicar.com" ] || fail '--malware-scan không được tự xoá tệp'

[ -f "$HOME/Private/khong-xoa.txt" ] || fail 'dọn đã đi theo liên kết và xoá tệp ngoài thư mục quy tắc'
[ -f "$HOME/Documents/bao-cao.docx" ] || fail 'đã đụng tài liệu người dùng'

echo "OK – mọi bước chạy đúng"
