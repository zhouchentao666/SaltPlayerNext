import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'acrylic.dart';
import 'app.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 桌面：无边框透明窗口 + 系统级亚克力；移动：应用内毛玻璃，均在首帧前完成。
  await Acrylic.install();
  // 封面按需解码，缓存上限 12 张 / 24 MB，避免图片缓存撑破 100 MB 内存预算。
  PaintingBinding.instance.imageCache.maximumSize = 12;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 24 << 20;
  SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp, DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  runApp(const HaliteApp());
}

class HaliteApp extends StatelessWidget {
  const HaliteApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Halite',
        debugShowCheckedModeBanner: false,
        theme: HaliteTheme.light(),
        home: const PlayerShell(),
      );
}
