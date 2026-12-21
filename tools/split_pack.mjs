import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const dir = process.argv[2];
if (!dir) throw new Error('Usage: pnpm node tools/split_pack.mjs build/web');
const index = join(dir, 'index.html');
const html = readFileSync(index, 'utf8');
const marker = 'const PACK_PARTS = [];';
if (!html.includes(marker)) throw new Error('Expected a fresh Web export');
const config = JSON.parse(html.match(/const GODOT_CONFIG = (.*);/)[1]);
const pack = readFileSync(join(dir, 'index.pck'));
if (!pack.length || pack.length !== config.fileSizes['index.pck']) {
  throw new Error('Invalid index.pck size');
}

const count = Math.ceil(pack.length / 94_999_999);
const size = Math.ceil(pack.length / count);
const parts = [];
for (let offset = 0; offset < pack.length; offset += size) {
  const data = pack.subarray(offset, offset + size);
  const hash = createHash('sha256').update(data).digest('hex');
  const name = `pack-${hash}.bin`;
  writeFileSync(join(dir, name), data);
  parts.push([name, data.length]);
}

const restored = createHash('sha256');
for (const [name] of parts) restored.update(readFileSync(join(dir, name)));
const digest = createHash('sha256').update(pack).digest('hex');
if (restored.digest('hex') !== digest) throw new Error('Reassembled PCK hash mismatch');
writeFileSync(index, html.replace(marker, `const PACK_PARTS = ${JSON.stringify(parts)};`));
console.log(`${parts.length} parts verified, index.pck SHA-256 ${digest}`);
