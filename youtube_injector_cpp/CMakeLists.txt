cmake_minimum_required(VERSION 3.24...3.30)
project(youtube_injector_cpp VERSION 1.0.0)

find_package(Qt6 COMPONENTS Widgets Core REQUIRED)

add_library(${PROJECT_NAME} MODULE)

target_sources(${PROJECT_NAME} PRIVATE
    src/plugin-main.cpp
)

target_include_directories(${PROJECT_NAME} PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/external
    ${Qt6Widgets_INCLUDE_DIRS}
    ${Qt6Core_INCLUDE_DIRS}
)

target_link_libraries(${PROJECT_NAME} PRIVATE
    Qt6::Widgets
    "-F/Applications/OBS.app/Contents/Frameworks -framework libobs"
    "/Applications/OBS.app/Contents/Frameworks/obs-frontend-api.dylib"
)

# THE SYSTEM LOADING FIX: Keeps properties strictly unified so obs_load_module parses the binary payload cleanly
set_target_properties(${PROJECT_NAME} PROPERTIES
    PREFIX ""
    SUFFIX ".plugin"
)
