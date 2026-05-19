cmake_minimum_required(VERSION 3.16)

project(flowdriver VERSION 0.9.0 LANGUAGES CXX)

include(CTest)

# ---- Toolchain / language -----------------------------------------------------
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# Option to use system-installed libraries vs FetchContent
option(USE_SYSTEM_LIBS "Use system-installed libraries instead of FetchContent" ON)

# Compiler warnings
if(MSVC)
  add_compile_options(/permissive- /Zc:__cplusplus /W4)
else()
  add_compile_options(-Wall -Wextra -Wpedantic)
endif()

# ---- Qt from system (always required) ----------------------------------------
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

function(flowdriver_prune_missing_interface_include_dirs target_name)
  if(NOT TARGET "${target_name}")
    return()
  endif()

  set(_stale_gstreamer_headers "/Library/Frameworks/GStreamer.framework/Headers")
  foreach(_prop IN ITEMS INTERFACE_INCLUDE_DIRECTORIES INTERFACE_SYSTEM_INCLUDE_DIRECTORIES)
    get_target_property(_include_dirs "${target_name}" "${_prop}")
    if(NOT _include_dirs OR _include_dirs STREQUAL "${_prop}-NOTFOUND")
      continue()
    endif()

    set(_filtered_include_dirs "")
    foreach(_dir IN LISTS _include_dirs)
      if(_dir MATCHES "GStreamer\\.framework/Headers" AND NOT IS_DIRECTORY "${_stale_gstreamer_headers}")
        message(WARNING "Pruning stale GStreamer include from imported target ${target_name}: ${_dir}")
        continue()
      endif()

      if(_dir MATCHES "^\\$<")
        list(APPEND _filtered_include_dirs "${_dir}")
      elseif(IS_DIRECTORY "${_dir}")
        list(APPEND _filtered_include_dirs "${_dir}")
      else()
        message(WARNING "Pruning missing include dir '${_dir}' from imported target ${target_name}")
      endif()
    endforeach()

    set_target_properties("${target_name}" PROPERTIES
      "${_prop}" "${_filtered_include_dirs}"
    )
  endforeach()
endfunction()

function(flowdriver_prune_targets_with_prefix prefix)
  get_property(_all_targets GLOBAL PROPERTY TARGETS)
  foreach(_target IN LISTS _all_targets)
    if(_target MATCHES "^${prefix}")
      flowdriver_prune_missing_interface_include_dirs("${_target}")
    endif()
  endforeach()
endfunction()

