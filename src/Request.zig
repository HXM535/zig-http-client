//! HTTP/1.1 request representation.
//!
//! Request is unmanaged; mutating operations require an Allocator.

const Request = @This();

const std = @import("std");
const Allocator = std.mem.Allocator;
const Headers = @import("Headers.zig");

pub const Method = enum {
    GET,
    HEAD,
    POST,
    PUT,
    DELETE,
    PATCH,
    OPTIONS,

    pub fn string(self: Method) []const u8 {
        return switch (self) {
            .GET     => "GET",
            .HEAD    => "HEAD",
            .POST    => "POST",
            .PUT     => "PUT",
            .DELETE  => "DELETE",
            .PATCH   => "PATCH",
            .OPTIONS => "OPTIONS",
        };
    }
};

method: Method,
path: []const u8,
headers: Headers,
body: []const u8,

pub const InitError = error{OutOfMemory};

/// Initialize a request with the given method and path.
/// Headers start empty; use `headers.append` to add fields.
pub fn init(method: Method, path: []const u8) InitError!Request {
    return .{
        .method = method,
        .path = path,
        .headers = try Headers.init(std.heap.page_allocator),
        .body = "",
    };
}

/// Release request resources. Must be called with the same
/// Allocator used for header mutations.
pub fn deinit(self: *Request, allocator: Allocator) void {
    self.headers.deinit(allocator);
    self.* = undefined;
}

/// Set the request body. The slice is borrowed, not copied.
/// Does not set Content-Type; call `setBodyJson` or `setBodyForm`
/// for automatic type headers.
pub fn setBody(self: *Request, body: []const u8) void {
    self.body = body;
}

/// Set a JSON body and automatically add `Content-Type: application/json`.
pub fn setBodyJson(self: *Request, allocator: Allocator, body: []const u8) Allocator.Error!void {
    self.body = body;
    try self.headers.append(allocator, "Content-Type", "application/json");
}

/// Set a form body and automatically add `Content-Type: application/x-www-form-urlencoded`.
pub fn setBodyForm(self: *Request, allocator: Allocator, body: []const u8) Allocator.Error!void {
    self.body = body;
    try self.headers.append(allocator, "Content-Type", "application/x-www-form-urlencoded");
}

/// Serialize the complete request into an owned byte slice.
/// Caller must free returned memory with `allocator.free`.
pub fn serialize(
    self: Request,
    allocator: Allocator,
) Allocator.Error![]u8 {
    var buf = std.ArrayList(u8).empty;
    defer buf.deinit(allocator);

    // Request line
    try buf.print(allocator, "{s} {s} HTTP/1.1\r\n", .{
        self.method.string(),
        self.path,
    });

    // Headers
    const header_block = try self.headers.serialize(allocator);
    defer allocator.free(header_block);
    try buf.appendSlice(allocator, header_block);

    // Content-Length if body present
    if (self.body.len > 0) {
        try buf.print(allocator, "Content-Length: {d}\r\n", .{self.body.len});
    }

    try buf.appendSlice(allocator, "\r\n");

    // Body
    if (self.body.len > 0) {
        try buf.appendSlice(allocator, self.body);
    }

    return buf.toOwnedSlice(allocator);
}
