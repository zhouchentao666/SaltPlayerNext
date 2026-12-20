#!/usr/bin/env python3
"""把 halite_script 静态库链入 Flutter 生成的桌面 runner（幂等）。

CI 里 `flutter create --project-name halite` 会现场生成 windows/ 与 linux/ runner。
Flutter 官方模板的 target 名是 `${BINARY_NAME}`（= projectName），**不是 `runner`**；
旧版本这里硬编码 `runner` 导致 Linux/Windows 的链接步骤秒挂。

用法：python3 tools/link_native.py windows|linux
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MARKER = "# --- SaltPlayerNext native script host (added by CI) ---"

# 静态库由 native/CMakeLists.txt 统一输出到 build/lib（含 VS 多配置 generator）。
LIBDIR = "${HALITE_NATIVE_DIR}/build/lib"

BLOCKS = {
    "windows": """set(HALITE_NATIVE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../native")
target_include_directories(${BINARY_NAME} PRIVATE "${HALITE_NATIVE_DIR}")
target_link_libraries(${BINARY_NAME} PRIVATE
  "{libdir}/halite_script.lib"
  "{libdir}/quickjs.lib"
  bcrypt)
""",
    "linux": """set(HALITE_NATIVE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../native")
target_include_directories(${BINARY_NAME} PRIVATE "${HALITE_NATIVE_DIR}")
target_link_libraries(${BINARY_NAME} PRIVATE
  "{libdir}/libhalite_script.a"
  "{libdir}/libquickjs.a"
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
    if "add_executable" not in text:
        print(f"FAIL: {cmake} 里没有 add_executable，结构与预期不符")
        return 1

    # 静态库没编出来时绝不追加链接指令：否则 flutter build 会因为找不到 .lib 挂掉。
    # 此时保持官方 runner 模板原样，exe 照常可构建（只是不含音源宿主）。
    libdir = ROOT / "native" / "build" / "lib"
    names = ("halite_script.lib", "quickjs.lib") if target == "windows" else ("libhalite_script.a", "libquickjs.a")
    missing = [n for n in names if not (libdir / n).is_file()]
    if missing:
        print(f"SKIP: 静态库未就位（缺 {', '.join(missing)}），保持官方 runner 模板，exe 不含音源宿主")
        return 0

    # 模板里有 set(BINARY_NAME "halite")；老模板可能直接写字面量。
    m = re.search(r'set\(\s*BINARY_NAME\s+"([^"]+)"\s*\)', text)
    binary = m.group(1) if m else "runner"
    if "${BINARY_NAME}" not in text and f"({binary}" not in text:
        print(f"WARN: 未识别到 {binary} 的 target，仍按模板写法追加")

    # 用 replace 而非 format：CMake 的 ${...} 会被 format 当成占位符。
    block = BLOCKS[target].replace("{libdir}", LIBDIR)
    cmake.write_text(text.rstrip() + "\n\n" + MARKER + "\n" + block, encoding="utf-8")
    print(f"linked halite_script into {cmake} (BINARY_NAME={binary})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
