import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

function categoryOf(source) {
  if (/\.(png|jpg|webp|svg)$/i.test(source)) return 'image';
  if (/\.(ttf|otf)$/i.test(source)) return 'font';
  // sound.gd assigns these loops to ambience alongside the station foley.
  if (/(\.wav|_ambience\.ogg|\/fengchia\/crowd\.ogg)$/i.test(source)) return 'sfx';
  if (/\.(ogg|mp3)$/i.test(source)) return 'music';
  return 'other';
}

// Godot 4.8 Web export, PCK v4. Entries are relative to the file base,
// but the trailing directory offset is absolute in this standalone pack.
export function readEntries(pack) {
  if (pack.length < 104 || pack.toString('utf8', 0, 4) !== 'GDPC' ||
      pack.readUInt32LE(4) !== 4 || pack.readUInt32LE(20) !== 2) {
    throw new Error('Unsupported PCK, expected standalone Web export v4');
  }
  const base = Number(pack.readBigUInt64LE(24));
  const directory = Number(pack.readBigUInt64LE(32));
  if (base < 104 || directory < base || directory + 4 > pack.length) {
    throw new Error('Invalid PCK directory offset');
  }
  const count = pack.readUInt32LE(directory);
  let cursor = directory + 4;
  const resources = [];
  const sources = new Map();
  let payloadBytes = 0;
  for (let i = 0; i < count; i++) {
    const recordStart = cursor;
    const width = pack.readUInt32LE(cursor);
    cursor += 4;
    const path = 'res://' + pack.toString('utf8', cursor, cursor + width).replace(/\0+$/, '');
    cursor += width;
    const start = base + Number(pack.readBigUInt64LE(cursor));
    const bytes = Number(pack.readBigUInt64LE(cursor + 8));
    if (!width || start + bytes > directory || pack.readUInt32LE(cursor + 32) !== 0) {
      throw new Error('Invalid PCK entry ' + path);
    }
    cursor += 36; // Offset, size, MD5 and flags.
    if (path.endsWith('.import')) {
      const metadata = pack.toString('utf8', start, start + bytes);
      for (const [, target] of metadata.matchAll(/^path(?:\.\w+)?="([^"]+)"/gm)) {
        sources.set(target, path.slice(0, -'.import'.length));
      }
    }
    resources.push({ path, bytes, data: pack.subarray(start, start + bytes), record: pack.subarray(recordStart, cursor) });
    payloadBytes += bytes;
  }
  if (cursor !== pack.length || payloadBytes > directory - base) {
    throw new Error('Invalid PCK directory size or payload total');
  }
  for (const row of resources) row.source = sources.get(row.path) ?? row.path;
  return resources;
}

export function inventory(pack, chapters = {}) {
  const resources = readEntries(pack).map(({ path, bytes, source }) => ({ path, bytes, source }));
  const payloadBytes = resources.reduce((total, row) => total + row.bytes, 0);
  const packBytes = pack.length;
  const byCategory = { image: 0, music: 0, sfx: 0, font: 0, other: 0 };
  const byUsage = {};
  for (const row of resources) {
    row.category = categoryOf(row.source);
    byCategory[row.category] += row.bytes;
    row.usage = chapters[row.source.slice('res://'.length)] ?? ['unmapped'];
    const group = row.usage.join('+');
    byUsage[group] = (byUsage[group] ?? 0) + row.bytes;
  }
  return { resources, totals: { packBytes, payloadBytes, overheadBytes: packBytes - payloadBytes, byCategory, byUsage } };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const pack = readFileSync(process.argv[2] ?? 'build/web/index.pck');
  const chapters = process.argv[3] ? JSON.parse(readFileSync(process.argv[3], 'utf8')) : {};
  console.log(JSON.stringify(inventory(pack, chapters)));
}
