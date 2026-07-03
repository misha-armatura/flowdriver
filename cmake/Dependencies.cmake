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

if(APPLE)
  set(_flowdriver_vulkan_headers "${CMAKE_CURRENT_BINARY_DIR}/qt_stub_vulkan_headers")
  file(MAKE_DIRECTORY "${_flowdriver_vulkan_headers}")
  set(Vulkan_INCLUDE_DIR "${_flowdriver_vulkan_headers}" CACHE PATH "Qt WrapVulkanHeaders include directory" FORCE)
endif()

find_package(Qt6 REQUIRED COMPONENTS Quick Core Network WebSockets Gui Qml QuickControls2)
if(COMMAND qt_policy)
  qt_policy(SET QTP0001 NEW)
  qt_policy(SET QTP0004 NEW)
endif()
foreach(_qt_target IN ITEMS
  Qt6::Core
  Qt6::Gui
  Qt6::Qml
  Qt6::Quick
  Qt6::QuickControls2
  Qt6::Network
  Qt6::WebSockets
)
  flowdriver_prune_missing_interface_include_dirs("${_qt_target}")
endforeach()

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
