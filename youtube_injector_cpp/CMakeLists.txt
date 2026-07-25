cmake_minimum_required(VERSION 3.24...3.30)
project(youtube_injector_cpp VERSION 1.0.0)

# Locate your Mac Mini's local Homebrew Qt6 graphical framework configuration profiles
find_package(Qt6 COMPONENTS Widgets Core REQUIRED)

add_library(${PROJECT_NAME} MODULE)

target_sources(${PROJECT_NAME} PRIVATE
    src/plugin-main.cpp
)

# Bridge the compilation tracking scopes directly to your local SDK header folder blocks
target_include_directories(${PROJECT_NAME} PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/external/include
)

# Tell the linker to bind directly to the active OBS framework binary core on execution
target_link_libraries(${PROJECT_NAME} PRIVATE
    Qt6::Widgets
    "-F/Applications/OBS.app/Contents/Frameworks -framework libobs"
)

set_target_properties(${PROJECT_NAME} PROPERTIES
    PREFIX ""
    SUFFIX ".plugin"
)
