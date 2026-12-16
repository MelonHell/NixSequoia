cmake_minimum_required(VERSION 3.21)
project(ShellMaterial LANGUAGES CXX)
find_package(Qt6 REQUIRED COMPONENTS Quick)
find_package(KF6WindowSystem REQUIRED)
qt_standard_project_setup(REQUIRES 6.8)
set(module_dir Sequoia/Material)
qt_add_qml_module(shellmaterial URI Sequoia.Material
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/${module_dir}"
    PLUGIN_TARGET shellmaterial SOURCES
    popupblur.h popupblur.cpp
    popupopener.h popupopener.cpp
    pointerpresence.h pointerpresence.cpp)
target_link_libraries(shellmaterial PRIVATE Qt6::Quick KF6::WindowSystem)
install(TARGETS shellmaterial LIBRARY DESTINATION "lib/qt-6/qml/${module_dir}")
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/${module_dir}/qmldir"
    "${CMAKE_CURRENT_BINARY_DIR}/${module_dir}/shellmaterial.qmltypes"
    DESTINATION "lib/qt-6/qml/${module_dir}")