function(flowdriver_ensure_openssl_targets)
  if(TARGET OpenSSL::SSL AND TARGET OpenSSL::Crypto)
    return()
  endif()

  if(APPLE AND NOT OPENSSL_ROOT_DIR)
    if(EXISTS "/opt/homebrew/opt/openssl@3")
      set(OPENSSL_ROOT_DIR "/opt/homebrew/opt/openssl@3" CACHE PATH "OpenSSL root" FORCE)
    elseif(EXISTS "/usr/local/opt/openssl@3")
      set(OPENSSL_ROOT_DIR "/usr/local/opt/openssl@3" CACHE PATH "OpenSSL root" FORCE)
    endif()
  endif()

  if(NOT TARGET OpenSSL::SSL OR NOT TARGET OpenSSL::Crypto)
    find_package(OpenSSL QUIET)
  endif()

  if(NOT TARGET OpenSSL::SSL AND TARGET openssl::ssl)
    add_library(OpenSSL::SSL INTERFACE IMPORTED)
    target_link_libraries(OpenSSL::SSL INTERFACE openssl::ssl)
  endif()

  if(NOT TARGET OpenSSL::Crypto AND TARGET openssl::crypto)
    add_library(OpenSSL::Crypto INTERFACE IMPORTED)
    target_link_libraries(OpenSSL::Crypto INTERFACE openssl::crypto)
  endif()

  if(NOT TARGET OpenSSL::SSL OR NOT TARGET OpenSSL::Crypto)
    find_path(FLOWDRIVER_OPENSSL_INCLUDE_DIR
      NAMES openssl/ssl.h
      HINTS
        ${OPENSSL_ROOT_DIR}/include
        /opt/homebrew/opt/openssl@3/include
        /usr/local/opt/openssl@3/include
    )
    find_library(FLOWDRIVER_OPENSSL_SSL_LIB
      NAMES ssl libssl
      HINTS
        ${OPENSSL_ROOT_DIR}/lib
        /opt/homebrew/opt/openssl@3/lib
        /usr/local/opt/openssl@3/lib
    )
    find_library(FLOWDRIVER_OPENSSL_CRYPTO_LIB
      NAMES crypto libcrypto
      HINTS
        ${OPENSSL_ROOT_DIR}/lib
        /opt/homebrew/opt/openssl@3/lib
        /usr/local/opt/openssl@3/lib
    )

    if(FLOWDRIVER_OPENSSL_SSL_LIB AND NOT TARGET OpenSSL::SSL)
      add_library(OpenSSL::SSL UNKNOWN IMPORTED)
      set_target_properties(OpenSSL::SSL PROPERTIES
        IMPORTED_LOCATION "${FLOWDRIVER_OPENSSL_SSL_LIB}"
        INTERFACE_INCLUDE_DIRECTORIES "${FLOWDRIVER_OPENSSL_INCLUDE_DIR}"
      )
    endif()

    if(FLOWDRIVER_OPENSSL_CRYPTO_LIB AND NOT TARGET OpenSSL::Crypto)
      add_library(OpenSSL::Crypto UNKNOWN IMPORTED)
      set_target_properties(OpenSSL::Crypto PROPERTIES
        IMPORTED_LOCATION "${FLOWDRIVER_OPENSSL_CRYPTO_LIB}"
        INTERFACE_INCLUDE_DIRECTORIES "${FLOWDRIVER_OPENSSL_INCLUDE_DIR}"
      )
    endif()
  endif()

  if(NOT TARGET OpenSSL::SSL OR NOT TARGET OpenSSL::Crypto)
    message(FATAL_ERROR "OpenSSL targets are missing (expected OpenSSL::SSL and OpenSSL::Crypto)")
  endif()
endfunction()

find_package(Qt6 REQUIRED COMPONENTS Quick Core Network WebSockets Gui Qml QuickControls2)
if(COMMAND qt_policy)
  qt_policy(SET QTP0001 NEW)
  qt_policy(SET QTP0004 NEW)
endif()
flowdriver_prune_targets_with_prefix("Qt6::")

# ---- Project includes ---------------------------------------------------------
include_directories(${CMAKE_CURRENT_SOURCE_DIR}/include)

