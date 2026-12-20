#!/usr/bin/env python3
"""把 halite_script 静态库链入 Flutter 生成的桌面 runner（幂等）。

CI 里 `flutter create` 会现场生成 windows/ 与 linux/ runner，本脚本在构建前
向各自的 CMakeLists.txt 追加链接指令，让 exe / runner 真正带上 QuickJS 音源宿主。

用法：python3 tools/link_native.py windows|linux
"""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MARKER = "# --- Halite native script host (added by CI) ---"

BLOCKS = {
    "windows": """set(HALITE_NATIVE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../native")
target_include_directories(runner PRIVATE "${HALITE_NATIVE_DIR}")
target_link_libraries(runner PRIVATE
  "${HALITE_NATIVE_DIR}/build/Release/halite_script.lib"
  "${HALITE_NATIVE_DIR}/build/Release/quickjs.lib"
  bcrypt)
""",
    "linux": """set(HALITE_NATIVE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../native")
target_include_directories(runner PRIVATE "${HALITE_NATIVE_DIR}")
target_link_libraries(runner PRIVATE
  "${HALITE_NATIVE_DIR}/build/libhalite_script.a"
  "${HALITE_NATIVE_DIR}/build/libquickjs.a"
  m pthread dl)
""",
}


def main() -> int:
    if len(sys.argv) != 2 or sys.argv[1] not in BLOCKS:
        print("usage: link_native.py windows|linux")
        return 2
    target = sys.argv[1]
    cmake = ROOT / target / "runner" / "CMakeLists.txt"
    if not cmake.exists():
        print(f"FAIL: 未找到 {cmake}，请先运行 flutter create --platforms={target}")
        return 1
    text = cmake.read_text(encoding="utf-8")
    if MARKER in text:
        print("already linked")
        return 0
    if "target_link_libraries(runner" not in text:
        print(f"FAIL: {cmake} 结构与预期不符")
        return 1
    cmake.write_text(text.rstrip() + "\n\n" + MARKER + "\n" + BLOCKS[target], encoding="utf-8")
    print(f"linked halite_script into {cmake}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
