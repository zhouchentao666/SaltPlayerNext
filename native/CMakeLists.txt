cmake_minimum_required(VERSION 3.16)
project(halite_script C)

# QuickJS 源码由 tools/fetch_quickjs.sh 拉取到 third_party/quickjs（MIT）。
# 各平台产物：
#   Windows  -> halite_script.lib（链进 Runner.exe）
#   macOS    -> libhalite_script.a（链进 Runner.app）
#   Linux    -> libhalite_script.a（链进 runner）
#   Android  -> libhalite_script.so（jniLibs/arm64-v8a）
#   iOS      -> libhalite_script.a（Xcode / CocoaPods 链入）

set(QJS ${CMAKE_CURRENT_SOURCE_DIR}/third_party/quickjs)
if(NOT EXISTS ${QJS}/quickjs.c)
  message(FATAL_ERROR "请先执行 bash tools/fetch_quickjs.sh 拉取 QuickJS 源码")
endif()

add_library(quickjs STATIC
  ${QJS}/quickjs.c
  ${QJS}/libregexp.c
  ${QJS}/libunicode.c
  ${QJS}/dtoa.c
)
target_include_directories(quickjs PUBLIC ${QJS})
if(MSVC)
  target_compile_definitions(quickjs PRIVATE _CRT_SECURE_NO_WARNINGS WIN32_LEAN_AND_MEAN)
else()
  target_compile_definitions(quickjs PRIVATE _GNU_SOURCE)
  target_link_libraries(quickjs PUBLIC m)
endif()

if(ANDROID)
  # NDK 产物直接放进 jniLibs，由 Flutter 打进 apk。
  add_library(halite_script SHARED halite_script.c)
  set_target_properties(halite_script PROPERTIES
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/jniLibs/${ANDROID_ABI}")
else()
  add_library(halite_script STATIC halite_script.c)
endif()
target_include_directories(halite_script PUBLIC ${CMAKE_CURRENT_SOURCE_DIR} ${QJS})
target_link_libraries(halite_script PUBLIC quickjs)
if(WIN32)
  target_link_libraries(halite_script PUBLIC bcrypt)
elseif(UNIX AND NOT APPLE)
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
