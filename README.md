FlowDriver
==========

FlowDriver is a desktop API testing client for REST, gRPC, WebSocket, and ZeroMQ.
It is built with Qt 6 and modern C++.

Features
--------

- REST requests with headers, query params, body editor, auth, and response export.
- gRPC unary and streaming calls from user-loaded `.proto` files.
- WebSocket connect/send/receive flows.
- ZeroMQ REQ/REP, PUB/SUB, PUSH/PULL, and DEALER/ROUTER patterns.
- Cross-platform desktop builds for Ubuntu, macOS, and Windows.

Build
-----

### Ubuntu 24.04

```bash
sudo apt-get update
sudo apt-get install -y \
  qt6-base-dev qt6-declarative-dev qt6-websockets-dev \
  libgrpc++-dev libgrpc-dev protobuf-compiler-grpc \
  libprotobuf-dev libprotoc-dev libabsl-dev \
  libboost-url-dev libboost-system-dev libssl-dev \
  libzmq3-dev nlohmann-json3-dev build-essential cmake pkg-config git wget

wget https://github.com/zeromq/cppzmq/archive/v4.11.0.tar.gz
tar -xzf v4.11.0.tar.gz
sudo cp cppzmq-4.11.0/*.hpp /usr/include/

cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=ON
cmake --build build --parallel
ctest --test-dir build --output-on-failure
./build/bin/flowdriver
```

### macOS

```bash
brew install qt6 grpc protobuf boost zeromq cppzmq nlohmann-json
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=ON -DCMAKE_PREFIX_PATH=/opt/homebrew/opt/qt
cmake --build build --parallel
ctest --test-dir build --output-on-failure
open build/bin/flowdriver.app
```

### Windows

Install Visual Studio 2022, Qt 6, and vcpkg, then:

```powershell
C:\vcpkg\vcpkg install grpc:x64-windows protobuf:x64-windows boost-url:x64-windows zeromq:x64-windows cppzmq:x64-windows nlohmann-json:x64-windows abseil:x64-windows --recurse
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DUSE_SYSTEM_LIBS=ON -DCMAKE_TOOLCHAIN_FILE=C:/vcpkg/scripts/buildsystems/vcpkg.cmake
cmake --build build --config Release --parallel
.\build\bin\Release\flowdriver.exe
```

Release Artifacts
-----------------

GitHub Actions builds:

- `flowdriver-linux-x86_64.tar.gz`
- `flowdriver-macos-arm64.dmg`
- `flowdriver-windows-x64.zip`

Create a release by pushing a version tag:

```bash
git tag v0.9.0
git push origin v0.9.0
```

Development Notes
-----------------

- `core/` contains protocol implementations.
- `models/` contains Qt/QML-facing controllers and models.
- `qml/` contains the application UI.
- `proto/` contains FlowDriver's internal smoke-test service definition.

Troubleshooting
---------------

- If CMake finds the wrong Qt, pass `-DCMAKE_PREFIX_PATH=/opt/homebrew/opt/qt` on macOS or the matching Qt install path on Windows.
- If Homebrew dependencies move after upgrades, remove the build directory and configure again.
- If protobuf errors mention incompatible generated code, remove `build/` so protobuf files are regenerated with the current `protoc`.
