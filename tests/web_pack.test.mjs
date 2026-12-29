import { createHash } from 'node:crypto';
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
  const window = {}, files = {}, elements = {};
  const document = {
    body: { append() {} },
    addEventListener(event, callback) { start = callback; },
    getElementById(id) { return elements[id] ??= { remove() {}, focus() {} }; },
    querySelector() { return this.getElementById("retry"); },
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
      files[path] = Buffer.from(data.slice(0)).toString();
      pack = { path, data, copy: data.slice(0) };
    }
    start(options) {
      if (this.queued) this.copyToFS(this.queued.path, this.queued.data);
      bytesAtStart = pack?.data.byteLength;
      args = options.args;
    }
  }
  new Function('document', 'navigator', 'Engine', 'fetch', 'setTimeout', 'window', script)(
    document, {}, Engine, fetch, (callback, delay) => delay === 1000 && callback(), window);
  await start();
  return { window, files, elements, pack, args, plain, bytesAtStart };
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

function chapterPage() {
  const packs = {};
  const data = {};
  for (const name of ['core', 'shared', 'chapter_01', 'chapter_02', 'deferred', 'city', 'egg', 'records']) {
    const url = 'pack-' + createHash('sha256').update(name).digest('hex') + '.bin';
    data[url] = name;
    packs[name] = [[url, name.length]];
  }
  return { data, page: html.replace('const CHAPTER_PACKS = null;', 'const CHAPTER_PACKS = ' + JSON.stringify(packs) + ';') };
}

test('chapter startup waits only for the menu and coalesces prefetch with direct resume', async () => {
  const { data, page } = chapterPage();
  const requests = [];
  const { files, window, args } = await boot(page, url => {
    requests.push(data[url]);
    return new Response(data[url]);
  });
  assert.deepEqual(requests.sort(), ['core', 'shared']);
  assert.equal(files['shared.pck'], 'shared');
  assert.deepEqual(args, ['--main-pack', 'core.pck']);
  const loading = window.requestChapter('chapter_02', false);
  await window.requestChapter('chapter_02', true);
  await loading;
  assert.equal(window.chapterReady('chapter_02'), true);
  assert.equal(files['chapter_02.pck'], 'chapter_02');
  window.chapterMounted('chapter_02', true);
  await window.requestChapter('chapter_02', true);
  assert.deepEqual(requests, ['core', 'shared', 'chapter_02']);
});

test('interrupted chapter retries in place without restarting the game or downloading earlier packs', async () => {
  const { data, page } = chapterPage();
  const requests = [];
  let online = false;
  const { window, elements, files } = await boot(page, url => {
    const name = data[url];
    requests.push(name);
    return new Response(name === 'chapter_02' && !online ? 'short' : name);
  });
  await window.requestChapter('chapter_02', false);
  assert.equal(window.chapterReady('chapter_02'), false);
  assert.equal(files['chapter_02.pck'], undefined);
  await window.requestChapter('chapter_02', true);
  assert.match(elements['error-message'].textContent, /不夜商圈/);
  online = true;
  await elements.retry.onclick({ preventDefault() {} });
  assert.equal(window.chapterReady('chapter_02'), true);
  assert.equal(files['chapter_02.pck'], 'chapter_02');
  assert.deepEqual(requests.filter(name => name !== 'chapter_02').sort(), ['core', 'shared']);
});

test('station prefetch stays in the background and a failed exit can retry just the missing pack', async () => {
  const { data, page } = chapterPage();
  const requests = [];
  let online = false;
  const { window, elements } = await boot(page, url => {
    const name = data[url];
    requests.push(name);
    return new Response(name === 'deferred' && !online ? 'short' : name);
  });
  const next = ['city', 'records', 'deferred'];
  await Promise.all(next.map(name => window.requestChapter(name, false)));
  assert.equal(elements['error-message'], undefined);
  await Promise.all(next.map(name => window.requestChapter(name, true)));
  assert.match(elements['error-message'].textContent, /第一廣場/);
  online = true;
  await elements.retry.onclick({ preventDefault() {} });
  for (const name of next) {
    assert.equal(window.chapterReady(name), true);
    window.chapterMounted(name, true);
  }
  assert.deepEqual(requests.filter(name => name !== 'deferred').sort(), ['city', 'core', 'records', 'shared']);
});
