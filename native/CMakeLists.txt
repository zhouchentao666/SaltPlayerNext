cmake_minimum_required(VERSION 3.16)
project(halite_script C)

# QuickJS 源码由 tools/fetch_quickjs.sh 拉取到 third_party/quickjs（MIT）。
# 各平台产物：
#   Windows  -> build/lib/halite_script.lib + quickjs.lib（链进 Runner.exe）
#   macOS    -> build/lib/libhalite_script.a + libquickjs.a（链进 Runner.app）
#   Linux    -> build/lib/libhalite_script.a + libquickjs.a（链进 runner）
#   Android  -> jniLibs/<abi>/libhalite_script.so
#   iOS      -> build/lib/libhalite_script.a（Xcode / CocoaPods 链入）
#
# 所有 generator 的静态库都强制落到 build/lib：
# Visual Studio 是多配置 generator，默认会把 .lib 放进 build/Release/，
# 与 Makefile/Ninja 不一致，桌面 runner 链接脚本就无法用统一路径。

set(QJS ${CMAKE_CURRENT_SOURCE_DIR}/third_party/quickjs)
if(NOT EXISTS ${QJS}/quickjs.c)
  message(FATAL_ERROR "请先执行 bash tools/fetch_quickjs.sh 拉取 QuickJS 源码")
endif()

# quickjs-ng 官方 CMakeLists 第 9-11 行就是这两句：
#   set(CMAKE_C_STANDARD_REQUIRED ON)
#   set(CMAKE_C_STANDARD 11)
# 少了它，MSVC 不定义 __STDC_VERSION__，其 vcruntime_c11_stdatomic.h 会报
#   error C1189: "C atomics require C11 or later"
# 即使加了 /experimental:c11atomics 也没用（check_c_compiler_flag 只测 flag 能否被接受）。
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

# quickjs-ng 官方 CMake 全局加的 define：影响 quickjs.h 里 JS_LIBC_EXTERN 的 declspec 行为。
add_compile_definitions(QUICKJS_NG_BUILD)

set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib")
foreach(cfg IN ITEMS DEBUG RELEASE RELWITHDEBINFO MINSIZEREL)
  set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY_${cfg} "${CMAKE_BINARY_DIR}/lib")
endforeach()

add_library(quickjs STATIC
  ${QJS}/quickjs.c
  ${QJS}/libregexp.c
  ${QJS}/libunicode.c
  ${QJS}/dtoa.c
)
target_include_directories(quickjs PUBLIC ${QJS})
if(MSVC)
  # quickjs.c 里 CONFIG_ATOMICS 分支会 #include "quickjs-c-atomics.h" -> <stdatomic.h>。
  # MSVC 19.52 (VS 18 2026) 需要同时满足：
  #   /std:c11                 让 __STDC_VERSION__ = 201112L（否则 C1189）
  #   /experimental:c11atomics 打开 C11 atomics 支持
  # 用 check_c_source_compiles 真编一次 stdatomic，configure 阶段就能确证，
  # 不用等 27 秒后在 build 阶段才炸。
  include(CheckCSourceCompiles)
  set(CMAKE_REQUIRED_FLAGS "/std:c11 /experimental:c11atomics")
  check_c_source_compiles("
    #include <stdatomic.h>
    int main(void) { atomic_int x = 0; atomic_fetch_add(&x, 1); return 0; }
  " QJS_HAVE_WORKING_STDATOMIC)
  unset(CMAKE_REQUIRED_FLAGS)
  if(NOT QJS_HAVE_WORKING_STDATOMIC)
    message(FATAL_ERROR "MSVC 下 <stdatomic.h> 不可用：需要 /std:c11 + /experimental:c11atomics")
  endif()
  target_compile_options(quickjs PRIVATE /std:c11 /experimental:c11atomics
    /wd4996 /wd4244 /wd4245 /wd4267 /wd4389)
  target_compile_definitions(quickjs PRIVATE
    _CRT_SECURE_NO_WARNINGS _CRT_NONSTDC_NO_DEPRECATE
    WIN32_LEAN_AND_MEAN _WIN32_WINNT=0x0601)
else()
  target_compile_definitions(quickjs PRIVATE _GNU_SOURCE)
  target_link_libraries(quickjs PUBLIC m)
endif()

if(ANDROID)
  add_library(halite_script SHARED halite_script.c)
  set_target_properties(halite_script PROPERTIES
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/jniLibs/${ANDROID_ABI}")
else()
  add_library(halite_script STATIC halite_script.c)
endif()
target_include_directories(halite_script PUBLIC ${CMAKE_CURRENT_SOURCE_DIR} ${QJS})
target_link_libraries(halite_script PUBLIC quickjs)
if(MSVC)
  target_compile_definitions(halite_script PRIVATE _CRT_SECURE_NO_WARNINGS)
  target_link_libraries(halite_script PUBLIC bcrypt)
elseif(WIN32)
  target_link_libraries(halite_script PUBLIC bcrypt)
elseif(UNIX AND NOT APPLE AND NOT ANDROID)
  target_link_libraries(halite_script PUBLIC pthread dl)
endif()

# 各平台原生侧通过 hs_set_http() 注入系统网络栈；
# curl 版代理只用于命令行协议自检（POSIX）。
option(HALITE_BUILD_CLI "构建协议自检 CLI" OFF)
if(HALITE_BUILD_CLI AND NOT WIN32)
  add_executable(halite_script_cli halite_script.c)
  target_compile_definitions(halite_script_cli PRIVATE HALITE_SCRIPT_CLI _GNU_SOURCE)
  target_link_libraries(halite_script_cli PRIVATE quickjs)
  if(UNIX AND NOT APPLE)
    target_link_libraries(halite_script_cli PRIVATE pthread dl)
  endif()
endif()
