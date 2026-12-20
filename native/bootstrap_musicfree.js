/* MusicFree 插件宿主环境（在 QuickJS 的独立 JSContext 中执行，无 WebView / 无 DOM）
 * 协议：插件是导出特定数据结构的 CommonJS 模块。
 * 参考：https://musicfree.catcat.work/plugin/introduction.html
 */
(function () {
  const g = globalThis;

  // --- CommonJS 外壳 ---
  g.module = { exports: {} };
  g.exports = g.module.exports;
  // 不开放任意模块加载：脚本不能触碰宿主文件系统或进程。
  g.require = function (id) {
    throw new Error('[saltplayernext] 不允许加载外部模块: ' + id + '（请把依赖打包进插件文件）');
  };
  g.process = { env: {}, platform: 'saltplayernext', version: '0.1.0' };
  g.Buffer = {
    from: (s) => (typeof s === 'string' ? s : ''),
  };
  g.env = { getDeviceInfo: () => ({ platform: 'saltplayernext' }) };

  // --- 网络：全部经宿主代理，脚本拿不到原生 socket ---
  function rawHttp(url, options) {
    return JSON.parse(__haliteHttp(String(url), JSON.stringify(options || {})));
  }
  g.__haliteRawHttp = rawHttp;

  g.fetch = function (url, opts) {
    opts = opts || {};
    const o = {
      method: opts.method || 'GET',
      headers: opts.headers || {},
      body: opts.body === undefined ? null : String(opts.body),
    };
    return new Promise((resolve, reject) => {
      const r = rawHttp(url, o);
      if (r.error) return reject(new Error(r.error));
      resolve({
        ok: r.statusCode >= 200 && r.statusCode < 300,
        status: r.statusCode,
        statusCode: r.statusCode,
        headers: { get: () => null },
        text: () => Promise.resolve(r.body),
        json: () => Promise.resolve(JSON.parse(r.body)),
        body: r.body,
      });
    });
  };
  // 部分插件用 axios 风格的客户端；给出最小可用面。
  g.axios = {
    get: (url, cfg) => g.fetch(url, { ...(cfg || {}), method: 'GET' }),
    post: (url, body, cfg) => g.fetch(url, { ...(cfg || {}), method: 'POST', body }),
  };

  // --- 统一入口：把 MusicFree 方法映射到 SaltPlayerNext 的 4 个 method ---
  const MF_METHODS = {
    search: 'search',
    resolve: 'getMediaSource',
    lyric: 'getLyric',
    pic: null,
  };

  g.__haliteDescriptor = function () {
    const e = g.module.exports || {};
    const caps = [];
    for (const k of [
      'search', 'getMediaSource', 'getLyric', 'getAlbumInfo',
      'getMusicSheetInfo', 'getTopLists', 'getTopListDetail',
      'getRecommendSheetList', 'getRecommendSheetDetail', 'importMusicItem',
      'importMusicSheet', 'getArtistWorks',
    ]) {
      if (typeof e[k] === 'function') caps.push(k);
    }
    return {
      kind: 'musicfree',
      platform: e.platform || '',
      version: e.version || '',
      appVersion: e.appVersion || '',
      author: e.author || '',
      srcUrl: e.srcUrl || '',
      capabilities: caps,
    };
  };

  g.__haliteInvoke = function (method, args) {
    const name = MF_METHODS[method];
    if (!name) return Promise.resolve(null);
    const fn = g.module.exports[name];
    if (typeof fn !== 'function') return Promise.reject(new Error('插件未实现 ' + name));
    const params = method === 'search'
      ? [args.keyword, args.page || 1, args.type || 'music']
      : [args.musicItem || args.track || {}];
    return Promise.resolve(fn.apply(g.module.exports, params));
  };
})();
