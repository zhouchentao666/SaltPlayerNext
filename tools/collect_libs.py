#!/usr/bin/env python3
"""把 CMake 产出的静态库统一归位到 <build>/lib，并打印实际路径。

Visual Studio / Xcode 是多配置 generator，库可能在 build/Release/、build/Debug/
或 build/lib/；Makefile/Ninja 是单配置，直接落在 build/lib/。
桌面 runner 的链接脚本只认 build/lib，所以这里做一次幂等归位，
顺便把「库到底生成在哪」写进 CI 日志，避免下次再靠猜。

用法：python3 tools/collect_libs.py <build-dir>
"""
import pathlib
import shutil
import sys

NAMES = ("halite_script.lib", "quickjs.lib", "libhalite_script.a", "libquickjs.a")


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: collect_libs.py <build-dir>")
        return 2
    build = pathlib.Path(sys.argv[1])
    if not build.is_dir():
        print(f"FAIL: 构建目录不存在: {build}")
        return 1
    dest = build / "lib"
    dest.mkdir(parents=True, exist_ok=True)

    found = []
    for name in NAMES:
        hits = [p for p in build.rglob(name) if p.is_file() and p.parent != dest]
        if hits:
            src = max(hits, key=lambda p: p.stat().st_mtime)
            shutil.copy2(src, dest / name)
            print(f"  {name}: {src}  ->  {dest / name}")
        if (dest / name).is_file():
            found.append(name)

    print(f"collect: {len(found)}/{len(NAMES)} 个库就位: {', '.join(found) or '(无)'}")
    # 不强制全齐：Android 用 SHARED、某些平台只链其中一个，由调用方决定。
    if not found:
        print("WARN: 没找到任何静态库；请把 cmake 日志一并上传排查")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
