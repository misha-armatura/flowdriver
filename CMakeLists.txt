cmake_minimum_required(VERSION 3.16)

project(flowdriver VERSION 0.9.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

# Add include directory to include path for all targets
include_directories(${CMAKE_CURRENT_SOURCE_DIR}/include)

# Dependencies
find_package(Qt6 REQUIRED COMPONENTS Quick Core Network WebSockets Gui Qml QuickControls2)
find_package(gRPC CONFIG REQUIRED)
find_package(absl REQUIRED COMPONENTS
    base
    strings
    str_format
    cord
    time
)
find_package(Boost REQUIRED COMPONENTS 
    system    # Required by Beast
    url       # For URL parsing
)
find_package(OpenSSL REQUIRED)  # Required by Beast
find_package(nlohmann_json REQUIRED)

# Generate protobuf and gRPC code
set(PROTO_FILES "${CMAKE_CURRENT_SOURCE_DIR}/proto/flowdriver.proto")
set(PROTO_SRC_DIR "${CMAKE_CURRENT_BINARY_DIR}")

# Use system gRPC plugin
find_program(GRPC_CPP_PLUGIN grpc_cpp_plugin REQUIRED)

add_custom_command(
    OUTPUT 
        "${PROTO_SRC_DIR}/flowdriver.pb.cc"
        "${PROTO_SRC_DIR}/flowdriver.pb.h"
        "${PROTO_SRC_DIR}/flowdriver.grpc.pb.cc"
        "${PROTO_SRC_DIR}/flowdriver.grpc.pb.h"
    COMMAND $<TARGET_FILE:protobuf::protoc>
        --grpc_out="${PROTO_SRC_DIR}"
        --cpp_out="${PROTO_SRC_DIR}"
        -I "${CMAKE_CURRENT_SOURCE_DIR}/proto"
        --plugin=protoc-gen-grpc="${GRPC_CPP_PLUGIN}"
        "${PROTO_FILES}"
    DEPENDS "${PROTO_FILES}"
)

# Create library for generated protobuf code
add_library(flowdriver_proto
    ${PROTO_SRC_DIR}/flowdriver.pb.cc
    ${PROTO_SRC_DIR}/flowdriver.grpc.pb.cc
)

target_link_libraries(flowdriver_proto
    PUBLIC
    protobuf::libprotobuf
    gRPC::grpc++
    gRPC::grpc++_reflection
    absl::base
    absl::strings
    absl::str_format
    absl::cord
    absl::time
)

target_include_directories(flowdriver_proto
    PUBLIC
    ${PROTO_SRC_DIR}
)

# Add the cmake modules directory to the search path
list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")

find_package(ZeroMQ QUIET)

if(NOT ZeroMQ_FOUND)
    # Try pkg-config if find_package fails
    find_package(PkgConfig REQUIRED)
    pkg_check_modules(ZMQ REQUIRED libzmq>=4.0.0)
endif()

find_path(CPPZMQ_INCLUDE_DIR NAMES zmq.hpp
    HINTS /opt/homebrew/include /usr/local/include /usr/include)
if(NOT CPPZMQ_INCLUDE_DIR)
    message(WARNING "cppzmq header 'zmq.hpp' not found. Install via Homebrew: brew install cppzmq")
endif()

# On macOS/Homebrew, help the linker find libzmq if no imported target is available
if(APPLE AND NOT TARGET libzmq AND NOT TARGET ZeroMQ::ZeroMQ)
    link_directories(/opt/homebrew/opt/zeromq/lib)
endif()

# Core library
add_library(flowdriver_core STATIC
    include/core/protocol_handler.hpp
    include/core/rest_handler.hpp
    include/core/websocket_handler.hpp
    include/core/zeromq_handler.hpp
    #include/core/zeromq_handler_impl.hpp
    include/core/grpc_handler.hpp
    include/core/types.hpp
    include/core/auth_manager.hpp
    src/core/rest_handler.cpp
    src/core/protocol_handler.cpp
    src/core/websocket_handler.cpp
    src/core/zeromq_handler.cpp
    #src/core/zeromq_handler_impl.cpp
    src/core/grpc_handler.cpp
    src/core/auth_manager.cpp
)

target_link_libraries(flowdriver_core
    PUBLIC
    flowdriver_proto
    Qt6::Core
    Qt6::Network
    Qt6::WebSockets
    Qt6::Quick
    Qt6::Qml
    Qt6::Gui
    Boost::system
    Boost::url
    OpenSSL::SSL
    OpenSSL::Crypto
)

# If ZeroMQ imported target exists, use it; else fall back to plain 'zmq'
if(TARGET ZeroMQ::ZeroMQ)
    target_link_libraries(flowdriver_core PUBLIC ZeroMQ::ZeroMQ)
else()
    target_link_libraries(flowdriver_core PUBLIC zmq)
endif()

target_include_directories(flowdriver_core
    PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${PROTO_SRC_DIR}
    ${ZeroMQ_INCLUDE_DIRS}
    ${CPPZMQ_INCLUDE_DIR}
    ${OPENSSL_INCLUDE_DIR}
    ${Boost_INCLUDE_DIRS}
    ${CMAKE_CURRENT_BINARY_DIR}
    ${Qt6Core_INCLUDE_DIRS}
    ${Qt6Quick_INCLUDE_DIRS}
    ${Qt6Gui_INCLUDE_DIRS}
    ${Qt6Qml_INCLUDE_DIRS}
)

# Add link directories if needed
link_directories(${ZeroMQ_LIBRARY_DIRS})

# UI Models library
add_library(flowdriver_models STATIC
    include/models/request_manager.hpp
    include/models/body_model.hpp
    include/models/headers_model.hpp
    include/models/query_model.hpp
    include/models/response_model.hpp
    include/models/auth_model.hpp
    include/models/workspace_model.hpp
    src/models/request_manager.cpp
    src/models/body_model.cpp
    src/models/headers_model.cpp
    src/models/query_model.cpp
    src/models/response_model.cpp
    src/models/auth_model.cpp
    src/models/workspace_model.cpp
)

target_include_directories(flowdriver_models
    PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_BINARY_DIR}
    ${Qt6Core_INCLUDE_DIRS}
    ${Qt6Quick_INCLUDE_DIRS}
    ${Qt6Gui_INCLUDE_DIRS}
    ${Qt6Qml_INCLUDE_DIRS}
)

