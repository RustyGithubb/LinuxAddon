cmake_minimum_required(VERSION 3.20)
project(entraille-verre CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

set(QT_MAJOR_VERSION 6)
set(KDE_INSTALL_USE_QT_SYS_PATHS ON)   # dossier QML de Qt (/usr/lib64/qt6/qml)
include(KDEInstallDirs6)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick)
find_package(KF6WindowSystem REQUIRED)

qt_policy(SET QTP0001 NEW)
qt_add_qml_module(entrailleverre
    URI org.entraille.verre
    VERSION 1.0
    PLUGIN_TARGET entrailleverre
    OUTPUT_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/org/entraille/verre
    NO_GENERATE_PLUGIN_SOURCE
    CLASS_NAME EntrailleVerrePlugin
    SOURCES zoneverre.h zoneverre.cpp zoneclics.h zoneclics.cpp plugin.cpp
)
target_link_libraries(entrailleverre PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick KF6::WindowSystem)

set(DOSSIER ${KDE_INSTALL_QMLDIR}/org/entraille/verre)
install(TARGETS entrailleverre DESTINATION ${DOSSIER})
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/org/entraille/verre/qmldir ${CMAKE_CURRENT_BINARY_DIR}/org/entraille/verre/entrailleverre.qmltypes DESTINATION ${DOSSIER})
