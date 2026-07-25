cmake_minimum_required(VERSION 3.24...3.30)
project(youtube_injector_cpp VERSION 1.0.0)

find_package(libobs REQUIRED)
find_package(Qt6 COMPONENTS Widgets Core REQUIRED)

add_library(${PROJECT_NAME} MODULE)

target_sources(${PROJECT_NAME} PRIVATE
    src/plugin-main.cpp
)

target_link_libraries(${PROJECT_NAME} PRIVATE
    libobs::libobs
    Qt6::Widgets
)

set_target_properties(${PROJECT_NAME} PROPERTIES
    PREFIX ""
    SUFFIX ".plugin"
)
