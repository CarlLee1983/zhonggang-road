import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';

const config = { executable: 'index', args: [], fileSizes: { 'index.pck': 8, 'index.wasm': 1 } };
const html = readFileSync('web_shell.html', 'utf8')
  .replace('$GODOT_CONFIG', JSON.stringify(config))
  .replace('$GODOT_THREADS_ENABLED', 'false');

async function boot(page, fetch, transferSupported = true) {
  const script = page.split('<script>').at(-1).split('</script>')[0];
  let start, pack, args, bytesAtStart, plain = false;
  const document = {
    addEventListener(event, callback) { start = callback; },
    getElementById() { return { remove() {} }; },
    querySelector() { return { focus() {} }; },
  };
  class Engine {
    static getMissingFeatures() { return []; }
    static async load() {}
    async init() { this.ready = true; }
    startGame() { plain = true; }
    preloadFile(data, path) { this.queued = { data, path }; }
    copyToFS(path, data) {
      assert.ok(this.ready);
      if (!transferSupported) Object.defineProperty(data, 'transfer', { value: undefined });
      pack = { path, data, copy: data.slice(0) };
    }
    start(options) {
      if (this.queued) this.copyToFS(this.queued.path, this.queued.data);
      bytesAtStart = pack?.data.byteLength;
      args = options.args;
    }
  }
  new Function('document', 'navigator', 'Engine', 'fetch', 'setTimeout', script)(
    document, {}, Engine, fetch, callback => callback());
  await start();
  return { pack, args, plain, bytesAtStart };
}

test('plain export starts without a manifest', async () => {
  assert.ok((await boot(html)).plain);
});

function splitExport(t) {
  const dir = mkdtempSync(join(tmpdir(), 'web-pack-'));
  t.after(() => rmSync(dir, { recursive: true }));
  writeFileSync(join(dir, 'index.html'), html);
  writeFileSync(join(dir, 'index.pck'), 'abcdefgh');
  execFileSync(process.execPath, ['tools/split_pack.mjs', dir]);
  return { dir, page: readFileSync(join(dir, 'index.html'), 'utf8') };
}

test('split export retries truncated data and releases the source before starting Godot', async t => {
  const { dir, page } = splitExport(t);
  const requests = [];
  const result = await boot(page, url => {
    requests.push(url);
    const data = readFileSync(join(dir, url));
    return new Response(requests.length === 1 ? data.subarray(1) : data);
  });
  assert.ok(requests.length > 1);
  assert.equal(requests[0], requests[1]);
  assert.equal(result.bytesAtStart, 0);
  assert.ok(result.pack.data instanceof ArrayBuffer);
  assert.equal(Buffer.from(result.pack.copy).toString(), 'abcdefgh');
  assert.equal(result.pack.path, 'index.pck');
  assert.deepEqual(result.args, ['--main-pack', 'index.pck']);
});

test('split export still starts without ArrayBuffer.transfer', async t => {
  const { dir, page } = splitExport(t);
  const result = await boot(page, url => new Response(readFileSync(join(dir, url))), false);
  assert.equal(result.bytesAtStart, 8);
  assert.equal(Buffer.from(result.pack.copy).toString(), 'abcdefgh');
});

test('public game links and share metadata stay on the official domain', () => {
  const play = 'https://zhonggang.gravito.dev/play/';
  const site = readFileSync('web/site/index.html', 'utf8');
  assert.equal(site.split(`href="${play}"`).length - 1, 2);
  assert.ok(html.includes(`rel="canonical" href="${play}"`));
  assert.ok(html.includes(`property="og:url" content="${play}"`));
  assert.equal(html.split(`content="${play}og-image.png"`).length - 1, 2);
  assert.doesNotMatch(site + html, /github\.io/i);
});
