import 'package:flutter/material.dart';

import 'models.dart';
import 'sources.dart';
import 'theme.dart';

/// 设置页：点击条目**整页切换**到子界面（带返回箭头），不在列表下方展开详情。
/// 不含"创意工坊"入口；音源导入统一走主界面的"音源管理"。
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.sources,
    required this.showHqBadge,
    required this.onHqBadgeChanged,
    this.onOpenSources,
  });

  final SourceController sources;
  final bool showHqBadge;
  final ValueChanged<bool> onHqBadgeChanged;
  final VoidCallback? onOpenSources;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

typedef _Entry = ({IconData icon, String key, String label});

const List<List<_Entry>> _groups = <List<_Entry>>[
  <_Entry>[
    (icon: Icons.auto_awesome, key: 'about', label: 'SaltPlayerNext'),
  ],
  <_Entry>[
    (icon: Icons.palette_outlined, key: 'appearance', label: '外观'),
    (icon: Icons.subtitles_outlined, key: 'lyric', label: '歌词'),
    (icon: Icons.graphic_eq, key: 'engine', label: '音频引擎'),
    (icon: Icons.label_outline, key: 'tags', label: '标签'),
    (icon: Icons.keyboard_outlined, key: 'hotkeys', label: '键盘快捷键'),
  ],
  <_Entry>[
    (icon: Icons.language_outlined, key: 'language', label: '语言'),
    (icon: Icons.accessibility_new, key: 'a11y', label: '无障碍'),
    (icon: Icons.science, key: 'lab', label: '实验室'),
    (icon: Icons.apps_outlined, key: 'thirdparty', label: '第三方 App'),
  ],
];

String _labelOf(String key) {
  for (final g in _groups) {
    for (final e in g) {
      if (e.key == key) return e.label;
    }
  }
  return '设置';
}

class _SettingsPageState extends State<SettingsPage> {
  String? active;
  double lyricSize = 15;
  String language = '简体中文';
  bool largeFont = false;
  bool reduceAnimation = false;
  bool showScriptLog = false;

  void _back() => setState(() => active = null);

