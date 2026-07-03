# FlowDriver - Testing Guidelines

## 🎯 Testing Strategy Overview

FlowDriver uses a multi-layered testing approach ensuring reliability across all components:
- **Unit Tests** - Individual class/function testing
- **Integration Tests** - Component interaction testing  
- **UI Tests** - QML component and interaction testing
- **Protocol Tests** - Network protocol functionality
- **Performance Tests** - Load and stress testing

## 📋 Testing Requirements

### Coverage Targets
- **Minimum Coverage:** 80%
- **Core Components:** 90%+
- **UI Components:** 70%+ (focus on logic, not rendering)
- **Protocol Handlers:** 95%+

### Test Categories

#### 🔧 Unit Tests (GoogleTest)
**Location:** `tests/unit/`
**Framework:** GoogleTest + GMock
**Target:** C++ classes and functions

```cpp
// Example: test_rest_handler.cpp
#include <gtest/gtest.h>
#include <gmock/gmock.h>
#include "core/rest_handler.hpp"

class RestHandlerTest : public ::testing::Test {
protected:
    void SetUp() override {
        handler = std::make_unique<RestHandler>();
    }
    
    std::unique_ptr<RestHandler> handler;
};

TEST_F(RestHandlerTest, ShouldParseValidUrl) {
    // Test implementation
}
```

#### QML Tests (Qt Test)
**Location:** `tests/qml/`
**Framework:** Qt Test + TestCase
**Target:** QML components and UI logic

```qml
// Example: tst_FlowCockpit.qml
import QtTest 1.0
import FlowDriver.UI 1.0

TestCase {
    name: "FlowCockpit"
    
    function test_protocolSwitching() {
        // Test protocol switching functionality
    }
    
    function test_timelineSelection() {
        // Test timeline selection logic
    }
}
```

#### Integration Tests
**Location:** `tests/integration/`
**Framework:** GoogleTest
**Target:** Component interactions

```cpp
// Example: test_request_flow.cpp
TEST(RequestFlowTest, RestRequestEndToEnd) {
    // Test complete REST request flow
}
```

#### 🌐 Protocol Tests
**Location:** `tests/protocol/`
**Framework:** GoogleTest + Test Servers
**Target:** Network protocol implementations

```cpp
// Example: test_grpc_handler.cpp
TEST(GrpcHandlerTest, ShouldConnectToTestServer) {
    // Test gRPC connectivity with test server
}
```

## 🚀 Test Execution

### Local Development
```bash
# Build tests
mkdir build && cd build
cmake -DBUILD_TESTING=ON ..
make

# Run all tests
ctest

# Run specific test suite
./tests/unit/test_rest_handler
```

### Continuous Integration
```yaml
# .github/workflows/test.yml
- name: Run Tests
  run: |
    mkdir build && cd build
    cmake -DBUILD_TESTING=ON -DCMAKE_BUILD_TYPE=Debug ..
    make -j$(nproc)
    ctest --output-on-failure
```

## 📝 Testing Guidelines

### Unit Test Principles
- **Single Responsibility** - One test per behavior
- **Descriptive Names** - Test names should describe the behavior
- **Arrange-Act-Assert** - Clear test structure
- **No Dependencies** - Tests should be independent
- **Fast Execution** - Unit tests should run quickly

### QML Testing Best Practices
- **Component Isolation** - Test components in isolation
- **Mock Dependencies** - Mock C++ models and services
- **User Interaction** - Test click, keyboard, and touch events
- **Property Validation** - Verify property bindings work correctly
- **Animation Testing** - Test state transitions and animations

### Mock Strategy
```cpp
// Mock example for testing
class MockFlowController : public FlowController {
public:
    MOCK_METHOD(void, executeRest, (const QString&, const QString&, const QVariantList&, const QString&, const QString&));
    MOCK_METHOD(void, connectWebSocket, (const QString&));
};
```