# ---- Dependencies -------------------------------------------------------------
if(USE_SYSTEM_LIBS)
    message(STATUS "Using system-installed libraries")

    # Find OpenSSL first so imported gRPC targets can resolve it immediately
    flowdriver_ensure_openssl_targets()

    # Find gRPC and protobuf
    find_package(gRPC CONFIG REQUIRED)
    flowdriver_prune_missing_interface_include_dirs(gRPC::grpc)
    flowdriver_prune_missing_interface_include_dirs(gRPC::grpc++)
    flowdriver_prune_missing_interface_include_dirs(gRPC::grpc++_reflection)
    find_package(Protobuf REQUIRED)

    # Find Abseil (required by gRPC)
    find_package(absl REQUIRED)

    # Find Boost
    find_package(Boost REQUIRED)

    # Find nlohmann_json
    find_package(nlohmann_json 3.0.0 REQUIRED)

    # Find ZeroMQ
    find_package(PkgConfig REQUIRED)
    pkg_check_modules(ZMQ REQUIRED libzmq>=4.0.0)

    # Find cppzmq headers
    find_path(CPPZMQ_INCLUDE_DIR
        NAMES zmq.hpp
        HINTS
            /opt/homebrew/include    # macOS Homebrew ARM
            /usr/local/include       # macOS Homebrew Intel / Linux
            /usr/include             # Linux
            ${CMAKE_PREFIX_PATH}/include
    )
    if(NOT CPPZMQ_INCLUDE_DIR)
        message(FATAL_ERROR "cppzmq header 'zmq.hpp' not found")
    endif()

    # ---- Create imported targets for consistency ------------------------------

    # gRPC targets (should already exist from find_package)
    if(NOT TARGET gRPC::grpc++)
        message(FATAL_ERROR "gRPC::grpc++ target not found")
    endif()
    if(NOT TARGET gRPC::grpc++_reflection)
        message(FATAL_ERROR "gRPC::grpc++_reflection target not found")
    endif()

    # Protobuf targets
    if(NOT TARGET protobuf::libprotobuf)
        if(TARGET protobuf::protobuf)
            add_library(protobuf::libprotobuf ALIAS protobuf::protobuf)
        else()
            message(FATAL_ERROR "protobuf::libprotobuf not found")
        endif()
    endif()
    if(NOT TARGET protobuf::protoc)
        message(FATAL_ERROR "protobuf::protoc not found")
    endif()

    # Create Boost::system and Boost::url targets
    # Boost 1.89.0+: system is header-only, url needs linking
    if(NOT TARGET Boost::system)
        add_library(Boost::system INTERFACE IMPORTED)
        set_target_properties(Boost::system PROPERTIES
            INTERFACE_INCLUDE_DIRECTORIES "${Boost_INCLUDE_DIRS}"
        )
    endif()

    if(NOT TARGET Boost::url)
        # Try to find boost_url library
        find_library(BOOST_URL_LIB
            NAMES boost_url libboost_url
            PATHS
                ${Boost_LIBRARY_DIRS}
                /opt/homebrew/opt/boost/lib
                /usr/local/lib
                /usr/lib
                /usr/lib/x86_64-linux-gnu
        )

        if(BOOST_URL_LIB)
            add_library(Boost::url INTERFACE IMPORTED)
            set_target_properties(Boost::url PROPERTIES
                INTERFACE_INCLUDE_DIRECTORIES "${Boost_INCLUDE_DIRS}"
                INTERFACE_LINK_LIBRARIES "${BOOST_URL_LIB}"
            )
        else()
            message(FATAL_ERROR "boost_url library not found")
        endif()
    endif()

    # Create ZeroMQ target
    add_library(ZeroMQ::ZeroMQ INTERFACE IMPORTED)
    set_target_properties(ZeroMQ::ZeroMQ PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${ZMQ_INCLUDE_DIRS};${CPPZMQ_INCLUDE_DIR}"
        INTERFACE_LINK_DIRECTORIES "${ZMQ_LIBRARY_DIRS}"
        INTERFACE_LINK_LIBRARIES "${ZMQ_LINK_LIBRARIES}"
    )
    flowdriver_prune_missing_interface_include_dirs(ZeroMQ::ZeroMQ)

    # Find protoc and grpc_cpp_plugin
    find_program(PROTOC_EXECUTABLE protoc
        HINTS
            /opt/homebrew/bin
            /usr/local/bin
            ${CMAKE_PREFIX_PATH}/bin
        REQUIRED
    )

    find_program(GRPC_CPP_PLUGIN grpc_cpp_plugin
        HINTS
            /opt/homebrew/bin
            /usr/local/bin
            ${CMAKE_PREFIX_PATH}/bin
        REQUIRED
    )