  @override
  Widget build(BuildContext context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(largeFont ? 1.15 : 1.0),
        ),
        child: active == null ? _home() : _detail(),
      );

  // ---------------- 一级界面 ----------------

  Widget _home() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 22, 24, 18),
            child: Text('设置', style: AppTheme.pageTitle),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(26, 0, 26, 24),
              children: [
                for (final group in _groups) ...[
                  _Card(
                    entries: group,
                    onTap: (key) => setState(() => active = key),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        ],
      );

  // ---------------- 二级界面 ----------------

  Widget _detail() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 24, 14),
            child: Row(children: [
              Tooltip(
                message: '返回',
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: _back,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.arrow_back, size: 19, color: AppTheme.inkSub),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(_labelOf(active!), style: AppTheme.pageTitle),
            ]),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(26, 0, 26, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.cardBorder, width: 0.8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _detailContent(),
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  List<Widget> _detailContent() => switch (active!) {
        'about' => _about(),
        'appearance' => _appearance(),
        'lyric' => _lyric(),
        'engine' => _engine(),
        'tags' => _tags(),
        'hotkeys' => _hotkeys(),
        'language' => _language(),
        'a11y' => _a11y(),
        'lab' => _lab(),
        _ => _thirdparty(),
      };

  List<Widget> _head(String title, String note) => <Widget>[
        Text(title, style: AppTheme.text(15, weight: FontWeight.w500)),
        const SizedBox(height: 6),
        Text(note, style: AppTheme.subtitle),
        const SizedBox(height: 14),
      ];

  Widget _switch(String label, String note, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(label, style: AppTheme.settingsRow),
        subtitle: Text(note, style: AppTheme.subtitle),
        value: value,
        onChanged: onChanged,
      );

  List<Widget> _about() => <Widget>[
        ..._head('关于 SaltPlayerNext', '轻量、原生渲染的跨平台音乐播放器 · 版本 0.1.0'),
        _kv('界面', 'Flutter 自绘，无 WebView / Electron / Web 引擎'),
        _kv('平台', 'Windows · macOS · Linux · Android · iOS'),
        _kv('音源', 'QuickJS 原生沙箱，兼容 MusicFree 插件与 LX Music 音源脚本'),
        _kv('预算', '内存 < 100 MB，存储 < 100 MB'),
        const SizedBox(height: 8),
        Text('应用不内置任何可播放音源，脚本由用户自行导入并自行鉴别安全性。', style: AppTheme.subtitle),
      ];

  List<Widget> _appearance() => <Widget>[
        ..._head('外观', '当前为纯白主题，全局只使用常规 / 中等两档字重，避免合成加粗造成字粗细参差。'),
        _kv('背景', '纯白 #FFFFFF'),
        _kv('侧边栏', '#F7F8FA'),
        _kv('强调色', '#2F7BF6'),
        _kv('标题栏', '自绘无边框，系统标题栏由原生侧移除'),
        const SizedBox(height: 12),
        Row(children: [
          for (final c in <Color>[AppTheme.accent, const Color(0xFF7C5CFA), const Color(0xFF12A594), const Color(0xFFE8862E)])
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Container(width: 20, height: 20, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            ),
          const SizedBox(width: 8),
          Expanded(child: Text('主题色切换需原生侧提供持久化能力', style: AppTheme.subtitle)),
        ]),
      ];

  List<Widget> _lyric() => <Widget>[
        ..._head('歌词', '歌词内容由音源的 getLyric 提供，字号为本次会话预览。'),
        Row(children: [
          Text('字号', style: AppTheme.settingsRow),
          const SizedBox(width: 12),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              ),
              child: Slider(
                value: lyricSize,
                min: 12,
                max: 22,
                divisions: 10,
                label: '${lyricSize.round()}',
                onChanged: (v) => setState(() => lyricSize = v),
              ),
            ),
          ),
          Text('${lyricSize.round()}', style: AppTheme.meta),
        ]),
        _kv('来源', 'MusicFree getLyric → rawLrc'),
      ];

  List<Widget> _engine() => <Widget>[
        ..._head('音频引擎', '解码与输出由原生侧提供，Dart 侧不持有 PCM 缓冲。'),
        Text('默认音质（立即生效）', style: AppTheme.settingsRow),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: Quality.values
              .map((q) => ChoiceChip(
                    label: Text(q.label, style: AppTheme.text(12, color: widget.sources.quality == q ? AppTheme.accent : AppTheme.inkSub)),
                    selected: widget.sources.quality == q,
                    onSelected: (_) => widget.sources.setQuality(q),
                  ))
              .toList(growable: false),
        ),
        const SizedBox(height: 12),
        _kv('解码', 'Media Foundation / AVFoundation / Media3'),
        _kv('缓冲', '原生环形缓冲 < 4 MB'),
      ];

  List<Widget> _tags() => <Widget>[
        ..._head('标签', '控制曲目列表里的音质标记显示。'),
        _switch('显示 HQ 标记', '在曲目名后显示高品质角标', widget.showHqBadge, widget.onHqBadgeChanged),
      ];

  List<Widget> _hotkeys() => <Widget>[
        ..._head('键盘快捷键', '桌面端快捷键由原生侧注册，当前为约定说明。'),
        _kv('空格', '播放 / 暂停'),
        _kv('Ctrl + ← / →', '上一首 / 下一首'),
        _kv('Ctrl + F', '搜索'),
        _kv('Ctrl + ,', '打开设置'),
      ];

  List<Widget> _language() => <Widget>[
        ..._head('语言', '界面文案切换需原生侧提供资源与持久化能力，当前仅记录选择。'),
        Wrap(
          spacing: 8,
          children: <String>['简体中文', 'English', '日本語']
              .map((l) => ChoiceChip(
                    label: Text(l, style: AppTheme.text(12, color: language == l ? AppTheme.accent : AppTheme.inkSub)),
                    selected: language == l,
                    onSelected: (_) => setState(() => language = l),
                  ))
              .toList(growable: false),
        ),
      ];

  List<Widget> _a11y() => <Widget>[
        ..._head('无障碍', '以下开关在当前设置页即时预览。'),
        _switch('大字体', '放大设置页文字', largeFont, (v) => setState(() => largeFont = v)),
        _switch('减少动画', '记录偏好，过渡动画需主题层接入', reduceAnimation, (v) => setState(() => reduceAnimation = v)),
      ];

  List<Widget> _lab() => <Widget>[
        ..._head('实验室', '音源沙箱状态。'),
        _kv('脚本引擎', 'QuickJS（原生嵌入，无 WebView）'),
        _kv('已装音源', '${widget.sources.descriptors.length} 个'),
        _kv('内存上限', '单 JSRuntime 16 MB'),
        const SizedBox(height: 8),
        _switch('显示脚本日志', '在音源管理里输出调试信息（本次会话）', showScriptLog, (v) => setState(() => showScriptLog = v)),
      ];

  List<Widget> _thirdparty() => <Widget>[
        ..._head('第三方 App', '兼容两套既有音源生态，均不内置可播放音源。'),
        _kv('MusicFree', 'CommonJS 插件：search / getMediaSource / getLyric'),
        _kv('LX Music', '事件驱动音源：只负责 musicUrl 取链'),
        const SizedBox(height: 14),
        OutlinedButton(
          onPressed: widget.onOpenSources,
          child: Text('打开音源管理', style: AppTheme.buttonLabel),
        ),
      ];

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 92, child: Text(k, style: AppTheme.text(12.5, color: AppTheme.inkFaint))),
          Expanded(child: Text(v, style: AppTheme.text(12.5, color: AppTheme.inkSub))),
        ]),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.entries, required this.onTap});

  final List<_Entry> entries;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.cardBorder, width: 0.8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(
            children: [
              for (int i = 0; i < entries.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.only(left: 48),
                    child: Divider(height: 1),
                  ),
                _Row(entry: entries[i], onTap: () => onTap(entries[i].key)),
              ],
            ],
          ),
        ),
      );
}

class _Row extends StatefulWidget {
  const _Row({required this.entry, required this.onTap});

  final _Entry entry;
  final VoidCallback onTap;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  bool hover = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => hover = true),
        onExit: (_) => setState(() => hover = false),
        child: InkWell(
          onTap: widget.onTap,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            color: hover ? AppTheme.hover : Colors.transparent,
            child: Row(children: [
              Icon(widget.entry.icon, size: 18, color: AppTheme.inkSub),
              const SizedBox(width: 14),
              Expanded(child: Text(widget.entry.label, style: AppTheme.settingsRow)),
              const Icon(Icons.chevron_right, size: 16, color: AppTheme.inkFaint),
            ]),
          ),
        ),
      );
}
