# Contributing to FlowDriver

Thank you for your interest in contributing to FlowDriver! This document provides guidelines for contributing to the project.

## Code of Conduct

By participating in this project, you agree to abide by our [Code of Conduct](CODE_OF_CONDUCT.md).

## Getting Started

### Prerequisites

Before you begin, ensure you have the following installed:

- **macOS:** Qt6, gRPC, protobuf, Boost, ZeroMQ, cppzmq, nlohmann-json (via Homebrew)
- **Ubuntu 24.04:** See README.md for package installation
- **Windows 11:** See README.md for MSYS2 setup
- CMake 3.28+
- C++23 compatible compiler (GCC 13+, Clang 16+, or MSVC 2022+)

### Development Setup

1. Fork the repository on GitHub
2. Clone your fork locally:
   ```bash
   git clone https://github.com/YOUR-USERNAME/flowdriver.git
   cd flowdriver
   ```

3. Add the upstream repository:
   ```bash
   git remote add upstream https://github.com/misha-armatura/flowdriver.git
   ```

4. Build the project (see README.md for platform-specific instructions):
   ```bash
   rm -rf build && mkdir build && cd build
   cmake ..
   make -j$(sysctl -n hw.ncpu)  # macOS
   # or make -j$(nproc)         # Linux
   ```

## Development Workflow

### Branching Strategy

- `master` - Stable release branch
- `develop` - Main development branch
- Feature branches: `feature/your-feature-name`
- Bug fixes: `fix/issue-description`

### Making Changes

1. Create a new branch from `develop`:
   ```bash
   git checkout develop
   git pull upstream develop
   git checkout -b feature/your-feature-name
   ```

2. Make your changes following our coding standards (see below)

3. Build and test your changes:
   ```bash
   cd build
   cmake ..
   make -j$(sysctl -n hw.ncpu)
   ./bin/flowdriver  # Test manually
   ```

4. Commit your changes with clear, descriptive messages:
   ```bash
   git add .
   git commit -m "Add feature: brief description

   Longer explanation of what changed and why."
   ```

5. Push to your fork and create a pull request:
   ```bash
   git push origin feature/your-feature-name
   ```

## Coding Standards

### C++ Code Style

- **Standard:** C++23
- **Formatting:** Use `.clang-format` configuration (if available, or follow existing style)
- **Naming:**
  - Classes: `PascalCase` (e.g., `RequestManager`)
  - Functions/methods: `camelCase` (e.g., `executeRequest`)
  - Variables: `camelCase` or `snake_case` for internal variables
  - Constants: `UPPER_CASE` or `kConstantName`
  - Member variables: `m_variableName` prefix

- **Headers:**
  - Always include copyright header (see existing files)
  - Use include guards or `#pragma once`
  - Forward declare when possible

- **Best Practices:**
  - Prefer `std::unique_ptr` and `std::shared_ptr` over raw pointers
  - Use `const` wherever appropriate
  - No `using namespace` in headers
  - Initialize all member variables
  - Handle errors with exceptions or return codes appropriately

### QML Code Style

- Use 4-space indentation
- Follow Qt Quick coding conventions
- Use meaningful component and property names
- Add copyright header to all QML files

### Commit Messages

Follow conventional commits format:
```
type(scope): brief description

Longer explanation if needed.

Fixes #123
```

Types: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`

## Pull Request Process

1. **Update Documentation:** Ensure README.md and other docs reflect your changes
2. **Test Thoroughly:** Verify your changes work on at least one platform
3. **Clean Commit History:** Squash WIP commits if necessary
4. **Reference Issues:** Link related issues in PR description
5. **Request Review:** Tag relevant maintainers

### PR Checklist

- [ ] Code follows project style guidelines
- [ ] All files have copyright headers
- [ ] Changes are documented in code comments
- [ ] Manual testing completed
- [ ] No debug output (`std::cout`, `console.log`) left in code
- [ ] CMakeLists.txt updated if files added/removed
- [ ] README.md updated if user-facing changes made

## Reporting Bugs

Use GitHub Issues to report bugs. Include:
- **Description:** Clear description of the bug
- **Steps to Reproduce:** Numbered list of steps
- **Expected Behavior:** What should happen
- **Actual Behavior:** What actually happens
- **Environment:** OS, Qt version, build configuration
- **Screenshots/Logs:** If applicable

## Feature Requests

We welcome feature requests! Please:
1. Check existing issues for duplicates
2. Clearly describe the use case
3. Explain why this benefits FlowDriver users
4. Consider implementation approach

## Testing

Currently, FlowDriver does not have automated tests. Manual testing is required:

1. **Protocol Testing:**
   - REST: Test with public APIs (e.g., httpbin.org)
   - gRPC: Test with test servers (e.g., grpcb.in)
   - WebSocket: Test with echo servers
   - ZeroMQ: Test all patterns (REQ-REP, PUB-SUB, PUSH-PULL, DEALER-ROUTER)

2. **UI Testing:**
   - Verify all protocol selection works
   - Test request builder with various inputs
   - Verify response viewer displays correctly
   - Test export functionality (JSON, CSV, HTML)

## Questions?

- Open a discussion on GitHub
- Check existing issues and PRs
- Refer to architecture documentation in CLAUDE.md

Thank you for contributing to FlowDriver!
