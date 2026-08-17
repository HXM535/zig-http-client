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
zig fetch --save "git+https://github.com/你的用户名/zig-http-client#main"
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

```zig
const std = @import("std");
const http = @import("http_client");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    // Connect to a plain HTTP server (IP address, no DNS yet)
    var client = try http.Client.connect(io, "54.243.123.107", 80);
    defer client.close(io);

    // Build a GET request
    var req = try http.Request.init(.GET, "/get");
    defer req.deinit(allocator);

    try req.headers.append(allocator, "Host", "httpbin.org");
    try req.headers.append(allocator, "User-Agent", "zig-http-client/0.1.0");

    // Send and parse the response
    var resp = try client.send(allocator, io, &req);
    defer resp.deinit(allocator);

    std.log.info("status={d} body_len={d}", .{ resp.status, resp.body.len });
    std.log.info("{s}", .{resp.body});
}
```

## Design

This library follows Zig 0.16.0's **Unmanaged** pattern:

- `Client` does not own an `Allocator` or `Io` — you pass them to every call
- `Request` and `Response` are plain structs with `init`/`deinit`
- Every allocation is explicit; no hidden globals
- Errors are precise `error` sets, not catch-all `anyerror`

If you prefer a "managed" style where the client owns its resources, see [dusty](https://github.com/dweiller/dusty).

## What's missing (intentionally)

| Feature | Status | Reason |
|---------|--------|--------|
| HTTPS/TLS | ❌ not planned | Use httpx.zig for TLS |
| DNS resolution | ❌ not planned | Pass IP addresses for now |
| Connection pooling | ❌ not planned | One connection per client |
| HTTP/2 | ❌ not planned | Way out of scope |
| Streaming bodies | ❌ not planned | Whole response is buffered |
| Chunked encoding | ❌ not planned | HTTP/1.1 keep-it-simple |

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
