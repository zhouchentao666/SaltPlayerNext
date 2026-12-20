import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'acrylic.dart';
import 'app.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 桌面：无边框窗口 + 自绘标题栏；视觉口径统一为纯白，首帧前完成原生侧初始化。
  await Acrylic.install();
  // 封面按需解码，缓存上限 12 张 / 24 MB，避免图片缓存撑破 100 MB 内存预算。
  PaintingBinding.instance.imageCache.maximumSize = 12;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 24 << 20;
  SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp, DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  runApp(const SaltPlayerNextApp());
}

class SaltPlayerNextApp extends StatelessWidget {
  const SaltPlayerNextApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SaltPlayerNext',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const PlayerShell(),
      );
}
