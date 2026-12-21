import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import worker from '../web/cloudflare/_worker.js';

const origin = 'https://zhonggang.gravito.dev';
const upstream = 'https://carllee1983.github.io/zhonggang-road/';
const request = (path, init) => new Request(origin + path, init);

test('Pages only invokes the worker for game and trailer routes', async () => {
  const routes = JSON.parse(readFileSync('web/cloudflare/_routes.json'));
  assert.deepEqual(routes, { version: 1, include: ['/play', '/play/*', '/media/trailer.mp4'], exclude: [] });
  const env = { ASSETS: { fetch: () => new Response('site') } };
  assert.equal(await (await worker.fetch(request('/'), env)).text(), 'site');
  const redirect = await worker.fetch(request('/play?tracking=yes'), env);
  assert.equal(redirect.status, 308);
  assert.equal(new URL(redirect.headers.get('location'), origin).href, origin + '/play/');
});

test('game files stream from fixed paths without forwarding visitor data', async t => {
  const files = ['', 'index.html', 'index.js', 'index.wasm', 'index.pck', 'index.png',
    'index.audio.worklet.js', 'index.audio.position.worklet.js', 'GODOT-COPYRIGHT.txt',
    'GODOT-LICENSE.txt', 'OFL.txt', 'music-credits.txt', 'apple-touch-icon.png',
    'favicon.svg', 'favicon.ico', 'favicon-16x16.png', 'favicon-32x32.png', 'og-image.png',
    'pack-01ee8b92ddcef08c75bd5dd8d94d93c1d3029ef79cca896c8184905dd57762ff.bin'];
  const mock = t.mock.method(globalThis, 'fetch', async () => new Response('game', {
    headers: { Link: upstream, 'Set-Cookie': 'tracking=yes', 'Content-Type': 'application/wasm' },
  }));
  for (const file of files) {
    const response = await worker.fetch(request('/play/' + file + '?user=42', {
      headers: { Cookie: 'user=42', Referer: origin, Authorization: 'secret' },
    }));
    const call = mock.mock.calls.at(-1);
    const sent = new Request(...call.arguments);
    assert.equal(sent.url, upstream + (file === 'index.html' ? '' : file));
    assert.deepEqual([...sent.headers], [['accept-encoding', 'identity']]);
    assert.equal(sent.redirect, 'manual');
    assert.equal(response.body, (await call.result).body);
    assert.equal(response.headers.get('content-type'), 'application/wasm');
    assert.equal(response.headers.has('link'), false);
    assert.equal(response.headers.has('set-cookie'), false);
    assert.equal(await response.text(), 'game');
  }
});

test('trailer supports byte ranges and HEAD', async t => {
  const mock = t.mock.method(globalThis, 'fetch', async () => new Response('ab', {
    status: 206, headers: { 'Content-Range': 'bytes 0-1/512', 'Accept-Ranges': 'bytes' },
  }));
  const path = '/media/trailer.mp4';
  const response = await worker.fetch(request(path, { headers: { Range: 'bytes=0-1' } }));
  const sent = new Request(...mock.mock.calls[0].arguments);
  assert.equal(sent.url, upstream + 'site/media/trailer.mp4');
  assert.equal(sent.headers.get('range'), 'bytes=0-1');
  assert.equal(response.status, 206);
  assert.equal(response.headers.get('content-range'), 'bytes 0-1/512');
  assert.equal(response.headers.get('accept-ranges'), 'bytes');
  assert.equal(await response.text(), 'ab');
  mock.mock.mockImplementation(async () => new Response(null, { headers: { 'Content-Length': '512' } }));
  const head = await worker.fetch(request(path, { method: 'HEAD' }));
  assert.equal(new Request(...mock.mock.calls[1].arguments).method, 'HEAD');
  assert.equal(head.headers.get('content-length'), '512');
  assert.equal(head.body, null);
});

test('unknown game paths and writes never reach the upstream', async t => {
  const mock = t.mock.method(globalThis, 'fetch', () => new Response());
  for (const path of ['/play//foreign', '/play/site/index.html', '/play/pack-deadbeef.bin']) {
    assert.equal((await worker.fetch(request(path))).status, 404);
  }
  for (const path of ['/play', '/play/', '/media/trailer.mp4']) {
    assert.equal((await worker.fetch(request(path, { method: 'POST' }))).status, 405);
  }
  assert.equal(mock.mock.callCount(), 0);
});

test('upstream redirects, errors and connection failures stay private', async t => {
  const mock = t.mock.method(globalThis, 'fetch');
  for (const [status, expected] of [[302, 502], [404, 404], [416, 416], [500, 502]]) {
    mock.mock.mockImplementation(async () => new Response(upstream, { status, headers: { Location: upstream } }));
    const response = await worker.fetch(request('/play/'));
    assert.equal(response.status, expected);
    assert.equal(response.headers.has('location'), false);
    assert.equal(await response.text(), '');
  }
  mock.mock.mockImplementation(async () => { throw new Error(upstream); });
  assert.equal((await worker.fetch(request('/play/'))).status, 502);
});

test('decoded streams do not advertise upstream compression or compressed sizes', async t => {
  t.mock.method(globalThis, 'fetch', async () => new Response('decoded', {
    headers: { 'Content-Encoding': 'gzip', 'Content-Length': '27' },
  }));
  const response = await worker.fetch(request('/play/index.wasm'));
  assert.equal(response.headers.has('content-encoding'), false);
  assert.equal(response.headers.has('content-length'), false);
  assert.equal(await response.text(), 'decoded');
});

test('conditional trailer ranges preserve the validator and the 416 byte count', async t => {
  const fetchMock = t.mock.method(globalThis, 'fetch', async () => new Response('private', {
    status: 416, headers: { 'Content-Range': 'bytes */512', Location: upstream },
  }));
  const response = await worker.fetch(request('/media/trailer.mp4', {
    headers: { Range: 'bytes=512-', 'If-Range': '"v1"' },
  }));
  assert.equal(new Request(...fetchMock.mock.calls[0].arguments).headers.get('if-range'), '"v1"');
  assert.equal(response.status, 416);
  assert.equal(response.headers.get('content-range'), 'bytes */512');
  assert.equal(response.headers.has('location'), false);
  assert.equal(await response.text(), '');
});
