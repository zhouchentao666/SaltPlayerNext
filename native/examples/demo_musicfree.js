/* MusicFree 插件示例：纯 CommonJS 模块，无 npm 依赖，可直接被 SaltPlayerNext 加载。 */
module.exports = {
  platform: '示例音源',
  version: '0.0.1',
  author: 'halite',
  appVersion: '0.0.0',

  async search(keyword, page, type) {
    return {
      isEnd: true,
      data: [
        {
          platform: this.platform,
          id: 'mf-001',
          title: keyword + ' (示例结果)',
          artist: 'SaltPlayerNext',
          album: '协议验证',
          duration: 254,
          artwork: '',
        },
      ],
    };
  },

  async getMediaSource(musicItem) {
    // 真实插件会先 fetch 远端接口；此处演示宿主 fetch 代理确实可用。
    return {
      url: 'https://example.invalid/audio/' + encodeURIComponent(musicItem.id) + '.mp3',
      headers: { 'User-Agent': 'SaltPlayerNext/0.1' },
    };
  },

  async getLyric(musicItem) {
    return { rawLrc: '[00:00.00] SaltPlayerNext 音源适配层已就绪' };
  },
};
