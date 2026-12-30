#!/usr/bin/env bash
# Ghi chú phát hành tự sinh từ lịch sử git – dùng cho GitHub Release (tCleanKit, tCleanKit-releases)
# và trường notes của tCleanKit-update.json → khung "Có gì mới" trong hộp Có bản mới của app.
#   scripts/release-notes.sh <thẻ mới, VD v0.1.3> [thẻ trước]   (thẻ trước mặc định: thẻ v* gần nhất trước HEAD)
# Mỗi commit (bỏ commit chỉ đổi bản web web/ hay CI) = một dòng; commit gộp PR (squash) thêm các dòng "* …"
# trong thân làm mục con (bỏ dòng kỹ thuật Web: / i18n / CI / test). Bỏ dòng Co-Authored-By / Claude-Session, bỏ " (#n)".
set -euo pipefail
tag="$1"
prev="${2:-}"
if [ -z "$prev" ]; then
  # chạy theo thẻ: HEAD đã mang thẻ mới → tìm thẻ trước HEAD^
  if git rev-parse -q --verify "refs/tags/$tag" >/dev/null && [ "$(git rev-list -n1 "$tag")" = "$(git rev-parse HEAD)" ]; then
    prev=$(git describe --tags --abbrev=0 --match 'v*' HEAD^ 2>/dev/null || true)
  else
    prev=$(git describe --tags --abbrev=0 --match 'v*' HEAD 2>/dev/null || true)
  fi
fi
range="HEAD"; [ -n "$prev" ] && range="$prev..HEAD"
# chỉ TÍNH NĂNG / SỬA LỖI (tGKIT mục 11): commit chạm mã app, mỗi dòng qua bộ lọc chung tKit (chép y nguyên từ tFolderAudit)
NF="$(dirname "$0")/tkit-notes-filter.sh"

echo "Có gì mới trong tCleanKit $tag:"
n=0
while IFS= read -r h; do
  [ -z "$h" ] && continue
  subj=$(git log -1 --format=%s "$h" | sed -E 's/ \(#[0-9]+\)$//')
  subj=$(printf '%s\n' "$subj" | bash "$NF")   # bộ lọc chung tKit: bỏ dòng hạ tầng / tên tệp / thông tin cá nhân
  [ -z "$subj" ] && continue
  case "$subj" in Merge\ *|Revert\ \"Merge*|"Initial commit"|TS-SKILL*|Skill\ *|i18n:*|"Ghi chú phát hành"*|CI:*|CI\ *) continue ;; esac   # việc nội bộ – người dùng không thấy
  echo "- $subj"
  n=$((n + 1))
  { git log -1 --format=%b "$h" | grep -E '^\* ' || true; } | sed -E 's/^\* +//; s/ \(#[0-9]+\)$//' | while IFS= read -r l; do
    l=$(printf '%s\n' "$l" | bash "$NF"); [ -z "$l" ] && continue
    [ "$l" = "$subj" ] && continue
    # dòng kỹ thuật không cần cho người dùng
    echo "$l" | grep -qiE '^(web|i18n|ci|test|e2e|merge|sửa ci|docs?)\b' && continue
    echo "  · $l"
  done
done < <(git log --no-merges --format=%H "$range" -- src lang '*.lpr' '*.lpi' | head -40)
[ "$n" = 0 ] && echo "- Sửa lỗi nhỏ và cải thiện độ ổn định."
echo
echo "Bản Windows 64-bit portable: giải nén, chạy tCleanKit.exe (không cần cài đặt; vài mục dọn hệ thống cần chạy bằng quyền quản trị). Bản đang dùng tự cập nhật."
[ -n "$prev" ] && echo "So với $prev."
exit 0
