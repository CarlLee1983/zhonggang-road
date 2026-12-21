const upstream = 'https://carllee1983.github.io/zhonggang-road/';
const gameFiles = new Set([
  'index.js', 'index.wasm', 'index.pck', 'index.png',
  'index.audio.worklet.js', 'index.audio.position.worklet.js',
  'GODOT-COPYRIGHT.txt', 'GODOT-LICENSE.txt', 'OFL.txt', 'music-credits.txt',
  'apple-touch-icon.png', 'favicon.svg', 'favicon.ico', 'favicon-16x16.png',
  'favicon-32x32.png', 'og-image.png',
]);

export default {
  async fetch(request, env) {
    const { pathname } = new URL(request.url);
    if (pathname !== '/play' && !pathname.startsWith('/play/') && pathname !== '/media/trailer.mp4') {
      return env.ASSETS.fetch(request);
    }
    if (request.method !== 'GET' && request.method !== 'HEAD') {
      return new Response(null, { status: 405, headers: { Allow: 'GET, HEAD' } });
    }
    if (pathname === '/play') return new Response(null, { status: 308, headers: { Location: '/play/' } });
    let target;
    if (pathname === '/media/trailer.mp4') {
      target = 'site/media/trailer.mp4';
    } else {
      const file = pathname.slice('/play/'.length);
      if (file && file !== 'index.html' && !gameFiles.has(file) && !/^pack-[a-f0-9]{64}\.bin$/.test(file)) {
        return new Response(null, { status: 404 });
      }
      target = file === 'index.html' ? '' : file;
    }

    const outgoing = new Headers({ 'Accept-Encoding': 'identity' });
    if (request.headers.has('Range')) {
      outgoing.set('Range', request.headers.get('Range'));
      if (request.headers.has('If-Range')) outgoing.set('If-Range', request.headers.get('If-Range'));
    }
    let source;
    try {
      source = await fetch(upstream + target, {
        method: request.method, redirect: 'manual', headers: outgoing,
      });
    } catch {
      return new Response(null, { status: 502 });
    }
    const headers = new Headers();
    if (source.status !== 200 && source.status !== 206) {
      source.body?.cancel().catch(() => {});
      const status = [404, 416].includes(source.status) ? source.status : 502;
      if (status === 416 && source.headers.has('Content-Range')) {
        headers.set('Content-Range', source.headers.get('Content-Range'));
      }
      return new Response(null, { status, headers });
    }
    for (const name of ['Content-Type', 'Cache-Control', 'ETag', 'Last-Modified', 'Accept-Ranges', 'Content-Range', 'Content-Length']) {
      if (source.headers.has(name)) headers.set(name, source.headers.get(name));
    }
    // Fetch decodes compressed bodies, so their original byte count no longer applies.
    if (source.headers.has('Content-Encoding')) headers.delete('Content-Length');
    return new Response(source.body, { status: source.status, headers });
  },
};
