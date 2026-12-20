cmake_minimum_required(VERSION 3.20)
project(entraille-decoration CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

set(QT_MAJOR_VERSION 6)
set(KDE_INSTALL_USE_QT_SYS_PATHS ON)   # installe dans le dossier des greffons de Qt (/usr/lib64/qt6/plugins)
include(KDEInstallDirs6)               # avant find_package(Qt6), sinon avertissements de chemins

find_package(Qt6 REQUIRED COMPONENTS Core Gui)
find_package(KF6CoreAddons REQUIRED)
find_package(KDecoration3 REQUIRED)

add_library(entraille MODULE entraille.cpp)
set_target_properties(entraille PROPERTIES OUTPUT_NAME org.entraille.decoration PREFIX "")
target_include_directories(entraille PRIVATE ${CMAKE_CURRENT_BINARY_DIR})   # theme.h (install.sh)
target_link_libraries(entraille PRIVATE Qt6::Core Qt6::Gui KF6::CoreAddons KDecoration3::KDecoration)

install(TARGETS entraille DESTINATION ${KDE_INSTALL_PLUGINDIR}/org.kde.kdecoration3)
