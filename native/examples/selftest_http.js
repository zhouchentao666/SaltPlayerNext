/* 自检用：验证宿主 HTTP 代理 -> 脚本 fetch -> getMediaSource 的完整链路。
 * 本地起 `python3 -m http.server 8931 --directory examples` 后，
 * 用 resolve 方法调用本插件即可。 */
module.exports = {
  platform: 'HTTP 链路自检',
  version: '0.0.1',
  async getMediaSource(musicItem) {
    const r = await fetch('http://127.0.0.1:8931/audio.json');
    const j = await r.json();
    return { url: j.url + '?id=' + encodeURIComponent(musicItem.id) };
  },
};
