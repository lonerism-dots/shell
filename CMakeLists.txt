cmake_minimum_required(VERSION 3.21)

file(STRINGS VERSION lonerism_version LIMIT_COUNT 1)
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS VERSION)

project(lonerism VERSION ${lonerism_version} LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

find_package(Qt6 6.7 REQUIRED COMPONENTS Core Gui Network Qml Test QuickTest)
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

# --- BACKEND MODULE ---

# The C++ types the services import with `import Lonerism`, built as one plugin
# into bin/qml/Lonerism and found through QML2_IMPORT_PATH=<repo>/bin/qml. The
# rest of the build stays in the build directory.
set(lonerism_backend_dirs
    ${CMAKE_CURRENT_SOURCE_DIR}/backend/compositors
    ${CMAKE_CURRENT_SOURCE_DIR}/backend/formats
    ${CMAKE_CURRENT_SOURCE_DIR}/backend/system
)

qt_add_qml_module(Lonerism
    URI Lonerism
    VERSION 1.0
    OUTPUT_DIRECTORY ${CMAKE_SOURCE_DIR}/bin/qml/Lonerism
    PLUGIN_TARGET Lonerism
    SOURCES
        backend/compositors/CompositorBackend.h
        backend/compositors/CompositorBackend.cpp
        backend/compositors/CompositorHyprland.h
        backend/compositors/CompositorHyprland.cpp
        backend/formats/Json.h
        backend/formats/Json.cpp
        backend/formats/SymbolsBackend.h
        backend/formats/SymbolsBackend.cpp
        backend/formats/Toml.h
        backend/formats/Toml.cpp
        backend/system/FileWatcher.h
        backend/system/FileWatcher.cpp
        backend/system/FilesBackend.h
        backend/system/FilesBackend.cpp
        backend/system/SysInfoBackend.h
        backend/system/SysInfoBackend.cpp
)

target_include_directories(Lonerism PRIVATE ${lonerism_backend_dirs})
target_link_libraries(Lonerism PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Network
    Qt6::Qml
    tomlplusplus::tomlplusplus
    harfbuzz::harfbuzz
)

# --- TESTS ---

enable_testing()

# A test of backend/<dir>/<Type> is tests/backend/<dir>/tst_<Type>.cpp, and
# links only that type's sources and the sources of the types it calls.
function(lonerism_add_test path)
    cmake_parse_arguments(PARSE_ARGV 1 test "" "" "LIBRARIES;SOURCES")
    get_filename_component(directory ${path} DIRECTORY)
    get_filename_component(type ${path} NAME)
    add_executable(${type}_test
        tests/${directory}/tst_${type}.cpp
        ${path}.h
        ${path}.cpp
        ${test_SOURCES}
    )
    target_include_directories(${type}_test PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/${directory}
        ${lonerism_backend_dirs}
    )
    target_link_libraries(${type}_test PRIVATE Qt6::Core Qt6::Qml Qt6::Test ${test_LIBRARIES})
    add_test(NAME ${type} COMMAND ${type}_test)
endfunction()

lonerism_add_test(backend/compositors/CompositorHyprland LIBRARIES Qt6::Network)
lonerism_add_test(backend/formats/Json)
lonerism_add_test(backend/formats/SymbolsBackend LIBRARIES Qt6::Gui harfbuzz::harfbuzz)
lonerism_add_test(backend/formats/Toml LIBRARIES tomlplusplus::tomlplusplus)
lonerism_add_test(backend/system/FileWatcher)
lonerism_add_test(backend/system/FilesBackend)
lonerism_add_test(backend/system/SysInfoBackend)

# Every tests/rigs/**/tst_*.qml under Qt Quick Test. Not registered with
# ctest: tests/rig.sh runs it against the qs.* tree, which only
# tools/build-qml-vfs.sh builds.
add_executable(rigs tests/rigs/main.cpp)
target_compile_definitions(rigs PRIVATE QUICK_TEST_SOURCE_DIR="${CMAKE_CURRENT_SOURCE_DIR}/tests/rigs")
target_link_libraries(rigs PRIVATE Qt6::QuickTest)
