// Lõi Quét thư mục (public/junk.js): thư mục dựng lại được chỉ nhận khi có tệp đánh dấu, dự án ít dùng, nhóm tệp rác
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { analyze, toCsv, fmtSize, DIR_RULES, FILE_RULES } from '../public/junk.js';

const NOW = Date.UTC(2026, 11, 15), DAY = 86400000;
const f = (p, s = 1000, age = 1) => ({ p, s, m: NOW - age * DAY });

test('quy tắc: đủ vi / en / cách dọn, id không trùng, mức 0 / 1', () => {
  for (const r of [...DIR_RULES, ...FILE_RULES]) {
    assert.ok(r.vi && r.en && r.how_vi && r.how_en, r.id);
    assert.ok([0, 1].includes(r.risk), r.id);
  }
  assert.equal(new Set(DIR_RULES.map((r) => r.id)).size, DIR_RULES.length);
  assert.equal(new Set(FILE_RULES.map((r) => r.id)).size, FILE_RULES.length);
});

test('dự án: node_modules cạnh package.json, target cạnh Cargo.toml; "build" không đánh dấu thì bỏ qua', () => {
  const files = [
    f('web/package.json', 500, 400), f('web/src/index.js', 900, 400),
    f('web/node_modules/a/index.js', 5_000_000, 400), f('web/node_modules/a/node_modules/b/x.js', 1_000_000, 400),
    f('rs/Cargo.toml', 300, 2), f('rs/src/main.rs', 300, 2), f('rs/target/debug/app', 40_000_000, 2),
    f('photos/build/IMG_1.jpg', 3_000_000, 10), // thư mục "build" của người dùng – không có tệp đánh dấu
    f('py/__pycache__/m.cpython-312.pyc', 2000, 5), f('py/.venv/pyvenv.cfg', 100, 5), f('py/.venv/lib/x.py', 9000, 5),
    f('web/.git/objects/pack/p.pack', 99_000_000, 1), // .git không tính vào lần sửa gần nhất
  ];
  const r = analyze(files, { now: NOW, staleDays: 90 });
  const ids = r.artifacts.map((a) => a.rule.id + ':' + a.path).sort();
  assert.deepEqual(ids, ['node_modules:web/node_modules', 'py-cache:py/__pycache__', 'py-venv:py/.venv', 'rust-target:rs/target']);
  const nm = r.artifacts.find((a) => a.rule.id === 'node_modules');
  assert.equal(nm.bytes, 6_000_000); assert.equal(nm.files, 2); // node_modules lồng nhau gộp vào thư mục ngoài cùng
  const web = r.projects.find((p) => p.root === 'web'), rs = r.projects.find((p) => p.root === 'rs');
  assert.equal(web.stale, true); assert.equal(rs.stale, false);
  assert.equal(web.last, NOW - 400 * DAY);
  assert.equal(r.projects[0].root, 'web'); // ít dùng xếp trước
  assert.ok(!r.artifacts.some((a) => a.path.startsWith('photos')));
});

test('tệp rác: tải dở, bộ cài, tệp nén đã giải nén, kết xuất, rác hệ thống; không nhận nhầm', () => {
  const files = [
    f('Downloads/video.mp4.crdownload', 100_000), f('Downloads/tool-setup-x64.exe', 80_000_000, 200), f('Downloads/app.exe', 5_000_000),
    f('Tools/portable.exe', 5_000_000), f('Downloads/ubuntu.iso', 6e9, 300),
    f('Downloads/fonts.zip', 2_000_000), f('Downloads/fonts/a.ttf', 100_000), f('Downloads/other.zip', 2_000_000),
    f('crash/app.dmp', 300_000_000), f('Photos/Thumbs.db', 40_000), f('Photos/.DS_Store', 6000), f('Docs/~$bao-cao.docx', 162),
    f('Docs/bao-cao.docx', 50_000), f('Docs/old.tmp', 100, 3), f('Docs/new.tmp', 100, 0),
    f('logs/server.log', 50_000_000), f('logs/small.log', 1000), f('proj/npm-debug.log', 3000), f('src/a.c.orig', 300),
  ];
  const r = analyze(files, { now: NOW });
  const g = Object.fromEntries(r.groups.map((x) => [x.rule.id, x.items.map((i) => i.p).sort()]));
  assert.deepEqual(g.partial, ['Downloads/video.mp4.crdownload']);
  assert.deepEqual(g.installers, ['Downloads/app.exe', 'Downloads/tool-setup-x64.exe', 'Downloads/ubuntu.iso']);
  assert.deepEqual(g.extracted, ['Downloads/fonts.zip']);
  assert.deepEqual(g.dumps, ['crash/app.dmp']);
  assert.deepEqual(g.litter, ['Docs/old.tmp', 'Docs/~$bao-cao.docx', 'Photos/.DS_Store', 'Photos/Thumbs.db']);
  assert.deepEqual(g.biglogs, ['logs/server.log']);
  assert.deepEqual(g.toollogs, ['proj/npm-debug.log']);
  assert.deepEqual(g.editor, ['src/a.c.orig']);
  const all = Object.values(g).flat();
  for (const keep of ['Tools/portable.exe', 'Docs/bao-cao.docx', 'Docs/new.tmp', 'logs/small.log', 'Downloads/other.zip', 'Downloads/fonts/a.ttf']) assert.ok(!all.includes(keep), keep);
  assert.equal(r.safe + r.consider, r.groups.reduce((t, x) => t + x.bytes, 0));
});

test('tệp trong thư mục dự án đã nhận diện không bị tính hai lần', () => {
  const r = analyze([f('a/package.json'), f('a/node_modules/x/setup.exe', 1e6), f('a/node_modules/x/core.dmp', 1e6)], { now: NOW });
  assert.equal(r.groups.length, 0);
  assert.equal(r.artifacts[0].bytes, 2e6);
});

test('CSV + cỡ', () => {
  assert.equal(toCsv(['a', 'b'], [['x;y', 'q"z']]), '﻿a;b\r\n"x;y";"q""z"\r\n');
  assert.equal(fmtSize(1536, 'vi'), '1,50 KB'); assert.equal(fmtSize(1536, 'en'), '1.50 KB'); assert.equal(fmtSize(12, 'en'), '12 B');
});
