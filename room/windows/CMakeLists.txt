cmake_minimum_required(VERSION 3.14)

set(PROJECT_NAME "tencent_conference_uikit")
project(${PROJECT_NAME} LANGUAGES CXX)

set(PLUGIN_NAME "tencent_conference_uikit_plugin")

list(APPEND PLUGIN_SOURCES
  "platform_panel_plugin.cpp"
  "platform_panel_plugin.h"
  "platform_panel_plugin_c_api.cpp"
  "panel_args.h"
  "panel_geometry.cpp"
  "panel_geometry.h"
)

add_library(${PLUGIN_NAME} SHARED
  "include/tencent_conference_uikit/platform_panel_plugin_c_api.h"
  ${PLUGIN_SOURCES}
)

apply_standard_settings(${PLUGIN_NAME})

set_target_properties(${PLUGIN_NAME} PROPERTIES
  CXX_VISIBILITY_PRESET hidden)
target_compile_definitions(${PLUGIN_NAME} PRIVATE FLUTTER_PLUGIN_IMPL)

target_compile_options(${PLUGIN_NAME} PRIVATE /utf-8)

target_compile_definitions(${PLUGIN_NAME} PRIVATE NOMINMAX)

target_include_directories(${PLUGIN_NAME} PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_include_directories(${PLUGIN_NAME} INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include")

target_link_libraries(${PLUGIN_NAME} PRIVATE flutter flutter_wrapper_plugin)

set(tencent_conference_uikit_bundled_libraries
  ""
  PARENT_SCOPE
)
