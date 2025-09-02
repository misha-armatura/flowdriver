FlowDriver - Multi-Protocol API Testing Tool
==========================================

FlowDriver is a versatile API testing tool that supports multiple protocols including REST, gRPC, WebSocket, and ZeroMQ. Built with Qt6 and modern C++, it provides a flexible and user-friendly interface for testing various API endpoints.

Features
--------
- Multi-protocol support:
  * REST API testing
  * gRPC with dynamic proto file loading
  * WebSocket client
  * ZeroMQ with multiple patterns (REQ-REP, PUB-SUB, PUSH-PULL, DEALER-ROUTER)
- Real-time message exchange
- Authentication support (Basic, Bearer, API Key)
- Request/Response monitoring
- JSON formatting
- SSL/TLS support
- Dynamic protocol switching

Build Options
-------------

FlowDriver supports two build modes:

### Option 1: Using System Libraries (Default)
This mode uses system-installed packages and is faster to build but requires installing dependencies.

### Option 2: Using FetchContent (Fetch Dependencies)
This mode downloads and builds all dependencies automatically. It takes longer but requires fewer system dependencies.

Prerequisites
------------

### For Qt6 (Always Required)
Qt6 must be installed on your system as it's complex to build from source:

**Ubuntu/Debian:**
```bash
sudo apt install qt6-base-dev qt6-declarative-dev qt6-websockets-dev
```

**macOS (with Homebrew):**
```bash
brew install qt6
```

**Windows:**
Download and install Qt6 from https://www.qt.io/download

### For System Libraries Mode (USE_SYSTEM_LIBS=ON - Default)

**Ubuntu/Debian:**
```bash
sudo apt install protobuf-compiler-grpc \
                 libgrpc-dev \
                 libgrpc++-dev \
                 libprotobuf-dev \
                 protobuf-compiler \
                 libprotoc-dev \
                 libabsl-dev \
                 libboost-url-dev \
                 libboost-system-dev \
                 libboost-beast-dev \
                 libssl-dev \
                 libzmq3-dev \
                 libcppzmq-dev \
                 nlohmann-json3-dev \
                 build-essential \
                 cmake \
                 autoconf \
                 libtool \
                 pkg-config \
                 git
```

**macOS (with Homebrew):**
```bash
brew install grpc protobuf abseil boost openssl zeromq cppzmq nlohmann-json cmake git
```

### For FetchContent Mode (USE_SYSTEM_LIBS=OFF)

Only these minimal dependencies are required:

**Ubuntu/Debian:**
```bash
sudo apt install build-essential cmake git libssl-dev pkg-config
```

**macOS (with Homebrew):**
```bash
brew install cmake git openssl
```

Building
--------

### Method 1: Using System Libraries (Recommended for faster builds)

1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/flowdriver.git
   cd flowdriver
   ```

2. Create build directory:
   ```bash
   mkdir build
   cd build
   ```

3. Configure and build:
   ```bash
   cmake ..
   make -j$(nproc)
   ```

### Method 2: Using FetchContent (Self-contained, slower build)

1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/flowdriver.git
   cd flowdriver
   ```

2. Create build directory:
   ```bash
   mkdir build
   cd build
   ```

3. Configure with FetchContent and build:
   ```bash
   cmake -DUSE_SYSTEM_LIBS=OFF ..
   make -j$(nproc)
   ```

### Build Configuration Options

- `USE_SYSTEM_LIBS=ON` (default): Use system-installed libraries
- `USE_SYSTEM_LIBS=OFF`: Download and build dependencies using FetchContent
- `CMAKE_BUILD_TYPE=Release`: Build optimized release version
- `CMAKE_BUILD_TYPE=Debug`: Build debug version with debug symbols

Example with custom options:
```bash
cmake -DUSE_SYSTEM_LIBS=OFF -DCMAKE_BUILD_TYPE=Release ..
```

Running
-------
After building, the executable will be located in `build/bin/flowdriver`:

```bash
./bin/flowdriver
```

Build Time Expectations
----------------------
- **System Libraries Mode**: ~2-5 minutes (depending on system)
- **FetchContent Mode**: ~15-30 minutes (first build), ~2-5 minutes (subsequent builds)

