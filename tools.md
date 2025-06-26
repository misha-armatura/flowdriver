# FlowDriver - Development Tools

## 🔨 Build System & Dependencies
- **CMake 3.16+** - Primary build system
- **Qt6** - UI framework (Quick, WebSockets, Network)
- **gRPC & Protocol Buffers** - gRPC protocol support  
- **ZeroMQ** - Message queue protocol support
- **Boost** - System, URL, Beast libraries
- **OpenSSL** - SSL/TLS support
- **nlohmann/json** - JSON parsing and manipulation

## 🎨 Qt6/QML Development
- **Qt Creator** - Recommended IDE for Qt development
- **QML Live** - Live reloading for QML development
- **Qt Design Studio** - Visual QML design tool
- **Qt Linguist** - Internationalization and translation
- **qmlformat** - QML code formatter
- **qmllint** - QML linting and validation

## 🔍 Code Quality & Analysis
- **clang-format** - C++ code formatting
- **clang-tidy** - Static analysis and linting
- **cppcheck** - Additional static analysis
- **include-what-you-use** - Include optimization
- **valgrind** - Memory analysis (Linux)
- **AddressSanitizer** - Memory error detection
- **UndefinedBehaviorSanitizer** - UB detection

## 🧪 Testing Framework
- **GoogleTest** - C++ unit testing framework
- **Qt Test** - Qt-specific testing framework
- **QML TestCase** - QML component testing
- **Catch2** - Alternative C++ testing (if preferred)

## 📦 Package Management
- **vcpkg** - C++ package manager (recommended)
- **Conan** - Alternative package manager
- **Hunter** - CMake-based dependency manager

## 🚀 Performance & Profiling
- **perf** - Linux performance profiler
- **Instruments** - macOS profiling tools
- **Intel VTune** - Performance profiler
- **Qt Creator Profiler** - Integrated QML profiling
- **Hotspot** - GUI for perf data

## 🔧 Development Environment
- **VS Code** - Primary development editor
  - C++ Extension Pack
  - CMake Tools
  - Qt for Python (for QML support)
  - clang-format extension
- **CLion** - Alternative C++ IDE
- **Qt Creator** - Qt-specific IDE

## 🤖 AI Development Assistants

### Primary AI Assistant
- **Claude Sonnet (via Cursor)** - Main coding assistant
  - Code generation and refactoring
  - Architecture design assistance
  - Bug fixing and optimization
  - Documentation generation

### Supplementary AI Tools
- **GitHub Copilot** - Code completion and suggestions
- **TabNine** - AI code completion
- **Codeium** - Free AI coding assistant
- **ChatGPT** - Problem solving and explanations

### AI Workflow Integration
- **AI Code Review** - Automated PR reviews
- **AI Testing** - Test generation assistance
- **AI Documentation** - Automatic docs generation
- **AI Refactoring** - Code structure improvements

## 📊 Project Management
- **GitHub Issues** - Task and bug tracking
- **GitHub Projects** - Kanban board for development
- **Markdown** - Documentation format
- **Mermaid** - Diagram generation

## 🚦 CI/CD & Automation
- **GitHub Actions** - Continuous integration
- **Docker** - Containerization for builds
- **CMake CTest** - Automated testing
- **CPack** - Application packaging

## 🔒 Security & Analysis
- **osv-scanner** - Vulnerability scanning
- **Bandit** - Security linting (if using Python scripts)
- **clang-static-analyzer** - Security-focused analysis
- **Snyk** - Dependency vulnerability scanning

## 🎯 Protocol Testing Tools
- **Postman** - REST API testing reference
- **BloomRPC** - gRPC testing tool
- **Evans** - gRPC CLI client
- **websocat** - WebSocket testing
- **ZeroMQ Guide tools** - ZMQ testing utilities

## 📚 Documentation Tools
- **Doxygen** - C++ documentation generation
- **Sphinx** - Advanced documentation (if needed)
- **PlantUML** - Architecture diagrams
- **Mermaid** - Flow diagrams in markdown

## 🖥️ Platform-Specific Tools

### Linux
- **GDB** - Debugging
- **KCacheGrind** - Profile visualization
- **AppImage** - Application packaging

### macOS
- **Xcode** - Native development tools
- **Instruments** - Profiling
- **create-dmg** - DMG packaging

### Windows
- **Visual Studio** - Windows development
- **WinDbg** - Windows debugging
- **WiX Toolset** - MSI packaging

## ⚡ Quick Setup Commands
```bash
# Install essential tools (Ubuntu/Debian)
sudo apt install build-essential cmake qt6-base-dev qt6-declarative-dev
sudo apt install clang-format clang-tidy cppcheck valgrind

# Install via vcpkg
vcpkg install grpc protobuf nlohmann-json boost-system boost-url zeromq

# Setup development environment
mkdir build && cd build
cmake -DCMAKE_BUILD_TYPE=Debug ..
make -j$(nproc)
```

## 🎨 Recommended Development Workflow
1. **AI-Assisted Design** - Use Claude for architecture planning
2. **TDD Development** - Write tests first with GoogleTest
3. **Continuous Formatting** - Auto-format on save
4. **Regular Profiling** - Profile UI performance regularly
5. **AI Code Review** - Use AI for self-review before commits
6. **Automated Testing** - Run full test suite on every commit 