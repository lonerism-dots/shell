cmake_minimum_required(VERSION 3.21)

file(STRINGS VERSION lonerism_version LIMIT_COUNT 1)
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS VERSION)

project(lonerism VERSION ${lonerism_version} LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

find_package(Qt6 6.7 REQUIRED COMPONENTS Core Gui Network Qml)
find_package(tomlplusplus 3.0 REQUIRED)
find_package(harfbuzz REQUIRED)
qt_standard_project_setup(REQUIRES 6.7)

add_compile_options(
    -Wall -Wextra -Wpedantic -Wshadow -Wconversion
    -Wold-style-cast -Wnull-dereference -Wdouble-promotion
    -Wformat=2 -Wfloat-equal -Woverloaded-virtual
    -Wsign-conversion -Wredundant-decls -Wswitch
    -Wunreachable-code
)

# --- PLUGIN ---

# The C++ types the services import with `import Lonerism`, built as one plugin
# into bin/qml/Lonerism and found through QML2_IMPORT_PATH=<repo>/bin/qml. The
# rest of the build stays in the build directory.
set(lonerism_plugin_dirs
    ${CMAKE_CURRENT_SOURCE_DIR}/shell/plugin/compositors
    ${CMAKE_CURRENT_SOURCE_DIR}/shell/plugin/formats
    ${CMAKE_CURRENT_SOURCE_DIR}/shell/plugin/system
)

qt_add_qml_module(lonerism-plugin
    URI Lonerism
    VERSION 1.0
    OUTPUT_DIRECTORY ${CMAKE_SOURCE_DIR}/bin/qml/Lonerism
    PLUGIN_TARGET lonerism-plugin
    SOURCES
        shell/plugin/compositors/CompositorBackend.h
        shell/plugin/compositors/CompositorBackend.cpp
        shell/plugin/compositors/CompositorHyprland.h
        shell/plugin/compositors/CompositorHyprland.cpp
        shell/plugin/formats/Json.h
        shell/plugin/formats/Json.cpp
        shell/plugin/formats/SymbolsBackend.h
        shell/plugin/formats/SymbolsBackend.cpp
        shell/plugin/formats/Toml.h
        shell/plugin/formats/Toml.cpp
        shell/plugin/system/FileWatcher.h
        shell/plugin/system/FileWatcher.cpp
        shell/plugin/system/FilesBackend.h
        shell/plugin/system/FilesBackend.cpp
        shell/plugin/system/SysInfoBackend.h
        shell/plugin/system/SysInfoBackend.cpp
)

target_include_directories(lonerism-plugin PRIVATE ${lonerism_plugin_dirs})
target_link_libraries(lonerism-plugin PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Network
    Qt6::Qml
    tomlplusplus::tomlplusplus
    harfbuzz::harfbuzz
)
