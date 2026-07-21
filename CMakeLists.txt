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

# ---- Dependencies -------------------------------------------------------------
include(cmake/Dependencies.cmake)

# ---- Project includes ---------------------------------------------------------
include_directories(${CMAKE_CURRENT_SOURCE_DIR}/include)
# ---- Protobuf / gRPC codegen -------------------------------------------------
set(PROTO_FILES
  "${CMAKE_CURRENT_SOURCE_DIR}/proto/flowdriver.proto"
  "${CMAKE_CURRENT_SOURCE_DIR}/proto/grpc_reflection_v1alpha.proto"
)
set(PROTO_SRC_DIR "${CMAKE_CURRENT_BINARY_DIR}/generated")
file(MAKE_DIRECTORY "${PROTO_SRC_DIR}")

add_custom_command(
  OUTPUT
    "${PROTO_SRC_DIR}/flowdriver.pb.cc"
    "${PROTO_SRC_DIR}/flowdriver.pb.h"
    "${PROTO_SRC_DIR}/flowdriver.grpc.pb.cc"
    "${PROTO_SRC_DIR}/flowdriver.grpc.pb.h"
    "${PROTO_SRC_DIR}/grpc_reflection_v1alpha.pb.cc"
    "${PROTO_SRC_DIR}/grpc_reflection_v1alpha.pb.h"
    "${PROTO_SRC_DIR}/grpc_reflection_v1alpha.grpc.pb.cc"
    "${PROTO_SRC_DIR}/grpc_reflection_v1alpha.grpc.pb.h"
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
  ${PROTO_SRC_DIR}/grpc_reflection_v1alpha.pb.cc
  ${PROTO_SRC_DIR}/grpc_reflection_v1alpha.grpc.pb.cc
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
  src/core/grpc_streaming.cpp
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

# ---- QML-facing application layer ---------------------------------------------
add_library(flowdriver_app STATIC
  include/support/controller_utils.hpp
  include/controllers/rest_controller.hpp
  include/controllers/graphql_controller.hpp
  include/controllers/grpc_controller.hpp
  include/controllers/websocket_controller.hpp
  include/controllers/zeromq_controller.hpp
  include/models/exchange_timeline_model.hpp
  include/controllers/flow_controller.hpp
  include/stores/session_store.hpp
  include/stores/context_store.hpp
  include/stores/proto_file_store.hpp
  include/stores/certificate_store.hpp
  include/models/body_model.hpp
  include/models/headers_model.hpp
  include/models/query_model.hpp
  include/models/response_model.hpp
  include/models/auth_model.hpp

  src/controllers/rest_controller.cpp
  src/controllers/graphql_controller.cpp
  src/controllers/grpc_controller.cpp
  src/controllers/websocket_controller.cpp
  src/controllers/zeromq_controller.cpp
  src/models/exchange_timeline_model.cpp
  src/controllers/flow_controller.cpp
  src/stores/session_store.cpp
  src/stores/context_store.cpp
  src/stores/proto_file_store.cpp
  src/stores/certificate_store.cpp
  src/models/body_model.cpp
  src/models/headers_model.cpp
  src/models/query_model.cpp
  src/models/response_model.cpp
  src/models/auth_model.cpp
)

target_include_directories(flowdriver_app
  PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_BINARY_DIR}
)

target_link_libraries(flowdriver_app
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
    flowdriver_app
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

  target_include_directories(flowdriver_smoke_tests BEFORE PRIVATE
    ${PROTO_SRC_DIR}
  )

  target_link_libraries(flowdriver_smoke_tests
    PRIVATE
      flowdriver_app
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
    qml/FlowCockpit.qml
    qml/FlowMap.qml
    qml/ExchangeTimeline.qml
    qml/ExchangeInspector.qml
    qml/Composer.qml
    qml/resources/ResourcePanel.qml
    qml/resources/SessionsResource.qml
    qml/resources/ContextsResource.qml
    qml/resources/ProtoFilesResource.qml
    qml/resources/CertificatesResource.qml
    qml/ProtocolBadge.qml
    qml/SvgIcon.qml
    qml/BodyEditor.qml
    qml/AuthEditor.qml
    qml/components/ModernCard.qml
    qml/components/ErrorBanner.qml
    qml/components/LoadingOverlay.qml
    qml/components/SimpleAppComboBox.qml
    qml/components/SimpleAppTextField.qml
    qml/components/SimpleAppButton.qml
    qml/components/FlowScrollBar.qml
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
