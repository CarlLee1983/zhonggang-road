import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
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
  assert.deepEqual(names('shared'), ['res://assets/b.ogg']);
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
