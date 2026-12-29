import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import test from 'node:test';

const script = readFileSync('web_shell.html', 'utf8').split('<script>').at(-1).split('</script>')[0]
  .replace('$GODOT_CONFIG', '{}').replace('$GODOT_THREADS_ENABLED', 'false');
const load = new Function('document', 'fetch', 'caches', 'setTimeout', script + '\nreturn fetchPart;');
function page(fetch, caches, timer = setTimeout) {
  return load({ addEventListener() {} }, fetch, caches, timer);
}

function storage() {
  const entries = new Map();
  return {
    async open() { return this; },
    async match(url) { return entries.get(url)?.clone(); },
    async put(url, response) { entries.set(url, response); },
  };
}

const part = data => 'pack-' + createHash('sha256').update(data).digest('hex') + '.bin';
const url = part('abc');

test('reload reuses unchanged parts and downloads only new hashes', async () => {
  const caches = storage();
  const requests = [];
  const fetch = name => {
    requests.push(name);
    return new Response(name === url ? 'abc' : 'def');
  };
  const progress = [];
  for (const name of [url, url, part('def')]) {
    const bytes = await page(fetch, caches)(name, 3, n => progress.push(n));
    assert.ok(bytes instanceof Uint8Array);
    assert.equal(Buffer.from(bytes).toString(), name === url ? 'abc' : 'def');
  }
  assert.deepEqual(requests, [url, part('def')]);
  assert.deepEqual(progress, [3, 3, 3]);
});

test('a corrupt cache entry is replaced only by verified bytes', async () => {
  const caches = storage();
  await caches.put(url, new Response('abd'));
  for (const data of ['ab', 'abcd', 'xyz']) {
    await assert.rejects(page(() => new Response(data), caches)(url, 3, () => {}));
    assert.notEqual(await (await caches.match(url))?.text(), data);
  }
  const bytes = await page(() => new Response('abc'), caches)(url, 3, () => {});
  assert.equal(Buffer.from(bytes).toString(), 'abc');
  assert.equal(await (await caches.match(url)).text(), 'abc');
});

test('unavailable, full or stalled storage does not block online play', async () => {
  const full = storage();
  full.put = async () => { throw new DOMException('full', 'QuotaExceededError'); };
  const stalled = { open: () => new Promise(() => {}) };
  for (const caches of [undefined, full, stalled]) {
    const read = page(() => new Response('abc'), caches, fn => setTimeout(fn, 10));
    assert.equal(Buffer.from(await read(url, 3, () => {})).toString(), 'abc');
  }
});

test('stream progress counts bytes within this part and rejects HTTP errors', async () => {
  const stream = new ReadableStream({
    start(controller) {
      controller.enqueue(Uint8Array.of(97));
      controller.enqueue(Uint8Array.of(98, 99));
      controller.close();
    },
  });
  const progress = [];
  await page(() => new Response(stream))(url, 3, n => progress.push(n));
  assert.deepEqual(progress, [1, 3]);
  await assert.rejects(page(() => new Response('abc', { status: 503 }))(url, 3, () => {}), /503/);
});

test('a stalled download aborts and leaves retries to the caller', { timeout: 1000 }, async () => {
  let requests = 0;
  const read = page((name, { signal }) => {
    requests++;
    return new Promise((resolve, reject) => {
      signal?.addEventListener('abort', () => reject(signal.reason));
    });
  }, undefined, fn => setTimeout(fn, 5));
  await assert.rejects(read(url, 3, () => {}), { name: 'AbortError' });
  assert.equal(requests, 1);
});
