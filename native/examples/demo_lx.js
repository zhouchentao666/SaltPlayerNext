/**
 * @name SaltPlayerNext 示例洛雪源
 * @description 事件驱动 LX 音源脚本，用于验证 inited / request 协议
 * @version 1.0.0
 * @author saltplayernext
 * @homepage https://example.invalid
 */

const { EVENT_NAMES, send, on, request } = globalThis.lx;

// 1) 声明支持的平台与音质
send(EVENT_NAMES.inited, {
  sources: {
    kw: {
      name: '示例酷我',
      type: 'music',
      actions: ['musicUrl'],
      qualitys: ['128k', '320k', 'flac'],
    },
  },
});

// 2) 响应宿主取链请求
on(EVENT_NAMES.request, (data, sendResponse) => {
  const { source, action, info } = data;
  if (action !== 'musicUrl') return sendResponse(new Error('unsupported action'), null);
  const mi = info.musicInfo || {};
  const sig = globalThis.lx.utils.crypto.md5(String(mi.songmid || mi.id || ''));
  // 真实音源这里会调用 request(url, {method, headers, ...}, callback) 请求接口
  sendResponse(null, {
    action: 'musicUrl',
    data: {
      url: 'https://example.invalid/' + source + '/' + (mi.id || '') +
           '?q=' + (info.type || '128k') + '&sig=' + sig,
    },
  });
});
