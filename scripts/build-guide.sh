#!/usr/bin/env bash
# tCleanKit – dựng Hướng dẫn sử dụng nhúng trong app: docs/*.md → assets/guide/*.html → assets/tck_guide.res (lazres).
# Sửa docs/huong-dan-su-dung.md / docs/user-guide.md / docs/huong-dan-dong-lenh.md xong chạy lại script này rồi commit.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/gen_guide.py
rm -f assets/tck_guide.res
xargs -a assets/guide/reslist.txt lazres assets/tck_guide.res >/dev/null
ls -la assets/tck_guide.res
