cmake_minimum_required(VERSION 3.27.9)
project(SmarTESTUiC02 LANGUAGES CXX)

find_package(Qt6 6.5.2 REQUIRED COMPONENTS Core Gui Widgets)
message(STATUS "UI-C02 Qt configuration version: ${Qt6_VERSION}")

add_executable(smartest-c02 main.cpp resources.qrc)
set_target_properties(smartest-c02 PROPERTIES
    CXX_STANDARD 17
    CXX_STANDARD_REQUIRED YES
    CXX_EXTENSIONS NO
    AUTORCC ON
)
target_link_libraries(smartest-c02 PRIVATE Qt6::Core Qt6::Gui Qt6::Widgets)
