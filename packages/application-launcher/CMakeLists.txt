cmake_minimum_required(VERSION 3.21)
project(ApplicationLauncher LANGUAGES CXX)
find_package(Qt6 REQUIRED COMPONENTS DBus Qml)
find_package(KF6KIO REQUIRED)
find_package(KF6Service REQUIRED)
qt_standard_project_setup(REQUIRES 6.8)

set(module_dir Sequoia/Launcher)
qt_add_qml_module(applicationlauncher URI Sequoia.Launcher
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/${module_dir}"
    PLUGIN_TARGET applicationlauncher
    SOURCES applicationlauncher.h applicationlauncher.cpp)
set(KTRASH6_PATH ktrash6 CACHE STRING "ktrash6 executable")
set(KIOCLIENT_PATH kioclient CACHE STRING "kioclient executable")
set(KCMSHELL6_PATH kcmshell6 CACHE STRING "kcmshell6 executable")
set(DOLPHIN_PATH dolphin CACHE STRING "dolphin executable")
target_compile_definitions(applicationlauncher PRIVATE KTRASH6_PATH="${KTRASH6_PATH}" KIOCLIENT_PATH="${KIOCLIENT_PATH}"
    KCMSHELL6_PATH="${KCMSHELL6_PATH}" DOLPHIN_PATH="${DOLPHIN_PATH}")
target_link_libraries(applicationlauncher PRIVATE Qt6::DBus Qt6::Qml KF6::KIOGui KF6::Service)
target_link_options(applicationlauncher PRIVATE "LINKER:--no-undefined")
install(TARGETS applicationlauncher LIBRARY DESTINATION "lib/qt-6/qml/${module_dir}")
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/${module_dir}/qmldir"
    "${CMAKE_CURRENT_BINARY_DIR}/${module_dir}/applicationlauncher.qmltypes"
    DESTINATION "lib/qt-6/qml/${module_dir}")
