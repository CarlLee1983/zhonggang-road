import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { readEntries } from './pack_inventory.mjs';

export const extraPacks = ['city', 'deferred', 'egg', 'records'];
const defaultOverrides = JSON.parse(readFileSync(new URL('./pack_overrides.json.txt', import.meta.url), 'utf8'));

function destination(row, chapters, overrides) {
  const key = row.source.slice('res://'.length).replace(/\.import$/, '');
  const usage = chapters[key];
  if (!usage && (key === 'docs/impact-reference.png' ||
      (!key.startsWith('assets/') && !key.startsWith('.godot/imported/') && !row.path.endsWith('.import')))) {
    return 'core';
  }
  if (!Array.isArray(usage) || !usage.length ||
      usage.some(label => typeof label !== 'string' || !/^(core|shared|ending|[1-8])$/.test(label))) {
    throw new Error('Missing or invalid chapter mapping for ' + key);
  }
  if (Object.hasOwn(overrides, key)) {
    if (!extraPacks.includes(overrides[key])) throw new Error('Invalid pack override for ' + key);
    return overrides[key];
  }
  if (usage.includes('core')) return 'core';
  if (usage.includes('shared')) return 'shared';
  if (usage.length > 1) return usage.includes('1') ? 'shared' : 'late_shared';
  if (usage[0] === 'ending') return 'ending';
  return 'chapter_0' + usage[0];
}

function encode(pack, entries) {
  const base = Number(pack.readBigUInt64LE(24));
  const aligned = bytes => Math.ceil(bytes / 16) * 16;
  const directory = entries.reduce((n, row) => n + aligned(row.bytes), base);
  const output = Buffer.alloc(entries.reduce((n, row) => n + row.record.length, directory + 4));
  pack.copy(output, 0, 0, base);
  output.writeBigUInt64LE(BigInt(directory), 32);
  output.writeUInt32LE(entries.length, directory);
  let start = base;
  let cursor = directory + 4;
  for (const { data, record } of entries) {
    data.copy(output, start);
    record.copy(output, cursor);
    cursor += record.length;
    // Only the relative offset changes. Keep the original name, size, MD5 and flags.
    output.writeBigUInt64LE(BigInt(start - base), cursor - 36);
    start += aligned(data.length);
  }
  return output;
}

export function loadChapters() {
  return JSON.parse(readFileSync(new URL('./asset_chapters.json.txt', import.meta.url), 'utf8'));
}

export function splitChapters(pack, chapters, dir, overrides = defaultOverrides) {
  const entries = readEntries(pack);
  const groups = Map.groupBy(entries, row => destination(row, chapters, overrides));
  const remaining = new Map(entries.map(row => [row.path, row]));
  const packs = {};
  mkdirSync(dir);
  for (const [name, group] of groups) {
    const path = join(dir, name + '.pck');
    writeFileSync(path, encode(pack, group), { flag: 'wx' });
    const saved = readFileSync(path);
    for (const row of readEntries(saved)) {
      const original = remaining.get(row.path);
      if (!original || !row.data.equals(original.data) ||
          !row.record.subarray(-28).equals(original.record.subarray(-28))) {
        throw new Error('Duplicate or changed resource ' + row.path);
      }
      remaining.delete(row.path);
    }
    packs[name] = { files: group.length, bytes: saved.length };
  }
  if (remaining.size) throw new Error('Missing resources ' + [...remaining.keys()].join(', '));
  return { files: entries.length, packs };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [, , input, dir] = process.argv;
  if (!dir) throw new Error('Usage: pnpm node tools/chapter_packs.mjs build/web/index.pck NEW_DIR');
  const chapters = loadChapters();
  console.log(JSON.stringify(splitChapters(readFileSync(input), chapters, dir), null, 2));
}
