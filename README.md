FlowDriver
==========

FlowDriver is a desktop API testing client for REST, gRPC, WebSocket, and ZeroMQ.
It is built with Qt 6 and modern C++.

Beta Target
-----------

The current beta distribution target is Ubuntu 24.04.

macOS and Windows builds exist as manual CI targets, but they are experimental for now and are not part of the default beta release path. Ubuntu is the platform we build, smoke-test, package, and publish by default.

Features
--------

- REST requests with headers, query params, body editor, auth, and response export.
- gRPC unary and streaming calls from user-loaded `.proto` files.
- WebSocket connect/send/receive flows.
- ZeroMQ REQ/REP, PUB/SUB, PUSH/PULL, and DEALER/ROUTER patterns.

Build On Ubuntu
---------------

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

Ubuntu Beta Artifact
--------------------

GitHub Actions publishes:

- `flowdriver-linux-x86_64.tar.gz`

The archive contains:

- `flowdriver` executable
- `flowdriver.desktop`
- `icons/hicolor/scalable/apps/flowdriver.svg`
- `README.txt`

Run it directly:

```bash
tar -xzf flowdriver-linux-x86_64.tar.gz
cd flowdriver-linux-x86_64
./flowdriver
```

Optional desktop launcher install:

```bash
mkdir -p ~/.local/share/applications ~/.local/share/icons/hicolor/scalable/apps
cp flowdriver.desktop ~/.local/share/applications/
cp icons/hicolor/scalable/apps/flowdriver.svg ~/.local/share/icons/hicolor/scalable/apps/
update-desktop-database ~/.local/share/applications 2>/dev/null || true
```

Manual macOS / Windows Checks
-----------------------------

The CI workflow can still run macOS and Windows manually from GitHub Actions with `workflow_dispatch` inputs:

- `build_macos=true`
- `build_windows=true`

These jobs are useful for compatibility checks, but they do not block the Ubuntu beta release.

Create A Beta Release
---------------------

After Ubuntu CI is green:

```bash
git tag v0.9.0-beta.1
git push origin v0.9.0-beta.1
```

Development Notes
-----------------

- `core/` contains protocol implementations.
- `models/` contains Qt/QML-facing controllers and models.
- `qml/` contains the application UI.
- `cmake/Dependencies.cmake` contains dependency compatibility logic.
- `packaging/linux/` contains the Ubuntu beta package metadata.
- `proto/` contains FlowDriver's internal smoke-test service definition.

Troubleshooting
---------------

- If CMake finds the wrong Qt on macOS, pass `-DCMAKE_PREFIX_PATH=/opt/homebrew/opt/qt`.
- If Homebrew dependencies move after upgrades, remove the build directory and configure again.
- If protobuf errors mention incompatible generated code, remove `build/` so protobuf files are regenerated with the current `protoc`.
