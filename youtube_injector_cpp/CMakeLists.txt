cmake_minimum_required(VERSION 3.24...3.30)
project(youtube_injector VERSION 1.0.0)

# Target your local Homebrew Qt6 packages securely
find_package(Qt6 COMPONENTS Widgets Core REQUIRED)

add_library(${PROJECT_NAME} MODULE src/plugin-main.cpp)

target_include_directories(${PROJECT_NAME} PRIVATE 
    ${CMAKE_CURRENT_SOURCE_DIR}/external
    ${Qt6Widgets_INCLUDE_DIRS} 
    ${Qt6Core_INCLUDE_DIRS}
)

# Connects directly to the framework elements
target_link_libraries(${PROJECT_NAME} PRIVATE 
    Qt6::Widgets 
    "-F/Applications/OBS.app/Contents/Frameworks -framework libobs" 
    "/Applications/OBS.app/Contents/Frameworks/obs-frontend-api.dylib"
)

# THE DEFINITIVE POPUP FIX: Passes structural search variables right to the macOS loader binary definitions
set_target_properties(${PROJECT_NAME} PROPERTIES 
    PREFIX "" 
    SUFFIX "" 
    INSTALL_RPATH "@loader_path/../Frameworks;/opt/homebrew/lib" 
    BUILD_WITH_INSTALL_RPATH TRUE
)

add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}.plugin/Contents/MacOS"
    COMMAND ${CMAKE_COMMAND} -E copy $<TARGET_FILE:${PROJECT_NAME}> "${CMAKE_CURRENT_BINARY_DIR}/${PROJECT_NAME}.plugin/Contents/MacOS/${PROJECT_NAME}"
)
