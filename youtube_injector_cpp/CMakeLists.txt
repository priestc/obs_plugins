cmake_minimum_required(VERSION 3.24...3.30)
project(youtube_injector VERSION 1.0.0)

find_package(Qt6 COMPONENTS Widgets Core REQUIRED)

# Standard plugin target generation
add_library(${PROJECT_NAME} MODULE src/plugin-main.cpp)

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

# THE DEFINITIVE XCODE HOOK FIX: Forces the native engine to output a true .so executable natively inside the bundle
set_target_properties(${PROJECT_NAME} PROPERTIES 
    PREFIX "" 
    SUFFIX ".so" 
    BUNDLE TRUE
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_BUNDLE_NAME "YouTube Injector"
    MACOSX_BUNDLE_GUI_IDENTIFIER "com.chrispriest.youtube-injector"
    INSTALL_RPATH "@loader_path/../Frameworks" 
    BUILD_WITH_INSTALL_RPATH TRUE
)