The FetchContent mode will download and build:
- gRPC and Protocol Buffers (~10-15 minutes)
- Boost libraries (~3-5 minutes)
- ZeroMQ and cppzmq (~2-3 minutes)
- nlohmann_json (~1 minute)

Troubleshooting
--------------

### Common Issues with System Libraries Mode:
- **gRPC not found**: Ensure gRPC is installed with development headers
- **Abseil not found**: Install libabsl-dev or use FetchContent mode
- **ZeroMQ not found**: Install libzmq3-dev and libcppzmq-dev

### Common Issues with FetchContent Mode:
- **Long build times**: This is expected for the first build (~15-30 minutes)
- **Network issues**: Ensure internet connection for downloading dependencies
- **Disk space**: FetchContent mode requires more disk space (~2GB)
- **gRPC dependency conflicts**: Complex Abseil export target issues with newer gRPC versions
- **Ubuntu 24**: May have specific issues with gRPC v1.60+, fixed in updated CMake

### Solutions:
1. **Switch build modes**: If system libraries cause issues, try FetchContent mode and vice versa
2. **Clean build**: Remove build directory and rebuild completely
   ```bash
   rm -rf build && mkdir build && cd build
   ```
3. **Check Qt6 installation**: Ensure Qt6 is properly installed and in PATH
4. **For Ubuntu 24 FetchContent issues**: The CMake has been updated to use gRPC v1.54.3 which has better CMake support
5. **Install system dependencies**: If FetchContent fails, install system packages instead:
   ```bash
   # Ubuntu/Debian - install gRPC and dependencies
   sudo apt install libgrpc++-dev libgrpc-dev protobuf-compiler-grpc
   cmake -DUSE_SYSTEM_LIBS=ON ..
   ```

Usage
-----
1. REST API Testing:
   - Select REST protocol
   - Choose HTTP method (GET, POST, PUT, DELETE, PATCH)
   - Enter URL
   - Add headers, body, query parameters
   - Click Send

2. gRPC Testing:
   - Select gRPC protocol
   - Load .proto file using Browse button
   - Select service and method
   - Configure endpoint
   - Enable/disable SSL
   - Enter request payload
   - Click Send

