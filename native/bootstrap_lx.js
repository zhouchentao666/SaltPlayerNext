/* LX Music 自定义音源宿主环境（QuickJS 原生引擎，非隐藏 BrowserWindow / 非 WebView）
 * 协议：事件驱动。脚本头部 @name 等注释声明元信息，
 *   lx.send(EVENT_NAMES.inited, {sources}) 声明能力
 *   lx.on(EVENT_NAMES.request, handler)   响应取链
 *   lx.request(url, options, callback)    由宿主代理网络
 * 参考：http://lxmusic.toside.cn/mobile/custom-source
 */
(function () {
  const g = globalThis;
  const EV = {
    inited: 'inited',
    request: 'request',
    updateAlert: 'updateAlert',
  };
  const st = {
    inited: null,
    requestHandler: null,
    updateAlert: null,
  };

  function rawHttp(url, options) {
    return JSON.parse(__haliteHttp(String(url), JSON.stringify(options || {})));
  }

  // lx.request 同时支持 callback 风格（官方）与 Promise 风格（部分兼容实现）。
  function request(url, options, callback) {
    let r;
    try {
      r = rawHttp(url, options || {});
    } catch (e) {
      if (callback) { callback(e, null); return undefined; }
      return Promise.reject(e);
    }
    const err = r.error ? new Error(r.error) : null;
    const resp = {
      statusCode: r.statusCode,
      body: r.body,
      headers: r.headers || {},
    };
    if (callback) { callback(err, resp); return undefined; }
    return err ? Promise.reject(err) : Promise.resolve(resp);
  }

  const crypto = {
    md5: (s) => __haliteCrypto('md5', String(s)),
    randomBytes: (n) => __haliteCrypto('randomBytes', String(n)),
    aesEncrypt: () => { throw new Error('aesEncrypt：原型未实现，生产版接 OpenSSL/平台加密库'); },
    rsaEncrypt: () => { throw new Error('rsaEncrypt：原型未实现，生产版接 OpenSSL/平台加密库'); },
  };

  const lx = {
    EVENT_NAMES: EV,
    send(name, data) {
      if (name === EV.inited) st.inited = data;
      else if (name === EV.updateAlert) st.updateAlert = data;
      return Promise.resolve();
    },
    on(name, handler) {
      if (name === EV.request) st.requestHandler = handler;
      return Promise.resolve();
    },
    request: request,
    utils: {
      crypto: crypto,
      buffer: { from: (s) => s, bufToString: (b) => String(b) },
    },
    env: 'saltplayernext',
    version: '0.1.0',
    currentScriptInfo: {},
  };

  g.lx = lx;
  g.EVENT_NAMES = EV;
  // 官方示例里常把这几个从 globalThis 解构出来直接用。
  g.send = lx.send.bind(lx);
  g.on = lx.on.bind(lx);
  g.request = request;

  g.__haliteDescriptor = function () {
    const meta = g.__haliteMeta || {};
    const sources = (st.inited && st.inited.sources) || {};
    const capabilities = new Set();
    const qualitys = new Set();
    const platforms = [];
    for (const key of Object.keys(sources)) {
      const s = sources[key];
      platforms.push(key);
      (s.actions || []).forEach((a) => capabilities.add(a));
      (s.qualitys || []).forEach((q) => qualitys.add(q));
    }
    return {
      kind: 'lxmusic',
      name: meta.name || '',
      version: meta.version || '',
      author: meta.author || '',
      homepage: meta.homepage || '',
      description: meta.description || '',
      platforms: platforms,
      capabilities: [...capabilities],
      qualitys: [...qualitys],
      updateAlert: st.updateAlert || null,
    };
  };

  // 宿主 request 事件 -> 统一入口。兼容两种响应写法：
  //   handler(data, sendResponse) 与 handler(data) 返回 Promise<string|{url}>
  g.__haliteInvoke = function (method, args) {
    if (method === 'search') {
      return Promise.reject(new Error('LX 音源协议没有 search 动作：搜索请用 MusicFree 插件或自建搜索源'));
    }
    const actionMap = { resolve: 'musicUrl', lyric: 'lyric', pic: 'pic' };
    const action = actionMap[method];
    if (!action) return Promise.reject(new Error('未知 method: ' + method));
    if (typeof st.requestHandler !== 'function') {
      return Promise.reject(new Error('音源脚本未注册 request 处理器（未发送 inited 或初始化失败）'));
    }
    const quality = args.quality || '128k';
    const musicInfo = args.musicItem || args.track || {};
    const data = {
      source: args.source || 'kw',
      action: action,
      info: { type: quality, musicInfo: musicInfo },
    };
    return new Promise((resolve, reject) => {
      let settled = false;
      const sendResponse = (err, resp) => {
        if (settled) return;
        settled = true;
        if (err) return reject(err instanceof Error ? err : new Error(String(err)));
        const d = (resp && resp.data) ? resp.data : resp;
        const url = typeof d === 'string' ? d : (d && d.url);
        resolve(url ? { url: url, ...(typeof d === 'object' ? d : {}) } : d);
      };
      let ret;
      try {
        ret = st.requestHandler(data, sendResponse);
      } catch (e) {
        return reject(e);
      }
      if (ret && typeof ret.then === 'function') {
        ret.then((v) => {
          const url = typeof v === 'string' ? v : (v && v.url);
          if (url) sendResponse(null, { url: url });
          else sendResponse(new Error('音源未返回播放地址'), null);
        }, reject);
      }
    });
  };
})();
