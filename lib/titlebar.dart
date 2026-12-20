import 'package:flutter/material.dart';

import 'acrylic.dart';
import 'bridge.dart';
import 'theme.dart';

/// 自定义标题栏（桌面专用），观感对齐 Salt Player for Windows：
/// 纯白、无系统边框、左侧应用图标与名称、右侧状态胶囊 + 工具按钮 + 自绘窗口三按钮。
/// 系统标题栏由原生侧 initWindow() 去掉；窗口动作走 MethodChannel，
/// 原生未实现时静默降级（MissingPluginException 在 bridge 里已处理）。
class AppTitleBar extends StatelessWidget {
  const AppTitleBar({super.key, this.onToggleSidebar, this.onSearch});

  final VoidCallback? onToggleSidebar;
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) {
    if (!Acrylic.isDesktop) return const SizedBox.shrink();
    return GestureDetector(
      // 按住标题栏空白处拖动窗口（Windows 用 WM_SYSCOMMAND+SC_MOVE，见 PLATFORMS.md）。
      onPanStart: (_) => SaltPlayerNextBridge.startDrag(),
      behavior: HitTestBehavior.translucent,
      child: Container(
        height: AppTheme.titleBarHeight,
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          border: Border(bottom: BorderSide(color: AppTheme.hairline, width: 0.8)),
        ),
        child: Row(children: [
          const SizedBox(width: 14),
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: AppTheme.accent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.graphic_eq, size: 14, color: Colors.white),
          ),
          const SizedBox(width: 9),
          Text('SaltPlayerNext', style: AppTheme.text(12.5, weight: FontWeight.w500)),
          const Spacer(),
          _StatusPill(),
          const SizedBox(width: 4),
          _TitleIcon(icon: Icons.search_outlined, tip: '搜索', onTap: onSearch),
          _TitleIcon(icon: Icons.view_sidebar_outlined, tip: '侧边栏', onTap: onToggleSidebar),
          _TitleIcon(icon: Icons.fullscreen, tip: '全屏', onTap: () {}),
          const SizedBox(width: 8),
          const _WindowButtons(),
        ]),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.hover,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppTheme.inkFaint, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text('已断开', style: AppTheme.text(11, color: AppTheme.inkSub)),
        ]),
      );
}

class _TitleIcon extends StatefulWidget {
  const _TitleIcon({required this.icon, required this.tip, this.onTap});

  final IconData icon;
  final String tip;
  final VoidCallback? onTap;

  @override
  State<_TitleIcon> createState() => _TitleIconState();
}

class _TitleIconState extends State<_TitleIcon> {
  bool hover = false;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: widget.tip,
        child: MouseRegion(
          onEnter: (_) => setState(() => hover = true),
          onExit: (_) => setState(() => hover = false),
          child: InkWell(
            onTap: widget.onTap,
            child: Container(
              width: 34,
              height: AppTheme.titleBarHeight,
              color: hover ? AppTheme.hover : Colors.transparent,
              child: Icon(widget.icon, size: 15, color: AppTheme.inkSub),
            ),
          ),
        ),
      );
}

class _WindowButtons extends StatelessWidget {
  const _WindowButtons();

  @override
  Widget build(BuildContext context) => Row(children: const [
        _WindowButton(icon: Icons.remove, tip: '最小化', action: _WindowAction.minimize),
        _WindowButton(icon: Icons.crop_square, tip: '最大化', action: _WindowAction.maximize, iconSize: 13),
        _WindowButton(icon: Icons.close, tip: '关闭', action: _WindowAction.close),
      ]);
}

enum _WindowAction { minimize, maximize, close }

class _WindowButton extends StatefulWidget {
  const _WindowButton({required this.icon, required this.tip, required this.action, this.iconSize = 16});

  final IconData icon;
  final String tip;
  final _WindowAction action;
  final double iconSize;

  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
  bool hover = false;

  VoidCallback get _onTap => switch (widget.action) {
        _WindowAction.minimize => SaltPlayerNextBridge.minimize,
        _WindowAction.maximize => SaltPlayerNextBridge.maximizeOrRestore,
        _WindowAction.close => SaltPlayerNextBridge.close,
      };

  @override
  Widget build(BuildContext context) {
    final danger = widget.action == _WindowAction.close && hover;
    return Tooltip(
      message: widget.tip,
      child: MouseRegion(
        onEnter: (_) => setState(() => hover = true),
        onExit: (_) => setState(() => hover = false),
        child: InkWell(
          onTap: _onTap,
          child: Container(
            width: 46,
            height: AppTheme.titleBarHeight,
            color: danger ? const Color(0xFFE81123) : (hover ? AppTheme.hover : Colors.transparent),
            child: Icon(widget.icon, size: widget.iconSize, color: danger ? Colors.white : AppTheme.ink),
          ),
        ),
      ),
    );
  }
}
