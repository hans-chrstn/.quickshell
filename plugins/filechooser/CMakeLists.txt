cmake_minimum_required(VERSION 3.21)
project(inspire-filechooser LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Core DBus Network Concurrent)

add_executable(inspire-filechooser main.cpp filechooser.cpp portaldialogs.cpp print.cpp)
target_link_libraries(inspire-filechooser PRIVATE Qt6::Core Qt6::DBus Qt6::Network Qt6::Concurrent)
install(TARGETS inspire-filechooser RUNTIME DESTINATION bin)
