cmake_minimum_required(VERSION 3.16)

project(flowdriver VERSION 0.9.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

include_directories(${CMAKE_CURRENT_SOURCE_DIR}/include)

# Option to use FetchContent instead of system packages
option(USE_SYSTEM_LIBS "Use system-installed libraries instead of fetching them" ON)

# Always require Qt6 from system as it's complex to build
find_package(Qt6 REQUIRED COMPONENTS Quick Core Network WebSockets Gui Qml QuickControls2)

if(USE_SYSTEM_LIBS)
    message(STATUS "Using system-installed libraries")
    
    # System package dependencies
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

    # ZeroMQ handling for system libs
    find_package(ZeroMQ QUIET)
    
    if(NOT ZeroMQ_FOUND)
        # Try pkg-config if find_package fails
        find_package(PkgConfig REQUIRED)
        pkg_check_modules(ZMQ REQUIRED libzmq>=4.0.0)
    endif()

    find_path(CPPZMQ_INCLUDE_DIR NAMES zmq.hpp
        HINTS /opt/homebrew/include /usr/local/include /usr/include)
    if(NOT CPPZMQ_INCLUDE_DIR)
        message(WARNING "cppzmq header 'zmq.hpp' not found")
    endif()

    if(APPLE AND NOT TARGET libzmq AND NOT TARGET ZeroMQ::ZeroMQ)
        link_directories(/opt/homebrew/opt/zeromq/lib)
    endif()

else()
    message(STATUS "Using FetchContent to download and build libraries")
    include(FetchContent)
    
    # Set policies and options for FetchContent builds
    set(CMAKE_POLICY_DEFAULT_CMP0077 NEW)  # Allow setting options
    set(CMAKE_POLICY_DEFAULT_CMP0063 NEW)  # Honor visibility properties
    
    # Disable installation for all FetchContent dependencies
    set(ABSL_ENABLE_INSTALL OFF CACHE BOOL "" FORCE)
    set(ABSL_PROPAGATE_CXX_STD ON CACHE BOOL "" FORCE)
    set(protobuf_INSTALL OFF CACHE BOOL "" FORCE)
    set(gRPC_INSTALL OFF CACHE BOOL "" FORCE)
    set(UTF8_RANGE_ENABLE_INSTALL OFF CACHE BOOL "" FORCE)
    set(RE2_BUILD_TESTING OFF CACHE BOOL "" FORCE)
    
    # OpenSSL and zlib - use system versions (complex to build)
    find_package(OpenSSL REQUIRED)
    find_package(ZLIB REQUIRED)
    
    # Fetch gRPC and dependencies - use older, more stable version
    FetchContent_Declare(
        grpc
        GIT_REPOSITORY https://github.com/grpc/grpc
        GIT_TAG        v1.74.1  # More stable version with better CMake support
        GIT_SUBMODULES_RECURSE ON
    )
    
    # Configure gRPC build options
    set(gRPC_BUILD_TESTS OFF CACHE BOOL "" FORCE)
    set(gRPC_BUILD_CSHARP_EXT OFF CACHE BOOL "" FORCE)
    set(gRPC_BUILD_GRPC_CSHARP_PLUGIN OFF CACHE BOOL "" FORCE)
    set(gRPC_BUILD_GRPC_NODE_PLUGIN OFF CACHE BOOL "" FORCE)
    set(gRPC_BUILD_GRPC_OBJECTIVE_C_PLUGIN OFF CACHE BOOL "" FORCE)
    set(gRPC_BUILD_GRPC_PHP_PLUGIN OFF CACHE BOOL "" FORCE)
    set(gRPC_BUILD_GRPC_PYTHON_PLUGIN OFF CACHE BOOL "" FORCE)
    set(gRPC_BUILD_GRPC_RUBY_PLUGIN OFF CACHE BOOL "" FORCE)
    set(gRPC_BACKWARDS_COMPATIBILITY_MODE ON CACHE BOOL "" FORCE)
    
    FetchContent_MakeAvailable(grpc)

    # Fetch Boost - use simpler approach
    FetchContent_Declare(
        boost
        URL https://github.com/boostorg/boost/releases/download/boost-1.89.0/boost-1.89.0-cmake.tar.xz
        DOWNLOAD_EXTRACT_TIMESTAMP ON
    )
    
    set(BOOST_ENABLE_CMAKE ON CACHE BOOL "" FORCE)
    set(BOOST_INCLUDE_LIBRARIES "system;url" CACHE STRING "" FORCE)
    set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
    
    FetchContent_MakeAvailable(boost)

    # Fetch nlohmann_json - lightweight, no CMake issues
    FetchContent_Declare(
        nlohmann_json
        GIT_REPOSITORY https://github.com/nlohmann/json.git
        GIT_TAG v3.12.0
        GIT_SHALLOW ON
    )
    set(JSON_BuildTests OFF CACHE BOOL "" FORCE)
    FetchContent_MakeAvailable(nlohmann_json)

    # Fetch ZeroMQ
    FetchContent_Declare(
        libzmq
        GIT_REPOSITORY https://github.com/zeromq/libzmq.git
        GIT_TAG v4.3.5
        GIT_SHALLOW ON
    )
    
    set(WITH_PERF_TOOL OFF CACHE BOOL "" FORCE)
    set(ZMQ_BUILD_TESTS OFF CACHE BOOL "" FORCE)
    set(ENABLE_CPACK OFF CACHE BOOL "" FORCE)
    set(BUILD_STATIC ON CACHE BOOL "" FORCE)
    set(BUILD_SHARED OFF CACHE BOOL "" FORCE)
    
    FetchContent_MakeAvailable(libzmq)

    # Fetch cppzmq (header-only, simple)
    FetchContent_Declare(
        cppzmq
        GIT_REPOSITORY https://github.com/zeromq/cppzmq.git
        GIT_TAG v4.11.0
        GIT_SHALLOW ON
    )
    
    set(CPPZMQ_BUILD_TESTS OFF CACHE BOOL "" FORCE)
    
    FetchContent_MakeAvailable(cppzmq)
    
    # Set up consistent target aliases
    if(NOT TARGET gRPC::grpc++)
        add_library(gRPC::grpc++ ALIAS grpc++)
    endif()
    if(NOT TARGET gRPC::grpc++_reflection)
        add_library(gRPC::grpc++_reflection ALIAS grpc++_reflection)
    endif()
    if(NOT TARGET protobuf::libprotobuf)
        add_library(protobuf::libprotobuf ALIAS libprotobuf)
    endif()
    if(NOT TARGET protobuf::protoc)
        add_library(protobuf::protoc ALIAS protoc)
    endif()
    
    # Boost targets
    if(TARGET Boost::system AND NOT TARGET boost_system)
        # Already has correct name
    elseif(TARGET boost_system AND NOT TARGET Boost::system)
        add_library(Boost::system ALIAS boost_system)
    endif()
    
    if(TARGET Boost::url AND NOT TARGET boost_url)
        # Already has correct name  
    elseif(TARGET boost_url AND NOT TARGET Boost::url)
        add_library(Boost::url ALIAS boost_url)
    endif()
    
    # ZeroMQ targets - check what was actually built
    if(NOT TARGET ZeroMQ::ZeroMQ)
        if(TARGET libzmq-static)
            add_library(ZeroMQ::ZeroMQ ALIAS libzmq-static)
            message(STATUS "Created ZeroMQ::ZeroMQ alias for libzmq-static")
        elseif(TARGET libzmq)
            add_library(ZeroMQ::ZeroMQ ALIAS libzmq)
            message(STATUS "Created ZeroMQ::ZeroMQ alias for libzmq")
        elseif(TARGET zmq)
            add_library(ZeroMQ::ZeroMQ ALIAS zmq)
            message(STATUS "Created ZeroMQ::ZeroMQ alias for zmq")
        else()
            message(WARNING "No ZeroMQ target found - available targets will be listed")
        endif()
    endif()
    
    # Set include directories for fetched libraries
    set(CPPZMQ_INCLUDE_DIR ${cppzmq_SOURCE_DIR})
endif()

# Generate protobuf and gRPC code
set(PROTO_FILES "${CMAKE_CURRENT_SOURCE_DIR}/proto/flowdriver.proto")
set(PROTO_SRC_DIR "${CMAKE_CURRENT_BINARY_DIR}")

# Find gRPC plugin
if(USE_SYSTEM_LIBS)
    find_program(GRPC_CPP_PLUGIN grpc_cpp_plugin REQUIRED)
else()
    set(GRPC_CPP_PLUGIN $<TARGET_FILE:grpc_cpp_plugin>)
endif()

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
    DEPENDS "${PROTO_FILES}" protobuf::protoc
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
)