else()
    # ---- FetchContent mode ----------------------------------------------------
    message(STATUS "Using FetchContent to download and build libraries")
    include(FetchContent)

    # Set policies for FetchContent
    set(CMAKE_POLICY_DEFAULT_CMP0077 NEW)
    set(CMAKE_POLICY_DEFAULT_CMP0063 NEW)

    # OpenSSL and zlib - use system versions (complex to build)
    find_package(OpenSSL REQUIRED)
    find_package(ZLIB REQUIRED)

    # Fetch gRPC (includes protobuf and abseil)
    FetchContent_Declare(
        grpc
        GIT_REPOSITORY https://github.com/grpc/grpc
        GIT_TAG        v1.75.1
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

    # Fetch Boost
    FetchContent_Declare(
        boost
        URL https://github.com/boostorg/boost/releases/download/boost-1.89.0/boost-1.89.0-cmake.tar.xz
        DOWNLOAD_EXTRACT_TIMESTAMP ON
    )
    set(BOOST_ENABLE_CMAKE ON CACHE BOOL "" FORCE)
    set(BOOST_INCLUDE_LIBRARIES "system;url" CACHE STRING "" FORCE)
    FetchContent_MakeAvailable(boost)

    # Fetch nlohmann_json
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
    FetchContent_MakeAvailable(libzmq)

    FetchContent_Declare(
        cppzmq
        GIT_REPOSITORY https://github.com/zeromq/cppzmq.git
        GIT_TAG v4.11.0
        GIT_SHALLOW ON
    )
    set(CPPZMQ_BUILD_TESTS OFF CACHE BOOL "" FORCE)
    FetchContent_MakeAvailable(cppzmq)

    # Create target aliases for FetchContent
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
    if(TARGET boost_system AND NOT TARGET Boost::system)
        add_library(Boost::system ALIAS boost_system)
    endif()
    if(TARGET boost_url AND NOT TARGET Boost::url)
        add_library(Boost::url ALIAS boost_url)
    endif()

    # ZeroMQ target
    if(NOT TARGET ZeroMQ::ZeroMQ)
        if(TARGET libzmq-static)
            add_library(ZeroMQ::ZeroMQ ALIAS libzmq-static)
        elseif(TARGET libzmq)
            add_library(ZeroMQ::ZeroMQ ALIAS libzmq)
        elseif(TARGET zmq)
            add_library(ZeroMQ::ZeroMQ ALIAS zmq)
        else()
            message(FATAL_ERROR "No libzmq target found after FetchContent")
        endif()
    endif()

    set(CPPZMQ_INCLUDE_DIR ${cppzmq_SOURCE_DIR})
    set(GRPC_CPP_PLUGIN $<TARGET_FILE:grpc_cpp_plugin>)
    set(PROTOC_EXECUTABLE $<TARGET_FILE:protobuf::protoc>)
endif()

# ---- Protobuf / gRPC codegen -------------------------------------------------
set(PROTO_FILES "${CMAKE_CURRENT_SOURCE_DIR}/proto/flowdriver.proto")
set(PROTO_SRC_DIR "${CMAKE_CURRENT_BINARY_DIR}/generated")
file(MAKE_DIRECTORY "${PROTO_SRC_DIR}")

add_custom_command(
  OUTPUT
    "${PROTO_SRC_DIR}/flowdriver.pb.cc"
    "${PROTO_SRC_DIR}/flowdriver.pb.h"
    "${PROTO_SRC_DIR}/flowdriver.grpc.pb.cc"
    "${PROTO_SRC_DIR}/flowdriver.grpc.pb.h"
  COMMAND ${PROTOC_EXECUTABLE}
    --grpc_out=${PROTO_SRC_DIR}
    --cpp_out=${PROTO_SRC_DIR}
    -I ${CMAKE_CURRENT_SOURCE_DIR}/proto
    --plugin=protoc-gen-grpc=${GRPC_CPP_PLUGIN}
    ${PROTO_FILES}
  DEPENDS "${PROTO_FILES}"
  COMMENT "Generating protobuf and gRPC sources"
)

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

# ---- Core library ------------------------------------------------------------
add_library(flowdriver_core STATIC
  include/core/protocol_handler.hpp
  include/core/rest_handler.hpp
  include/core/websocket_handler.hpp
  include/core/zeromq_handler.hpp
  include/core/grpc_handler.hpp
  include/core/types.hpp
  src/core/rest_handler.cpp
  src/core/protocol_handler.cpp
  src/core/websocket_handler.cpp
  src/core/zeromq_handler.cpp
  src/core/grpc_handler.cpp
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
    ZeroMQ::ZeroMQ
    # Windows system libs for networking
    $<$<PLATFORM_ID:Windows>:ws2_32>
    $<$<PLATFORM_ID:Windows>:secur32>
    $<$<PLATFORM_ID:Windows>:crypt32>
    $<$<PLATFORM_ID:Windows>:Iphlpapi>
    $<$<PLATFORM_ID:Windows>:Bcrypt>
    $<$<PLATFORM_ID:Windows>:Userenv>
    $<$<PLATFORM_ID:Windows>:Advapi32>
    $<$<PLATFORM_ID:Windows>:Dbghelp>
)

target_include_directories(flowdriver_core
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${PROTO_SRC_DIR}
    ${CPPZMQ_INCLUDE_DIR}
    ${CMAKE_CURRENT_BINARY_DIR}
)

# ---- Models library -----------------------------------------------------------
add_library(flowdriver_models STATIC
  include/models/controller_utils.hpp
  include/models/rest_controller.hpp
  include/models/grpc_controller.hpp
  include/models/websocket_controller.hpp
  include/models/zeromq_controller.hpp
  include/models/body_model.hpp
  include/models/headers_model.hpp
  include/models/query_model.hpp
  include/models/response_model.hpp
  include/models/auth_model.hpp

  src/models/rest_controller.cpp
  src/models/grpc_controller.cpp
  src/models/websocket_controller.cpp
  src/models/zeromq_controller.cpp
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

# ---- Executable ---------------------------------------------------------------
add_executable(flowdriver
  src/main.cpp
  qml/qml.qrc
)

set_target_properties(flowdriver PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
  WIN32_EXECUTABLE $<PLATFORM_ID:Windows>  # GUI app on Windows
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

# ---- Smoke tests --------------------------------------------------------------
if(BUILD_TESTING)
  add_executable(flowdriver_smoke_tests
    tests/smoke/smoke_main.cpp
  )

  set_target_properties(flowdriver_smoke_tests PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
  )

  target_compile_definitions(flowdriver_smoke_tests PRIVATE
    FLOWDRIVER_PROTO_FILE="${CMAKE_CURRENT_SOURCE_DIR}/proto/flowdriver.proto"
  )

  target_link_libraries(flowdriver_smoke_tests
    PRIVATE
      flowdriver_core
      flowdriver_proto
      Qt6::Core
      Qt6::Network
      Qt6::WebSockets
      gRPC::grpc++
  )

  add_test(NAME smoke COMMAND $<TARGET_FILE:flowdriver_smoke_tests>)
endif()

# ---- QML module registration --------------------------------------------------
qt_add_qml_module(flowdriver
  URI FlowDriver.UI
  VERSION 1.0
  SOURCES
    src/main.cpp
  QML_FILES
    qml/main.qml
    qml/RequestBuilder.qml
    qml/ResponseViewer.qml
    qml/BodyEditor.qml
    qml/AuthEditor.qml
    qml/ExportDialog.qml
    qml/components/ModernCard.qml
    qml/components/ErrorBanner.qml
    qml/components/LoadingOverlay.qml
    qml/components/SimpleAppComboBox.qml
    qml/components/SimpleAppTextField.qml
    qml/components/SimpleAppButton.qml
    qml/theme/Colors.qml
    qml/theme/Spacing.qml
    qml/theme/Typography.qml
  RESOURCES
    qml/components/qmldir
    qml/theme/qmldir
    qml/icons/settings.svg
    qml/icons/add.svg
  IMPORT_PATH
    ${CMAKE_CURRENT_SOURCE_DIR}/qml
    ${CMAKE_CURRENT_SOURCE_DIR}/qml/theme
)

# ---- Defines / install --------------------------------------------------------
target_compile_definitions(flowdriver PRIVATE FLOWDRIVER_VERSION="${PROJECT_VERSION}")

install(TARGETS flowdriver
  BUNDLE DESTINATION .
  LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
  RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

# ---- Platform-specific deployment ---------------------------------------------
if(WIN32)
    # Copy Qt DLLs on Windows
    add_custom_command(TARGET flowdriver POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
        $<TARGET_FILE:Qt6::Core>
        $<TARGET_FILE_DIR:flowdriver>
    )
endif()

if(APPLE)
    # macOS bundle configuration
    set_target_properties(flowdriver PROPERTIES
        MACOSX_BUNDLE TRUE
        MACOSX_BUNDLE_GUI_IDENTIFIER com.flowdriver.app
        MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
        MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION}
    )
endif()
