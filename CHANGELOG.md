# Changelog

All notable changes to FlowDriver will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.9.0] - 2025-01-01

### Added
- Multi-protocol support (REST, gRPC, WebSocket, ZeroMQ)
- Modern Qt6-based QML UI with custom theming system
- REST API testing with full HTTP method support (GET, POST, PUT, DELETE, PATCH, HEAD, OPTIONS)
- gRPC support with dynamic proto file loading and service discovery
- WebSocket client with real-time messaging
- ZeroMQ support with multiple patterns (REQ-REP, PUB-SUB, PUSH-PULL, DEALER-ROUTER)
- Authentication support (Basic, Bearer, API Key)
- Request/response monitoring with metrics
- JSON formatting and syntax highlighting
- SSL/TLS support for secure connections
- Export functionality for responses (JSON, Plain Text)
- Protocol-specific configuration UI
- Loading states and error handling UI
- Response time visualization and performance metrics
- Custom UI component library (SimpleApp components)
- Comprehensive theming system (Colors, Spacing, Typography)
- CI/CD pipeline setup

### Changed
- Migrated from Qt5 to Qt6
- Improved UI with modern design patterns
- Enhanced build system with system libraries support
- Optimized build time (30 seconds with system libraries)

### Fixed
- Build issues with system gRPC on Ubuntu 24.04
- Build compatibility with Abseil library
- ZeroMQ linking errors
- CMake Qt6 integration and QML module registration
- Boost library compatibility (1.89.0)
- grpc_cpp_plugin path handling

### Technical Details
- Built with C++23
- Uses Qt 6.x (Quick, Core, Network, WebSockets)
- Dependencies: gRPC, Boost, ZeroMQ, nlohmann_json
- Cross-platform: Ubuntu 24.04, macOS (Intel/ARM), Windows 11

## [Unreleased]

### Planned
- Request collections and folders system
- Environment variable management
- Pre/post request scripts
- Automated testing interface
- Light/Dark theme switching
- Request history with search
- Collection import/export (Postman format)
- Comprehensive test suite
- Application packaging (AppImage, DMG, MSI)

---

[0.9.0]: https://github.com/misha-armatura/flowdriver/releases/tag/v0.9.0
