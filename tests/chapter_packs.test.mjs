import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { splitChapters } from '../tools/chapter_packs.mjs';
import { inventory } from '../tools/pack_inventory.mjs';

function fixture(files) {
  const data = Buffer.alloc(4096);
  data.write('GDPC');
  data.writeUInt32LE(4, 4);
  data.writeUInt32LE(2, 20);
  data.writeBigUInt64LE(112n, 24);
  data.writeBigUInt64LE(1024n, 32);
  data.writeUInt32LE(Object.keys(files).length, 1024);
  let cursor = 1028;
  let start = 112;
  for (const [name, content] of Object.entries(files)) {
    const width = Math.ceil(name.length / 4) * 4;
    data.writeUInt32LE(width, cursor);
    data.write(name, cursor + 4);
    cursor += 4 + width;
    data.writeBigUInt64LE(BigInt(start - 112), cursor);
    data.writeBigUInt64LE(BigInt(content.length), cursor + 8);
    data.fill(0x35, cursor + 16, cursor + 32);
    cursor += 36;
    data.write(content, start);
    start += Math.ceil(content.length / 16) * 16;
  }
  return data.subarray(0, cursor);
}

function output(t) {
  const dir = mkdtempSync(join(tmpdir(), 'chapter-packs-'));
  t.after(() => rmSync(dir, { recursive: true }));
  return join(dir, 'new');
}

test('routes imported data and metadata together, keeping boot files in core', t => {
  const dir = output(t);
  const original = fixture({
    '.godot/uid_cache.bin': 'uid',
    'main.gdc': 'script',
    '.godot/imported/a.ctex': 'pixel',
    'assets/a.png.import': '[remap]\npath="res://.godot/imported/a.ctex"\n',
    'assets/b.ogg': 'shared track',
    'assets/end.png': 'end',
    'assets/font.ttf': 'font',
  });
  const before = Buffer.from(original);
  const result = splitChapters(original, {
    'assets/a.png': ['1'], 'assets/b.ogg': ['2', '8'],
    'assets/end.png': ['ending'], 'assets/font.ttf': ['core', '1'],
  }, dir);
  assert.deepEqual(original, before);
  assert.equal(result.files, 7);
  function names(group) {
    const data = readFileSync(join(dir, group + '.pck'));
    assert.ok(data.subarray(-20, -4).equals(Buffer.alloc(16, 0x35)));
    return inventory(data).resources.map(row => row.path);
  }
  assert.deepEqual(names('core'), ['res://.godot/uid_cache.bin', 'res://main.gdc', 'res://assets/font.ttf']);
  assert.deepEqual(names('chapter_01'), ['res://.godot/imported/a.ctex', 'res://assets/a.png.import']);
  assert.deepEqual(names('late_shared'), ['res://assets/b.ogg']);
  assert.deepEqual(names('ending'), ['res://assets/end.png']);
  assert.ok(readFileSync(join(dir, 'chapter_01.pck')).includes('pixel'));
});

test('fails before writing on missing or invalid mappings and never overwrites a directory', t => {
  const dir = output(t);
  const asset = fixture({ 'assets/x.png': 'x' });
  assert.throws(() => splitChapters(asset, {}, dir), /assets\/x.png/);
  assert.throws(() => splitChapters(asset, { 'assets/x.png': ['9'] }, dir), /assets\/x.png/);
  splitChapters(fixture({ 'docs/impact-reference.png': 'ref' }), {}, dir);
  assert.throws(() => splitChapters(asset, { 'assets/x.png': ['1'] }, dir), /EEXIST/);
});

test('special packs cannot bypass usage checks or write to arbitrary destinations', t => {
  const dir = output(t);
  const key = 'assets/river.png';
  const asset = fixture({ [key]: 'river' });
  assert.throws(() => splitChapters(asset, {}, dir), /river.png/);
  assert.throws(() => splitChapters(asset, { [key]: ['9'] }, dir), /river.png/);
  assert.throws(() => splitChapters(asset, { [key]: ['1'] }, dir, { [key]: 'unknown' }), /river.png/);
});

function webExport(t, files) {
  const dir = output(t);
  mkdirSync(dir);
  const pack = fixture(files);
  const html = `const GODOT_CONFIG = {"fileSizes":{"index.pck":${pack.length}}};
const PACK_PARTS = [];
const CHAPTER_PACKS = null;`;
  writeFileSync(join(dir, 'index.pck'), pack);
  writeFileSync(join(dir, 'index.html'), html);
  return { dir, html };
}

test('chapter export lists verified parts per PCK without enabling full-pack downloads', t => {
  const expected = {
    core: 'main.gdc', shared: 'assets/fx/museum_vfx.png', late_shared: 'assets/bosses/black_swan.png',
    egg: 'assets/fengchia/sheet.png', records: 'assets/ghost-ship/sea.png',
    city: 'assets/museum-outlet.png', deferred: 'assets/river.png',
    chapter_01: 'assets/station-transit.png', chapter_02: 'assets/sogo-night.png',
    chapter_03: 'assets/props/errand_10.png', chapter_04: 'assets/chaoma-street.png',
    chapter_05: 'assets/district3.png', chapter_06: 'assets/dadu-night.png',
    chapter_07: 'assets/props/coast.png', chapter_08: 'assets/fx/crane_vfx.png',
    ending: 'assets/ghost-ship/wrath.png',
  };
  const { dir } = webExport(t, Object.fromEntries(Object.values(expected).map(path => [path, 'x'])));
  execFileSync(process.execPath, ['tools/split_pack.mjs', dir, '--chapters']);
  const page = readFileSync(join(dir, 'index.html'), 'utf8');
  assert.ok(page.includes('const PACK_PARTS = [];'));
  const packs = JSON.parse(page.match(/const CHAPTER_PACKS = (.*);/)[1]);
  assert.deepEqual(Object.keys(packs).sort(), Object.keys(expected).sort());
  for (const [group, parts] of Object.entries(packs)) {
    const data = Buffer.concat(parts.map(([name, size]) => {
      const part = readFileSync(join(dir, name));
      assert.equal(part.length, size);
      assert.ok(size < 95_000_000);
      assert.equal(name, `pack-${createHash('sha256').update(part).digest('hex')}.bin`);
      return part;
    }));
    assert.deepEqual(inventory(data).resources.map(row => row.path), ['res://' + expected[group]]);
  }
});

test('an incomplete chapter export fails without changing the original page', t => {
  const { dir, html } = webExport(t, { 'main.gdc': 'script', 'assets/vendor.png': 'shared' });
  assert.throws(() => execFileSync(process.execPath, ['tools/split_pack.mjs', dir, '--chapters'],
    { stdio: 'pipe' }), /Missing.*chapter_01/);
  assert.equal(readFileSync(join(dir, 'index.html'), 'utf8'), html);
});
