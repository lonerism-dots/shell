cmake_minimum_required(VERSION 3.21)

project(lonerism VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Network Qml Test)
find_package(tomlplusplus 3.0 REQUIRED)
qt_standard_project_setup(REQUIRES 6.5)

# --- BACKEND MODULE ---

# The C++ types the services import with `import Lonerism`, built as one plugin
# into build/qml/Lonerism and found through QML2_IMPORT_PATH=<repo>/build/qml.
set(lonerism_backend_dirs
    ${CMAKE_CURRENT_SOURCE_DIR}/backend/compositors
    ${CMAKE_CURRENT_SOURCE_DIR}/backend/config
    ${CMAKE_CURRENT_SOURCE_DIR}/backend/formats
    ${CMAKE_CURRENT_SOURCE_DIR}/backend/system
    ${CMAKE_CURRENT_SOURCE_DIR}/backend/themes
)

qt_add_qml_module(Lonerism
    URI Lonerism
    VERSION 1.0
    OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/qml/Lonerism
    PLUGIN_TARGET Lonerism
    SOURCES
        backend/compositors/CompositorBackend.h
        backend/compositors/CompositorBackend.cpp
        backend/compositors/CompositorHyprland.h
        backend/compositors/CompositorHyprland.cpp
        backend/config/ConfigBackend.h
        backend/config/ConfigBackend.cpp
        backend/formats/Toml.h
        backend/formats/Toml.cpp
        backend/system/OsRelease.h
        backend/system/OsRelease.cpp
        backend/themes/ThemeBackend.h
        backend/themes/ThemeBackend.cpp
)

target_include_directories(Lonerism PRIVATE ${lonerism_backend_dirs})
target_link_libraries(Lonerism PRIVATE
    Qt6::Core
    Qt6::Network
    Qt6::Qml
    tomlplusplus::tomlplusplus
)

# --- TESTS ---

enable_testing()

# A test is <dir>/<Type>.test.cpp beside the type it tests, and links only
# that type's sources and the sources of the types it calls.
function(lonerism_add_test path)
    cmake_parse_arguments(PARSE_ARGV 1 test "" "" "LIBRARIES;SOURCES")
    get_filename_component(directory ${path} DIRECTORY)
    get_filename_component(type ${path} NAME)
    add_executable(${type}_test
        ${path}.test.cpp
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
lonerism_add_test(backend/config/ConfigBackend
    LIBRARIES tomlplusplus::tomlplusplus
    SOURCES backend/formats/Toml.h backend/formats/Toml.cpp)
lonerism_add_test(backend/formats/Toml LIBRARIES tomlplusplus::tomlplusplus)
lonerism_add_test(backend/system/OsRelease)
lonerism_add_test(backend/themes/ThemeBackend
    LIBRARIES tomlplusplus::tomlplusplus
    SOURCES backend/formats/Toml.h backend/formats/Toml.cpp)
