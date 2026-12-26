cmake_minimum_required(VERSION 3.21)
project(SaltPlayerNext VERSION 0.1.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

# Qt 6.5+ 即可；只用 QtQuick 基础元素自绘控件，不链 QtQuick.Controls /
# QtWebEngine / QtQuick3D 等大模块，守住 <100 MB 存储约束。
find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Quick Qml Network)
qt_standard_project_setup(REQUIRES 6.5)

# QuickJS 音源宿主（纯 C，五平台通用）：产出 halite_script + quickjs 两个 target。
add_subdirectory(native)

qt_add_executable(saltplayernext
  src/main.cpp
  src/theme.h            src/theme.cpp
  src/appcontroller.h    src/appcontroller.cpp
  src/library.h          src/library.cpp
  src/sourcehost.h       src/sourcehost.cpp
  src/player.h           src/player.cpp
  src/windowstyle.h      src/windowstyle.cpp
)
target_include_directories(saltplayernext PRIVATE src native)
target_link_libraries(saltplayernext PRIVATE
  Qt6::Core Qt6::Gui Qt6::Quick Qt6::Qml Qt6::Network
  halite_script
)

# QML / bootstrap 全部进 qrc：移动端不需要额外资源目录，也没有可被替换的外部 JS。
qt_add_resources(saltplayernext "ui"
  PREFIX "/"
  FILES
    qml/Main.qml
    qml/CmpIcon.qml
    qml/CmpIconButton.qml
    qml/CmpTitleBar.qml
    qml/CmpNavPane.qml
    qml/CmpPlayerBar.qml
    qml/CmpSheet.qml
    qml/CmpCover.qml
    qml/CmpCard.qml
    qml/CmpSettingRow.qml
    qml/CmpSwitch.qml
    qml/CmpChip.qml
    qml/CmpEmpty.qml
    qml/CmpHeader.qml
    qml/PageSongs.qml
    qml/PageAlbums.qml
    qml/PageArtists.qml
    qml/PageFolders.qml
    qml/PageLibrary.qml
    qml/PageSettings.qml
    qml/SheetSources.qml
    qml/SheetSearch.qml
    native/bootstrap_musicfree.js
    native/bootstrap_lx.js
)

# Windows 阴影/贴边吸附靠 DWM 帧扩展；纯白底默认不启用 Mica backdrop。
if(WIN32)
  target_link_libraries(saltplayernext PRIVATE dwmapi)
endif()
if(ANDROID)
  # Qt 6 Android 走 androiddeployqt；部署设置由 Qt CMake API 生成。
  if(COMMAND qt_android_generate_deployment_settings)
    qt_android_generate_deployment_settings(saltplayernext)
  endif()
  if(COMMAND qt_android_add_apk_target)
    qt_android_add_apk_target(saltplayernext)
  endif()
endif()