### Test Data Management
- **Test Fixtures** - Use consistent test data
- **Data Builders** - Create test data programmatically
- **Resource Files** - Store test responses in resources
- **Environment Isolation** - Don't depend on external services

## 🎯 Test Categories by Component

### Core Components
- [ ] `AuthManager` - Authentication logic
- [ ] `RestHandler` - HTTP request handling
- [ ] `GrpcHandler` - gRPC communication
- [ ] `WebSocketHandler` - WebSocket connectivity
- [ ] `ZeromqHandler` - ZeroMQ messaging
- [ ] `ProtocolHandler` - Protocol abstraction

### Models
- [ ] `FlowController` - Flow orchestration and timeline capture
- [ ] `ExchangeTimelineModel` - Unified exchange event model
- [ ] `HeadersModel` - Header management
- [ ] `BodyModel` - Request body handling
- [ ] `AuthModel` - Authentication data
- [ ] `QueryModel` - Query parameter handling

### UI Components
- [ ] `FlowCockpit` - Main flow workspace
- [ ] `ExchangeTimeline` - Unified event timeline
- [ ] `ExchangeInspector` - Selected exchange details
- [ ] `Composer` - Protocol-specific request and frame composer
- [ ] `HeadersEditor` - Header editing
- [ ] `BodyEditor` - Body editing
- [ ] `AuthEditor` - Authentication setup
- [ ] `QueryEditor` - Query parameter editing

### Benchmark Components
- [ ] `BenchmarkEngine` - Performance testing
- [ ] `BenchmarkConfig` - Configuration management
- [ ] `ExportFormat` - Data export functionality

## 🔍 Test Utilities

### Network Test Helpers
```cpp
// HTTP test server for testing
class TestHttpServer {
public:
    void start(int port);
    void setResponse(const std::string& response);
    void expectRequest(const std::string& expected);
};
```

### QML Test Utilities
```qml
// QML test helpers
function clickAndWait(item, delay = 100) {
    mouseClick(item)
    wait(delay)
}

function waitForPropertyChange(object, property, expectedValue, timeout = 5000) {
    // Implementation
}
```

## 📊 Performance Testing

### Benchmarks
- **Request Throughput** - Requests per second
- **Memory Usage** - Memory consumption patterns
- **UI Responsiveness** - Frame rate and interaction latency
- **Protocol Performance** - Individual protocol benchmarks

### Stress Testing
- **Concurrent Requests** - Multiple simultaneous requests
- **Large Payloads** - Handle large request/response bodies
- **Long Running** - Extended operation stability
- **Resource Limits** - Behavior under resource constraints

## 🚦 CI/CD Integration

### Test Pipeline
1. **Static Analysis** - clang-tidy, cppcheck
2. **Unit Tests** - Fast feedback on code changes
3. **Integration Tests** - Component interaction validation
4. **UI Tests** - QML component testing
5. **Performance Tests** - Regression detection
6. **Coverage Report** - Ensure coverage targets met

### Quality Gates
- All tests must pass
- Coverage must meet minimum thresholds
- No critical static analysis issues
- Performance benchmarks within acceptable ranges

## 📈 Test Metrics

### Tracking
- **Test Count** - Number of tests per component
- **Coverage Percentage** - Code coverage metrics
- **Test Execution Time** - Performance of test suite
- **Failure Rate** - Test stability metrics

### Reporting
- **Coverage Reports** - Generated after each build
- **Test Results** - Detailed pass/fail information
- **Performance Trends** - Historical performance data
- **Quality Metrics** - Overall project health indicators

## 🛠️ Test Maintenance

### Regular Tasks
- **Update Test Data** - Keep test scenarios current
- **Refactor Tests** - Maintain test code quality
- **Performance Tuning** - Optimize slow tests
- **Dependency Updates** - Keep test frameworks current

### Best Practices
- **Test Review** - Include tests in code review
- **Test Documentation** - Document complex test scenarios
- **Test Automation** - Automate test execution and reporting
- **Continuous Improvement** - Regular retrospectives on testing 