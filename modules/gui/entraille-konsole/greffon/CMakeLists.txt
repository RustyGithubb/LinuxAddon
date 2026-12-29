cmake_minimum_required(VERSION 3.20)
project(entraille-konsole CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Widgets)

# Konsole n'accepte un greffon que s'il annonce sa propre version (« 26.08 »), donnée par install.sh.
if(NOT VERSION_KONSOLE)
    message(FATAL_ERROR "VERSION_KONSOLE manquante (voir install.sh)")
endif()
configure_file(metadata.json.in ${CMAKE_CURRENT_BINARY_DIR}/metadata.json @ONLY)

add_library(entraille MODULE greffon.cpp)
set_target_properties(entraille PROPERTIES OUTPUT_NAME entraille_konsole PREFIX "")
target_include_directories(entraille PRIVATE ${CMAKE_CURRENT_BINARY_DIR})   # theme.h (install.sh), metadata.json
target_link_libraries(entraille PRIVATE Qt6::Widgets)
