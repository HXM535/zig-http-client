# zig-http-client

A minimal HTTP/1.1 client for Zig 0.16.0, written in the style of the standard library.

No TLS, no connection pooling, no HTTP/2 — just a clean, blocking client that shows how Zig's new `std.Io` and `std.process.Init` work together. If you need production features, use [httpx.zig](https://github.com/muhammad-fiaz/httpx.zig) or [dusty](https://github.com/dweiller/dusty) instead.

## Why this exists

Zig 0.16.0 rewrote `std.Io` and `std.process.Init` (the "Juicy Main" change). Most existing HTTP libraries still target 0.13–0.15 and won't compile. I needed something that:

1. Compiles on **Zig 0.16.0** today
2. Uses the **new `std.Io` interface** explicitly (not hidden behind wrappers)
3. Is small enough to read in one sitting and understand every allocation

This library is that. It's not meant to replace httpx.zig — it's a stepping stone.

## Versions

| Branch | Zig version | Status |
|--------|-------------|--------|
| `main` | 0.16.0 | ✅ current |

## Installation

```bash
zig fetch --save "git+https://github.com/HXM535/zig-http-client#main"
```

Then wire it into your `build.zig`:

```zig
const http = b.dependency("http_client", .{
    .target = target,
    .optimize = optimize,
});
exe.root_module.addImport("http_client", http.module("http_client"));
```

## Quick Start

### One-line fetch (convenience API)

```zig
const std = @import("std");
const http = @import("http_client");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    // GET request — one line
    var resp = try http.fetch.get(allocator, io, "http://93.184.216.34/");
    defer resp.deinit(allocator);

    std.log.info("status={d} body_len={d}", .{ resp.status, resp.body.len });

    // POST JSON — one line
    var post = try http.fetch.postJson(
        allocator,
        io,
        "http://54.243.123.107:80/post",
        "{\"name\":\"zig\"}",
    );
    defer post.deinit(allocator);
}
```

### Low-level API (full control)

```zig
const std = @import("std");
const http = @import("http_client");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    // Parse URL
    const url = try http.Url.parse("http://54.243.123.107:80/get");

    // Connect (IP address required; DNS not yet supported)
    var client = try http.Client.connect(io, url.host, url.port);
    defer client.close(io);

    // Build request
    var req = try http.Request.init(.GET, url.path);
    defer req.deinit(allocator);

    try req.headers.append(allocator, "Host", "httpbin.org");
    try req.headers.append(allocator, "User-Agent", "zig-http-client/0.1.0");

    // Send and parse
    var resp = try client.send(allocator, io, &req);
    defer resp.deinit(allocator);

    std.log.info("status={d}", .{resp.status});
    std.log.info("{s}", .{resp.body});
}
```

## Features

| Feature | Status | Notes |
|---------|--------|-------|
| HTTP/1.1 GET/POST/PUT/DELETE | ✅ | Full request/response cycle |
| URL parsing | ✅ | `http.Url.parse("http://host:port/path")` |
| JSON body helper | ✅ | `req.setBodyJson(allocator, json)` |
| Form body helper | ✅ | `req.setBodyForm(allocator, data)` |
| One-line fetch API | ✅ | `fetch.get`, `fetch.post`, `fetch.postJson` |
| Response header lookup | ✅ | Case-insensitive per RFC 7230 |
| Cross-compilation | ✅ | Windows/Linux/macOS/ARM64 |
| HTTPS/TLS | ❌ not planned | Use httpx.zig for TLS |
| DNS resolution | ❌ not planned | Pass IP addresses for now |
| Connection pooling | ❌ not planned | One connection per request |
| HTTP/2 | ❌ not planned | Way out of scope |
| Streaming bodies | ❌ not planned | Whole response buffered |
| Chunked encoding | ❌ not planned | HTTP/1.1 keep-it-simple |
| Cookie Jar | ❌ not planned | Not implemented |
| Automatic redirects | ❌ not planned | Manual 301/302 handling |

## Design

This library follows Zig 0.16.0's **Unmanaged** pattern:

- `Client` does not own an `Allocator` or `Io` — you pass them to every call
- `Request` and `Response` are plain structs with `init`/`deinit`
- Every allocation is explicit; no hidden globals
- Errors are precise `error` sets, not catch-all `anyerror`

If you prefer a "managed" style where the client owns its resources, see [dusty](https://github.com/dweiller/dusty).

## Cross-compilation

Works on any target Zig 0.16.0 supports, because it only uses `std.Io.net`:

```bash
zig build -Dtarget=x86_64-linux-gnu
zig build -Dtarget=aarch64-linux-gnu
zig build -Dtarget=x86_64-macos
```

## Tests

```bash
zig build test
```

## Alternatives

| Library | Client/Server | Size | Notes |
|---------|--------------|------|-------|
| [httpx.zig](https://github.com/muhammad-fiaz/httpx.zig) | Both | Large | HTTP/2/3, TLS, QUIC, connection pool — the full stack |
| [dusty](https://github.com/dweiller/dusty) | Both | Medium | Managed style, `std.process.Init` native, more features |
| [apple_pie](https://github.com/Luukdegram/apple_pie) | Server | Small | Nice design, but targets Zig 0.11–0.13 |
| `std.http.Client` | Client | Tiny | Built-in, but blocking and limited |

## License

MIT
