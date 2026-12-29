import { createHash } from 'node:crypto';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { extraPacks, loadChapters, splitChapters } from './chapter_packs.mjs';

const [, , dir, mode] = process.argv;
if (!dir || (mode !== undefined && mode !== '--chapters') || process.argv.length > 4) {
  throw new Error('Usage: pnpm node tools/split_pack.mjs build/web [--chapters]');
}
const index = join(dir, 'index.html');
const html = readFileSync(index, 'utf8');
const legacyMarker = 'const PACK_PARTS = [];';
const chapterMarker = 'const CHAPTER_PACKS = null;';
const hasChapters = html.includes('const CHAPTER_PACKS =');
if (!html.includes(legacyMarker) || ((mode || hasChapters) && !html.includes(chapterMarker))) {
  throw new Error('Expected a fresh Web export');
}
const config = JSON.parse(html.match(/const GODOT_CONFIG = (.*);/)[1]);
const pack = readFileSync(join(dir, 'index.pck'));
if (!pack.length || pack.length !== config.fileSizes['index.pck']) {
  throw new Error('Invalid index.pck size');
}

function writeParts(pack, filename) {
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
  console.log(`${parts.length} parts verified, ${filename} SHA-256 ${digest}`);
  return parts;
}

function writeChapters() {
  const temp = mkdtempSync(join(tmpdir(), 'chapter-packs-'));
  try {
    const target = join(temp, 'packs');
    const { packs } = splitChapters(pack, loadChapters(), target);
    const required = ['core', 'shared', 'late_shared', ...extraPacks, ...Array.from({ length: 8 }, (_, i) => 'chapter_0' + (i + 1)), 'ending'];
    const missing = required.filter(name => !packs[name]);
    if (missing.length) throw new Error('Missing packs: ' + missing.join(', '));
    const manifest = {};
    for (const name of required) {
      const filename = name + '.pck';
      manifest[name] = writeParts(readFileSync(join(target, filename)), filename);
    }
    return manifest;
  } finally {
    rmSync(temp, { recursive: true, force: true });
  }
}

const page = mode
  ? html.replace(chapterMarker, `const CHAPTER_PACKS = ${JSON.stringify(writeChapters())};`)
  : html.replace(legacyMarker, `const PACK_PARTS = ${JSON.stringify(writeParts(pack, 'index.pck'))};`);
writeFileSync(index, page);
