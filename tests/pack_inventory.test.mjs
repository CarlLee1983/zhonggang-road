import assert from 'node:assert/strict';
import test from 'node:test';
import { inventory } from '../tools/pack_inventory.mjs';

// A standalone PCK v4 with 16-byte aligned payloads and a trailing index.
function pack(files) {
  const header = Buffer.alloc(112);
  header.write('GDPC');
  header.writeUInt32LE(4, 4);
  header.writeUInt32LE(4, 8);
  header.writeUInt32LE(8, 12);
  header.writeUInt32LE(2, 20);
  header.writeBigUInt64LE(112n, 24);
  const payload = [];
  const count = Buffer.alloc(4);
  count.writeUInt32LE(Object.keys(files).length);
  const index = [count];
  let offset = 0;
  for (const [name, data] of Object.entries(files)) {
    const width = Math.ceil(Buffer.byteLength(name) / 4) * 4;
    const entry = Buffer.alloc(4 + width + 36);
    entry.writeUInt32LE(width);
    entry.write(name, 4);
    entry.writeBigUInt64LE(BigInt(offset), 4 + width);
    entry.writeBigUInt64LE(BigInt(data.length), 12 + width);
    index.push(entry);
    const padded = Buffer.alloc(Math.ceil(data.length / 16) * 16);
    padded.write(data);
    payload.push(padded);
    offset += padded.length;
  }
  header.writeBigUInt64LE(BigInt(112 + offset), 32);
  return Buffer.concat([header, ...payload, ...index]);
}

test('separates stored payload bytes from header, alignment and directory bytes', () => {
  const { resources, totals } = inventory(pack({ 'main.gdc': 'abc' }));
  assert.equal(resources[0].path, 'res://main.gdc');
  assert.equal(resources[0].bytes, 3);
  assert.equal(totals.packBytes, 180);
  assert.equal(totals.payloadBytes, 3);
  assert.equal(totals.overheadBytes, 177);
  assert.equal(totals.byCategory.other, 3);
});

test('uses embedded remaps for source names and keeps metadata separate from assets', () => {
  const remap = '[remap]\npath="res://.godot/imported/a.ctex"\n\0';
  const { resources, totals } = inventory(pack({
    '.godot/imported/a.ctex': 'pixel',
    'assets/street/a.png.import': remap,
    'assets/audio/theme.ogg': 'abcd',
    'assets/audio/station_ambience.ogg': 'abc',
    'assets/audio/fengchia/crowd.ogg': 'ab',
    'assets/audio/station_foley/cart.wav': 'a',
    'assets/fonts/font.ttf': 'xy',
  }));
  assert.equal(resources[0].source, 'res://assets/street/a.png');
  assert.deepEqual(totals.byCategory, { image: 5, music: 4, sfx: 6, font: 2, other: remap.length });
});

test('accounts shared usage once and keeps unmatched files visible', () => {
  const { resources, totals } = inventory(pack({
    'assets/hero.png': '123',
    'assets/boss.png': '4',
    'main.gdc': 'ab',
  }), { 'assets/hero.png': ['1', '2'], 'assets/boss.png': ['2'] });
  assert.deepEqual(resources[0].usage, ['1', '2']);
  assert.deepEqual(totals.byUsage, { '1+2': 3, '2': 1, unmapped: 2 });
});

test('rejects unsupported packs and entries pointing outside the payload', () => {
  const data = pack({ 'main.gdc': 'abc' });
  data.writeUInt32LE(3, 4);
  assert.throws(() => inventory(data), /Unsupported PCK/);
  data.writeUInt32LE(4, 4);
  data.writeBigUInt64LE(1000n, data.length - 28);
  assert.throws(() => inventory(data), /Invalid PCK entry/);
});
