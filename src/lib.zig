//! zig-http-client
//!
//! A minimal HTTP/1.1 client library for Zig 0.16.0.
//!
//! Design philosophy:
//! - Unmanaged: the client does not own an Allocator.
//! - Explicit I/O: all network operations require an `Io` instance.
//! - Zero-copy where possible: headers and body slices borrow memory.

const std = @import("std");

pub const Client = @import("Client.zig");
pub const Request = @import("Request.zig");
pub const Response = @import("Response.zig");
pub const Headers = @import("Headers.zig");
pub const Url = @import("Url.zig");
pub const fetch = @import("fetch.zig");

// Re-export commonly-used types for convenience.
pub const Method = Request.Method;
pub const Status = Response.Status;