target_link_libraries(flowdriver_models
    PUBLIC
    flowdriver_core
    flowdriver_proto
    Qt6::Core
    Qt6::Quick
    Qt6::Gui
    Qt6::Qml
    nlohmann_json::nlohmann_json
)

# Main executable
add_executable(flowdriver
    src/main.cpp
    qml/qml.qrc
)

# Place the executable under bin/ to avoid name clashes with generated dirs
set_target_properties(flowdriver PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)

target_include_directories(flowdriver
    PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_BINARY_DIR} 
)

target_link_libraries(flowdriver
    PRIVATE
    flowdriver_models  
    flowdriver_core    
    flowdriver_proto   
    Qt6::Core
    Qt6::Quick
    Qt6::Gui
    Qt6::Qml
    Qt6::QuickControls2
    protobuf::libprotobuf
    gRPC::grpc++
    zmq
    nlohmann_json::nlohmann_json
)

# QML module registration
qt_add_qml_module(flowdriver
    URI FlowDriver.UI
    VERSION 1.0
    SOURCES
        src/main.cpp
    QML_FILES
        qml/main.qml
        qml/RequestBuilder.qml
        qml/ResponseViewer.qml
        qml/HeadersEditor.qml
        qml/HeaderRow.qml
        qml/BodyEditor.qml
        qml/QueryEditor.qml
        qml/QueryParamRow.qml
        qml/WorkspaceDialog.qml
        qml/AuthEditor.qml
        qml/ExportDialog.qml
        qml/BenchmarkPanel.qml
        qml/HistoryPanel.qml
        qml/views/GrpcView.qml
        qml/components/Sidebar.qml
        qml/components/ModernButton.qml
        qml/components/ModernCard.qml
        qml/components/ModernInput.qml
        qml/components/ErrorBanner.qml
        qml/components/LoadingOverlay.qml
        qml/components/AppButton.qml
        qml/components/AppTextField.qml
        qml/components/AppCard.qml
        qml/components/AppComboBox.qml
        qml/components/AppDialog.qml
        qml/components/SimpleAppComboBox.qml
        qml/components/SimpleAppTextField.qml
        qml/components/SimpleAppButton.qml
        qml/components/qmldir
        qml/theme/Colors.qml
        qml/theme/Spacing.qml
        qml/theme/Typography.qml
        qml/theme/Theme.qml
        qml/theme/qmldir
    RESOURCES
        qml/icons/settings.svg
        qml/icons/add.svg
        qtquickcontrols2.conf
    IMPORT_PATH
        ${CMAKE_CURRENT_SOURCE_DIR}/qml
        ${CMAKE_CURRENT_SOURCE_DIR}/qml/theme
)

# Add workspace model source files
target_sources(flowdriver PRIVATE
    src/models/workspace_model.cpp
)

# Add workspace model headers
target_include_directories(flowdriver PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

# Link against nlohmann_json
target_link_libraries(flowdriver PRIVATE
    nlohmann_json::nlohmann_json
)

# Expose version to the application
target_compile_definitions(flowdriver PRIVATE FLOWDRIVER_VERSION="${PROJECT_VERSION}")

# Install rules
install(TARGETS flowdriver
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
