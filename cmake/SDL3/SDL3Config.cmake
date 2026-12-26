# A minimal CMake package for the SDL3 that worleydl/uwp-dep ships prebuilt for UWP: headers, an import library and
# the DLL, with no CMake files of its own. Without this, find_package(SDL3 REQUIRED CONFIG) falls back to the desktop
# build and drags that prefix into the include path, with a zconf.h that wants <unistd.h>.
#
# SDL3_UWP_DIR is uwp-dep's x64 folder; tools/compilar-juego.ps1 passes it.
if(NOT EXISTS "${SDL3_UWP_DIR}/lib/SDL3.lib")
    message(FATAL_ERROR "SDL3_UWP_DIR must be uwp-dep's x64 folder: '${SDL3_UWP_DIR}' has no lib/SDL3.lib")
endif()
if(NOT TARGET SDL3::SDL3)
    add_library(SDL3::SDL3 UNKNOWN IMPORTED)
    set_target_properties(SDL3::SDL3 PROPERTIES
        IMPORTED_LOCATION "${SDL3_UWP_DIR}/lib/SDL3.lib"
        INTERFACE_INCLUDE_DIRECTORIES "${SDL3_UWP_DIR}/include")
endif()
if(NOT TARGET SDL3::SDL3-shared)
    add_library(SDL3::SDL3-shared ALIAS SDL3::SDL3)
endif()
set(SDL3_FOUND TRUE)
