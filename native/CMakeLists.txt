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
  # quickjs-ng 用 <stdatomic.h>；MSVC 必须开 /experimental:c11atomics，
  # 否则编 quickjs.c 直接报 C1083（Windows CI 第一次就挂在这里）。
  # 官方 CMakeLists 也是用 check_c_compiler_flag 探测后加这个 flag。
  include(CheckCCompilerFlag)
  check_c_compiler_flag("/experimental:c11atomics" QJS_HAVE_C11ATOMICS)
  if(QJS_HAVE_C11ATOMICS)
    target_compile_options(quickjs PRIVATE /experimental:c11atomics)
  endif()
  target_compile_options(quickjs PRIVATE /wd4996 /wd4244 /wd4245 /wd4267 /wd4389)
  target_compile_definitions(quickjs PRIVATE _CRT_SECURE_NO_WARNINGS WIN32_LEAN_AND_MEAN)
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