3. WebSocket Testing:
   - Select WebSocket protocol
   - Enter WebSocket URL (ws:// or wss://)
   - Click Connect
   - Send/receive messages in real-time

4. ZeroMQ Testing:
   - Select ZeroMQ protocol
   - Choose pattern (REQ-REP, PUB-SUB, etc.)
   - Select role (REQUESTER, REPLIER, etc.)
   - Enter endpoint
   - Click Connect
   - Exchange messages based on pattern

Project Structure
---------------
- include/         - Header files
- src/            - Source files
- qml/            - QML interface files
- proto/          - Protocol buffer definitions

TESTING WEBSOCKET
For testing WebSocket connections, there are several publicly available WebSocket echo servers and testing services that you can use. These services allow you to connect, send messages, and receive responses, making them ideal for testing and debugging WebSocket clients. Here are some popular options:

---

### 1. **WebSocket Echo Servers**
These servers echo back any message you send, which is useful for testing basic WebSocket functionality.

- **wss://echo.websocket.org**
  A well-known WebSocket echo server. It responds with the same message you send.

- **wss://ws.postman-echo.com/socket**
  Provided by Postman, this WebSocket echo server is great for testing and debugging.

- **wss://echo.websocket.events**
  Another reliable WebSocket echo server.

---

### 2. **Public WebSocket APIs**
Some services provide WebSocket APIs for real-time data, such as cryptocurrency prices, stock prices, or weather updates.

- **wss://stream.binance.com:9443/ws/btcusdt@trade**
  Binance WebSocket API for real-time cryptocurrency trading data (e.g., BTC/USDT trades).

- **wss://ws.coincap.io/prices?assets=bitcoin,ethereum**
  CoinCap WebSocket API for real-time cryptocurrency prices.

- **wss://ws-feed.pro.coinbase.com**
  Coinbase Pro WebSocket API for real-time market data.

- **wss://api-pub.bitfinex.com/ws/2**
  Bitfinex WebSocket API for cryptocurrency trading data.

---

### 3. **Testing and Debugging Tools**
These tools provide WebSocket endpoints for testing and debugging.

- **websocat**
  A command-line WebSocket tool that can connect to WebSocket servers or act as a server.
  GitHub: [https://github.com/vi/websocat](https://github.com/vi/websocat)

- **Postman**
  Postman supports WebSocket testing. You can connect to WebSocket endpoints and send/receive messages.
  Website: [https://www.postman.com](https://www.postman.com)

- **WebSocket King**
  A browser-based WebSocket client for testing WebSocket connections.
  Website: [https://websocketking.com](https://websocketking.com)

---

### 4. **Custom WebSocket Servers**
If you need more control, you can set up your own WebSocket server for testing. Libraries like **Node.js (ws)**, **Python (websockets)**, or **Go (gorilla/websocket)** make it easy to create a WebSocket server.

---

### Summary
For quick testing, start with these public WebSocket servers:
- **wss://echo.websocket.org**
- **wss://ws.postman-echo.com/socket**
- **wss://echo.websocket.events**

For real-time data, try:
- **wss://stream.binance.com:9443/ws/btcusdt@trade**
- **wss://ws.coincap.io/prices?assets=bitcoin,ethereum**

For debugging, use tools like **Postman** or **WebSocket King**. If you need more control, consider setting up your own WebSocket server.

TESTING REST
For testing REST APIs, there are several publicly available services that provide endpoints for various HTTP methods (GET, POST, PUT, DELETE, etc.). These services are great for testing and debugging REST clients. Here are some popular options:

---

### 1. **httpbin.org**
   - A simple HTTP request and response service.
   - Provides endpoints for testing various HTTP methods, headers, authentication, and more.
   - Example endpoints:
     - `https://httpbin.org/get` - Returns GET data.
     - `https://httpbin.org/post` - Returns POST data.
     - `https://httpbin.org/put` - Returns PUT data.
     - `https://httpbin.org/delete` - Returns DELETE data.
     - `https://httpbin.org/status/{code}` - Returns the specified HTTP status code.
     - `https://httpbin.org/headers` - Returns request headers.
   - Website: [httpbin.org](https://httpbin.org)

---

### 2. **JSONPlaceholder**
   - A free online REST API for testing and prototyping.
   - Simulates a simple blog with posts, comments, users, and more.
   - Example endpoints:
     - `https://jsonplaceholder.typicode.com/posts` - Get all posts.
     - `https://jsonplaceholder.typicode.com/posts/1` - Get a specific post.
     - `https://jsonplaceholder.typicode.com/comments?postId=1` - Get comments for a post.
     - `https://jsonplaceholder.typicode.com/users` - Get all users.
   - Website: [JSONPlaceholder](https://jsonplaceholder.typicode.com)

---

### 3. **ReqRes**
   - A hosted REST API ready to respond to your requests.
   - Provides endpoints for testing CRUD operations.
   - Example endpoints:
     - `https://reqres.in/api/users` - Get a list of users.
     - `https://reqres.in/api/users/2` - Get a specific user.
     - `https://reqres.in/api/users` - Create a new user (POST).
     - `https://reqres.in/api/users/2` - Update a user (PUT/PATCH).
     - `https://reqres.in/api/users/2` - Delete a user (DELETE).
   - Website: [ReqRes](https://reqres.in)

---

### 4. **MockAPI**
   - A tool to create mock REST APIs for testing and prototyping.
   - You can create custom endpoints and define responses.
   - Example endpoints:
     - `https://mockapi.io/projects/{projectId}/endpoints`
   - Website: [MockAPI](https://mockapi.io)

---

### 5. **Postman Echo**
   - Provided by Postman, this service echoes back requests for testing.
   - Example endpoints:
     - `https://postman-echo.com/get` - Echo GET request.
     - `https://postman-echo.com/post` - Echo POST request.
     - `https://postman-echo.com/put` - Echo PUT request.
     - `https://postman-echo.com/delete` - Echo DELETE request.
   - Website: [Postman Echo](https://postman-echo.com)

---

### 6. **Public APIs**
   - Many public APIs can be used for testing REST clients. Examples include:
     - **OpenWeatherMap** (`https://api.openweathermap.org/data/2.5/weather`) - Weather data.
     - **GitHub API** (`https://api.github.com/users/{username}`) - GitHub user data.
     - **PokéAPI** (`https://pokeapi.co/api/v2/pokemon/{id}`) - Pokémon data.
     - **NASA API** (`https://api.nasa.gov/planetary/apod`) - Astronomy Picture of the Day.

---

### 7. **Local Testing Tools**
   - If you need more control, you can set up a local REST server for testing:
     - **JSON Server** (Node.js) - Quickly create a mock REST API from a JSON file.
       - GitHub: [JSON Server](https://github.com/typicode/json-server)
     - **Postman Mock Server** - Create a mock server using Postman.
       - Website: [Postman](https://www.postman.com)

---

### Summary
For quick testing, start with these services:
- **httpbin.org** - General HTTP testing.
- **JSONPlaceholder** - Simulates a blog with posts, comments, and users.
- **ReqRes** - CRUD operations for users.

For more advanced testing, use:
- **MockAPI** - Create custom mock APIs.
- **Postman Echo** - Echo requests for debugging.

For real-world data, explore public APIs like **OpenWeatherMap**, **GitHub API**, or **PokéAPI**. If you need full control, set up a local server using tools like **JSON Server** or **Postman Mock Server**.

TESTING GRPC
For testing gRPC, there are several publicly available services and tools that provide gRPC endpoints for testing and debugging. These services allow you to interact with gRPC APIs, send requests, and receive responses. Here are some popular options:

---

### 1. **grpcb.in**
   - A public gRPC testing service provided by the gRPC community.
   - Provides endpoints for testing gRPC methods, including unary, server streaming, client streaming, and bidirectional streaming.
   - Example endpoints:
     - `grpcb.in:9000` - Echo service (echoes back requests).
     - `grpcb.in:9001` - Health check service.
   - Website: [grpcb.in](https://grpcb.in)

---

### 2. **Evans**
   - A CLI tool for interacting with gRPC servers.
   - You can use Evans to test gRPC endpoints by connecting to a server and invoking methods.
   - Example:
     ```bash
     evans -r -p 50051 grpcb.in
     ```
   - GitHub: [Evans](https://github.com/ktr0731/evans)

---

### 3. **BloomRPC**
   - A GUI client for testing gRPC services.
   - Allows you to load `.proto` files, connect to gRPC servers, and invoke methods.
   - Website: [BloomRPC](https://github.com/uw-labs/bloomrpc)

---

### 4. **Postman (gRPC Support)**
   - Postman now supports gRPC, allowing you to test gRPC endpoints directly.
   - You can import `.proto` files, connect to gRPC servers, and send requests.
   - Website: [Postman](https://www.postman.com)

---

### 5. **gRPCurl**
   - A command-line tool for interacting with gRPC servers.
   - Similar to `curl` but for gRPC.
   - Example:
     ```bash
     grpcurl -plaintext grpcb.in:9000 list
     grpcurl -plaintext grpcb.in:9000 grpcbin.GRPCBin/Echo
     ```
   - GitHub: [gRPCurl](https://github.com/fullstorydev/grpcurl)

---

### 6. **Local Testing Tools**
   - If you need more control, you can set up a local gRPC server for testing:
     - **grpc-go** - A Go implementation of gRPC.
       - GitHub: [grpc-go](https://github.com/grpc/grpc-go)
     - **grpc-java** - A Java implementation of gRPC.
       - GitHub: [grpc-java](https://github.com/grpc/grpc-java)
     - **grpc-node** - A Node.js implementation of gRPC.
       - GitHub: [grpc-node](https://github.com/grpc/grpc-node)

---

### 7. **Public gRPC APIs**
   - Some public APIs provide gRPC endpoints for testing:
     - **Google APIs** - Many Google services (e.g., Google Cloud) provide gRPC endpoints.
     - **etcd** - A distributed key-value store with gRPC support.
       - Website: [etcd](https://etcd.io)

---

### Summary
For quick testing, start with these services:
- **grpcb.in** - Public gRPC testing service.
- **Evans** - CLI tool for interacting with gRPC servers.
- **BloomRPC** - GUI client for testing gRPC services.
If you need full control, set up a local gRPC server using tools like **grpc-go**, **grpc-java**, or **grpc-node**. For real-world data, explore public gRPC APIs like **Google APIs** or **etcd**.

