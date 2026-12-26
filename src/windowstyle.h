#pragma once
class QQuickWindow;

/// 可选的系统级窗口增强：DWM 帧扩展 / Mica、NSVisualEffectView。
/// 默认纯白实底，不启用半透明 backdrop；调用失败一律静默忽略。
namespace WindowStyle {
void apply(QQuickWindow *window, bool enableBackdrop = false);
}
