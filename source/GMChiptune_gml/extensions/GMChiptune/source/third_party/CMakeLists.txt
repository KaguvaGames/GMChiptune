# =============================================================================
# third_party: libgme (game_music_emu) 0.6.6, LGPL-2.1-or-later, in libgme/ (copied unchanged by tools/vendor_libgme.py).
#
# libgme is LGPL, so it is NOT compiled into GMChiptune's own library. It is built here with its own CMake files, as its own
# shared library that ours loads:
#   Windows: libgme.dll      macOS: libgme.dylib (universal, @rpath)      Linux: libgme.so      Android: libgme.so per ABI
# A game can swap in another build of libgme with the same C interface (LGPL section 6): see the README.
# iOS (libgme.framework, a dynamic framework) and HTML5 (its own WebAssembly module) are built by tools/mac/ct_ios_build.sh and
# tools/web/build_wasm.sh; here they only need gme.h.
#
# Options: YM2612 = Nuked (LGPL; libgme's MAME one is GPL and is not even copied), no zlib (src/core/ct_inflate.cpp unpacks .vgz),
# all formats but SPC2 collections... SP2 is on too: it is a few lines more.
# =============================================================================
set(GME_ROOT "${CMAKE_CURRENT_LIST_DIR}/libgme")
if(NOT EXISTS "${GME_ROOT}/gme/gme.h")
  message(FATAL_ERROR "[third_party] libgme sources not found. Searched: ${GME_ROOT}/gme/gme.h (run tools/vendor_libgme.py)")
endif()

add_library(ext_third_party INTERFACE)
target_include_directories(ext_third_party SYSTEM INTERFACE "${GME_ROOT}")

if(NOT EXT_MAIN_TARGET)
  set(EXT_MAIN_TARGET "${PROJECT_NAME}")
endif()

if(EXTGEN_IS_IOS OR EXTGEN_IS_TVOS OR EMSCRIPTEN)
  return()
endif()

set(GME_YM2612_EMU "Nuked" CACHE STRING "" FORCE)
set(GME_ZLIB OFF CACHE BOOL "" FORCE)
set(GME_BUILD_SHARED ON CACHE BOOL "" FORCE)
set(GME_BUILD_STATIC OFF CACHE BOOL "" FORCE)
set(GME_BUILD_FRAMEWORK OFF CACHE BOOL "" FORCE)
set(GME_BUILD_TESTING OFF CACHE BOOL "" FORCE)
set(GME_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(GME_ENABLE_UBSAN OFF CACHE BOOL "" FORCE)
# libgme's own warnings stay out of our strict build
set(_ct_flags "${CMAKE_CXX_FLAGS}")
if(MSVC)
  string(APPEND CMAKE_CXX_FLAGS " /W0")
else()
  # The same sound on every platform: no fused multiply-add. No build paths inside the library
  string(APPEND CMAKE_CXX_FLAGS " -w -ffp-contract=off -ffile-prefix-map=${GME_ROOT}=libgme")
endif()
add_subdirectory("${GME_ROOT}" "${CMAKE_CURRENT_BINARY_DIR}/libgme" EXCLUDE_FROM_ALL)
set(CMAKE_CXX_FLAGS "${_ct_flags}")

# One plain file name everywhere (no libgme.so.0 / libgme.0.dylib): it sits next to GMChiptune's library in the game
set_target_properties(gme_shared PROPERTIES OUTPUT_NAME "gme")
set_property(TARGET gme_shared PROPERTY VERSION)   # unset (an empty value gives "libgme..dylib")
set_property(TARGET gme_shared PROPERTY SOVERSION)
if(WIN32)
  set_target_properties(gme_shared PROPERTIES PREFIX "" OUTPUT_NAME "libgme")
  if(MSVC)
    file(TO_NATIVE_PATH "${GME_ROOT}/" _gme_trim)
    target_compile_options(gme_shared PRIVATE /fp:precise "/d1trimfile:${_gme_trim}")
    target_link_options(gme_shared PRIVATE "/PDBALTPATH:%_PDB%")
  endif()
elseif(APPLE)
  set_target_properties(gme_shared PROPERTIES INSTALL_NAME_DIR "@rpath" BUILD_WITH_INSTALL_NAME_DIR ON)
  set_target_properties(${EXT_MAIN_TARGET} PROPERTIES BUILD_RPATH "@loader_path" INSTALL_RPATH "@loader_path")
elseif(ANDROID)
  target_link_options(gme_shared PRIVATE "-Wl,-z,max-page-size=16384")
  set_target_properties(gme_shared PROPERTIES NO_SONAME OFF)
else()
  # Linux: the runner loads ours from the game's folder; libgme next to it
  set_target_properties(${EXT_MAIN_TARGET} PROPERTIES BUILD_RPATH "$ORIGIN" INSTALL_RPATH "$ORIGIN" BUILD_WITH_INSTALL_RPATH ON)
  target_link_options(gme_shared PRIVATE -static-libstdc++ -static-libgcc)
endif()

target_link_libraries(${EXT_MAIN_TARGET} PRIVATE gme_shared)
add_dependencies(${EXT_MAIN_TARGET} gme_shared)
set(EXT_TP_RUNTIME_DLLS "$<TARGET_FILE:gme_shared>" PARENT_SCOPE)

if(NOT WIN32 AND NOT APPLE)
  target_link_options(${EXT_MAIN_TARGET} PRIVATE -Wl,-z,defs -Wl,--gc-sections)
endif()
