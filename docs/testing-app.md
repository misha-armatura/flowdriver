# FlowDriver Testing App Guide

This guide lists practical endpoints for manual FlowDriver checks and optional external smoke tests.

Default smoke tests use local in-process services. Public endpoints are useful for real network checks, but they are not stable enough for required CI gates.

## Public Test Endpoints

| Protocol | Resource | Endpoint | Use it for |
| --- | --- | --- | --- |
| REST | Postman Echo | `https://postman-echo.com/get` | GET/POST echo, query params, headers. |
| REST | HTTPBin | `https://httpbin.org/get`, `https://httpbin.org/anything`, `https://httpbin.org/status/200` | Methods, status codes, auth, redirects, request inspection. |
| REST | JSONPlaceholder | `https://jsonplaceholder.typicode.com/posts/1` | Fake REST resources for CRUD-like UI checks. |
| GraphQL | Postman Echo GraphQL | `https://graphql.postman-echo.com/graphql` | GraphQL echo/service checks. |
| GraphQL | Countries API | `https://countries.trevorblades.com/` | Public country, continent, and language queries. |
| GraphQL | SWAPI GraphQL | `https://swapi-graphql.netlify.app/.netlify/functions/index` | Relation-heavy GraphQL queries. |
| WebSocket | Postman WebSocket Echo | `wss://ws.postman-echo.com/raw` | Raw WebSocket echo. |
| WebSocket | WebSocket.org Echo | `wss://echo.websocket.org` | Simple echo checks. Availability can vary. |
| gRPC | Postman gRPC Echo | `grpc.postman-echo.com:443` | Public gRPC echo with server reflection and `SayHello`. |
| ZeroMQ | Local guide setup | `tcp://127.0.0.1:5555` / `tcp://*:5555` | Local REQ/REP, PUB/SUB, PUSH/PULL checks. |

Sources: Postman Echo docs, Postman gRPC docs, HTTPBin, JSONPlaceholder, Countries API, WebSocket.org, and ZeroMQ docs.

## FlowDriver Manual Checks

### REST

Use `REST` in Composer.

GET:

```text
https://postman-echo.com/get?hello=flowdriver
```

POST JSON:

```text
https://httpbin.org/anything
```

Body:

```json
{"hello":"flowdriver"}
```

Headers:

```text
Content-Type: application/json
```

Expected result: timeline gets `REST` outbound and inbound events, inspector shows HTTP status, headers, body, timing, and payload size.

### GraphQL

Use `GraphQL` in Composer.

Endpoint:

```text
https://countries.trevorblades.com/
```

Query:

```graphql
query Country($code: ID!) {
  country(code: $code) {
    name
    capital
    currency
  }
}
```

Variables:

```json
{"code":"FI"}
```

Expected result: timeline gets `GraphQL` outbound and inbound events, inspector shows `Finland`, `Helsinki`, and `EUR` in the response body.

### WebSocket

Use `WebSocket` in Composer.

Endpoint:

```text
wss://ws.postman-echo.com/raw
```

Frame:

```json
{"type":"ping","source":"flowdriver"}
```

Expected result: timeline shows `WebSocket` connect, sent frame, received frame, and disconnect/error events. The received payload should match the sent message.

### gRPC

Use `gRPC` in Composer.

Endpoint:

```text
grpc.postman-echo.com:443
```

FlowDriver supports server reflection for endpoints that expose the standard reflection service.

Manual FlowDriver check:

```text
Endpoint: grpc.postman-echo.com:443
TLS: Off
Action: Reflection
```

Expected result: service and method selectors populate from the reflected descriptors. Some public gRPC endpoints use unusual TLS/plaintext settings, so keep this as an external compatibility check rather than a required CI gate.

### ZeroMQ

ZeroMQ endpoints are not usually public hosted URLs. Use a local REP socket.

Server endpoint:

```text
tcp://*:5555
```

Client endpoint:

```text
tcp://127.0.0.1:5555
```

Expected result: timeline shows `ZeroMQ` connect, sent frame, received frame, and close/error events.

## CLI Smoke Tests

Local deterministic tests:

```bash
/Users/misha/Developer/cpp/build-flowdriver-qt6-Debug/bin/flowdriver_smoke_tests
```

List available tests:

```bash
/Users/misha/Developer/cpp/build-flowdriver-qt6-Debug/bin/flowdriver_smoke_tests --list
```

Run public endpoint checks:

```bash
/Users/misha/Developer/cpp/build-flowdriver-qt6-Debug/bin/flowdriver_smoke_tests --external
```

Run one external group:

```bash
/Users/misha/Developer/cpp/build-flowdriver-qt6-Debug/bin/flowdriver_smoke_tests --only external-rest
/Users/misha/Developer/cpp/build-flowdriver-qt6-Debug/bin/flowdriver_smoke_tests --only external-graphql
/Users/misha/Developer/cpp/build-flowdriver-qt6-Debug/bin/flowdriver_smoke_tests --only external-websocket
/Users/misha/Developer/cpp/build-flowdriver-qt6-Debug/bin/flowdriver_smoke_tests --only external-grpc
```

External checks should not block CI unless the runner has stable internet access and public endpoint failures are acceptable as infrastructure failures.
