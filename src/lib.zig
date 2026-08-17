//! zig-http-client
//!
//! A cross-platform HTTP/1.1 client library for Zig 0.16.0.
//!
//! Design philosophy:
//! - Unmanaged: the client does not own an Allocator.
//! - Explicit I/O: all network operations require an `Io` instance.
//! - Zero-copy where possible: headers and body slices borrow memory.
//!
//! Example:
//! ```zig
//! const http = @import("http_client");
//!
//! pub fn main(init: std.process.Init) !void {
//!     const allocator = init.gpa;
//!     const io = init.io;
//!
//!     var client = try http.Client.connect(io, allocator, "httpbin.org", 80);
//!     defer client.close(io);
//!
//!     var req = try http.Request.init(.GET, "/get");
//!     try req.headers.append(allocator, "Host", "httpbin.org");
//!     try req.headers.append(allocator, "User-Agent", "zig-http-client/0.1.0");
//!
//!     var resp = try client.send(allocator, io, req);
//!     defer resp.deinit(allocator);
//!
//!     std.log.info("status={d} body_len={d}", .{ resp.status, resp.body.len });
//! }
//! ```

const std = @import("std");

pub const Client = @import("Client.zig");
pub const Request = @import("Request.zig");
pub const Response = @import("Response.zig");
pub const Headers = @import("Headers.zig");

// Re-export commonly-used types for convenience.
pub const Method = Request.Method;
pub const Status = Response.Status;