# Link Abseil libraries (different target names for system vs FetchContent)
if(USE_SYSTEM_LIBS)
    target_link_libraries(flowdriver_proto PUBLIC
        absl::base
        absl::strings
        absl::str_format
        absl::cord
        absl::time
    )
else()
    # FetchContent gRPC includes Abseil, use the actual target names
    target_link_libraries(flowdriver_proto PUBLIC
        absl::base
        absl::strings
        absl::str_format
        absl::cord
        absl::time
    )
endif()

target_include_directories(flowdriver_proto
    PUBLIC
    ${PROTO_SRC_DIR}
)

# Core library
add_library(flowdriver_core STATIC
    include/core/protocol_handler.hpp
    include/core/rest_handler.hpp
    include/core/websocket_handler.hpp
    include/core/zeromq_handler.hpp
    include/core/grpc_handler.hpp
    include/core/types.hpp
    include/core/auth_manager.hpp
    src/core/rest_handler.cpp
    src/core/protocol_handler.cpp
    src/core/websocket_handler.cpp
    src/core/zeromq_handler.cpp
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

# Link ZeroMQ
if(USE_SYSTEM_LIBS)
    if(TARGET ZeroMQ::ZeroMQ)
        target_link_libraries(flowdriver_core PUBLIC ZeroMQ::ZeroMQ)
    else()
        target_link_libraries(flowdriver_core PUBLIC zmq)
    endif()
else()
    target_link_libraries(flowdriver_core PUBLIC ZeroMQ::ZeroMQ cppzmq)
endif()

target_include_directories(flowdriver_core
    PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${PROTO_SRC_DIR}
    ${CPPZMQ_INCLUDE_DIR}
    ${CMAKE_CURRENT_BINARY_DIR}
)

if(USE_SYSTEM_LIBS)
    target_include_directories(flowdriver_core PUBLIC
        ${ZeroMQ_INCLUDE_DIRS}
        ${OPENSSL_INCLUDE_DIR}
        ${Boost_INCLUDE_DIRS}
        ${Qt6Core_INCLUDE_DIRS}
        ${Qt6Quick_INCLUDE_DIRS}
        ${Qt6Gui_INCLUDE_DIRS}
        ${Qt6Qml_INCLUDE_DIRS}
    )
endif()

# Add link directories if needed (system libs)
if(USE_SYSTEM_LIBS)
    link_directories(${ZeroMQ_LIBRARY_DIRS})
endif()

# UI Models library
add_library(flowdriver_models STATIC
    include/models/request_manager.hpp
    include/models/body_model.hpp
    include/models/headers_model.hpp
    include/models/query_model.hpp
    include/models/response_model.hpp
    include/models/auth_model.hpp

    src/models/request_manager.cpp
    src/models/body_model.cpp
    src/models/headers_model.cpp
    src/models/query_model.cpp
    src/models/response_model.cpp
    src/models/auth_model.cpp

)

target_include_directories(flowdriver_models
    PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_BINARY_DIR}
)

