cmake_minimum_required(VERSION 3.24...3.30)
project(youtube_injector_cpp VERSION 1.0.0)

find_package(Qt6 COMPONENTS Widgets Core REQUIRED)

add_library(${PROJECT_NAME} MODULE)

target_sources(${PROJECT_NAME} PRIVATE
    src/plugin-main.cpp
)

# THE DEFINITIVE MACOS FIX: Passes the framework flag directly to the compilation stream 
# so AppleClang maps "#include <libobs/obs-module.h>" natively.
target_compile_options(${PROJECT_NAME} PRIVATE
    "-F/Applications/OBS.app/Contents/Frameworks"
)

target_include_directories(${PROJECT_NAME} PRIVATE
    ${Qt6Widgets_INCLUDE_DIRS}
    ${Qt6Core_INCLUDE_DIRS}
)

target_link_libraries(${PROJECT_NAME} PRIVATE
    Qt6::Widgets
    "-F/Applications/OBS.app/Contents/Frameworks -framework libobs"
)

set_target_properties(${PROJECT_NAME} PROPERTIES
    PREFIX ""
    SUFFIX ".plugin"
)
