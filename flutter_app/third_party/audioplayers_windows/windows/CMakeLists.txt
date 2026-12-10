cmake_minimum_required(VERSION 3.15)
set(PROJECT_NAME "audioplayers_windows")
cmake_policy(VERSION 3.15...3.24)
project(${PROJECT_NAME} LANGUAGES CXX)

# This value is used when generating builds using this plugin, so it must
# not be changed
set(PLUGIN_NAME "${PROJECT_NAME}_plugin")

# Vendored WIL 1.0.220914.1 — compatible with VS2019 Build Tools + Win10 SDK 19041.
# (Upstream 4.4.1 pulls WIL 1.0.260126.7 which requires VS2022 / newer cppwinrt.)
set(WIL_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/../wil/Microsoft.Windows.ImplementationLibrary")
if(NOT EXISTS "${WIL_ROOT}/include")
  message(FATAL_ERROR "Vendored WIL missing at ${WIL_ROOT}")
endif()

add_library(${PLUGIN_NAME} SHARED
  "audioplayers_windows_plugin.cpp"
  "audio_player.h"
  "audio_player.cpp"
  "audioplayers_helpers.h"
  "event_stream_handler.h"
  "MediaEngineExtension.h"
  "MediaEngineExtension.cpp"
  "MediaFoundationHelpers.h"
  "MediaEngineWrapper.h"
  "MediaEngineWrapper.cpp"
)
apply_standard_settings(${PLUGIN_NAME})
set_target_properties(${PLUGIN_NAME} PROPERTIES
  CXX_VISIBILITY_PRESET hidden)
target_compile_features(${PLUGIN_NAME} PRIVATE cxx_std_17)
if(MSVC)
  target_compile_options(${PLUGIN_NAME} PRIVATE /await /std:c++17)
endif()

target_include_directories(${PLUGIN_NAME} PRIVATE "${WIL_ROOT}/include")
target_link_libraries(${PLUGIN_NAME} PRIVATE Mfplat windowsapp)

target_compile_definitions(${PLUGIN_NAME} PRIVATE FLUTTER_PLUGIN_IMPL)
target_include_directories(${PLUGIN_NAME} INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_link_libraries(${PLUGIN_NAME} PRIVATE flutter flutter_wrapper_plugin)
target_link_libraries(${PLUGIN_NAME} PRIVATE shlwapi)

set(audioplayers_windows_bundled_libraries
  ""
  PARENT_SCOPE
)