if(USE_SYSTEM_LIBS)
    target_include_directories(flowdriver_models PUBLIC
        ${Qt6Core_INCLUDE_DIRS}
        ${Qt6Quick_INCLUDE_DIRS}
        ${Qt6Gui_INCLUDE_DIRS}
        ${Qt6Qml_INCLUDE_DIRS}
    )
endif()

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
    nlohmann_json::nlohmann_json
)

# Link ZeroMQ to main executable
if(USE_SYSTEM_LIBS)
    if(TARGET ZeroMQ::ZeroMQ)
        target_link_libraries(flowdriver PRIVATE ZeroMQ::ZeroMQ)
    else()
        target_link_libraries(flowdriver PRIVATE zmq)
    endif()
else()
    target_link_libraries(flowdriver PRIVATE ZeroMQ::ZeroMQ)
endif()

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
        qml/AuthEditor.qml
        qml/ExportDialog.qml

        qml/components/ModernButton.qml
        qml/components/ModernCard.qml
        qml/components/ModernInput.qml
        qml/components/ErrorBanner.qml
        qml/components/LoadingOverlay.qml

        qml/components/SimpleAppComboBox.qml
        qml/components/SimpleAppTextField.qml
        qml/components/SimpleAppButton.qml
        qml/components/qmldir
        qml/theme/Colors.qml
        qml/theme/Spacing.qml
        qml/theme/Typography.qml

        qml/theme/qmldir
    RESOURCES
        qml/icons/settings.svg
        qml/icons/add.svg
    IMPORT_PATH
        ${CMAKE_CURRENT_SOURCE_DIR}/qml
        ${CMAKE_CURRENT_SOURCE_DIR}/qml/theme
)

# Expose version to the application
target_compile_definitions(flowdriver PRIVATE FLOWDRIVER_VERSION="${PROJECT_VERSION}")

# Install rules
install(TARGETS flowdriver
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)
