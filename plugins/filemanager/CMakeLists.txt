cmake_minimum_required(VERSION 3.21)
project(qs-filemanager LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt6 REQUIRED COMPONENTS Core Qml)
include(CTest)
qt_standard_project_setup(REQUIRES 6.5)
qt_add_library(qs_filemanager SHARED)
qt_add_qml_module(qs_filemanager URI InspireFileManager VERSION 1.0
    OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/InspireFileManager"
    SOURCES FileManagerService.h FileManagerService.cpp)
target_link_libraries(qs_filemanager PRIVATE Qt6::Core Qt6::Qml)
target_compile_options(qs_filemanager PRIVATE -Wall -Wextra -Werror)
install(TARGETS qs_filemanager qs_filemanagerplugin LIBRARY DESTINATION "lib/qt-6/qml/InspireFileManager")
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/InspireFileManager/qmldir"
    "${CMAKE_CURRENT_BINARY_DIR}/InspireFileManager/InspireFileManager.qmltypes"
    DESTINATION "lib/qt-6/qml/InspireFileManager" OPTIONAL)
if(BUILD_TESTING)
    find_package(Qt6 REQUIRED COMPONENTS Test)
    qt_add_executable(qs_filemanager_test tests/FileManagerServiceTest.cpp)
    target_link_libraries(qs_filemanager_test PRIVATE qs_filemanager Qt6::Core Qt6::Test)
    add_test(NAME qs_filemanager_test COMMAND qs_filemanager_test)
endif()
