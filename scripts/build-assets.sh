#!/usr/bin/env bash
# tCleanKit – dựng tài nguyên nhúng bằng lazres:
#   assets/tck_assets.res  biểu tượng Lucide, logo, logo app tinsoftware khác, phông (bản giao diện)
#   assets/tck_data.res    bộ quy tắc dọn data/rules.json → RULES_JSON, sysapps.json → SYSAPPS_JSON, devjunk.json → DEVJUNK_JSON (cả bản giao diện lẫn dòng lệnh)
# Cần: python3 (cairosvg, pillow), npm, lazres (đi kèm Lazarus).
set -euo pipefail
cd "$(dirname "$0")/.."
TMP=$(mktemp -d)
( cd "$TMP" && npm pack lucide-static@1.86.0 --silent >/dev/null &&
  mkdir lucide && tar xzf lucide-static-*.tgz -C lucide )
python3 scripts/gen_assets.py "$TMP/lucide/package/icons"
python3 -c "import json;json.load(open('data/rules.json'));json.load(open('data/sysapps.json'));json.load(open('data/devjunk.json'))"   # bộ quy tắc, danh mục ứng dụng cài sẵn phải là JSON hợp lệ
rm -f assets/tck_assets.res assets/tck_data.res
# lazres nhận tham số "file=TÊN"; chạy theo lô để tránh dòng lệnh quá dài
xargs -a assets/gen/reslist.txt lazres assets/tck_assets.res >/dev/null
lazres assets/tck_data.res data/rules.json=RULES_JSON data/sysapps.json=SYSAPPS_JSON data/devjunk.json=DEVJUNK_JSON >/dev/null
rm -rf "$TMP"
ls -la assets/tck_assets.res assets/tck_data.res
