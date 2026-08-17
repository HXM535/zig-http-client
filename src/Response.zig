//! HTTP/1.1 response parser.
//!
//! Response parsing is streaming-friendly: the parser consumes
//! bytes from a reader until the header block is complete,
//! then returns the remaining body slice.

const Response = @This();

const std = @import("std");
const assert = std.debug.assert;
const Allocator = std.mem.Allocator;

pub const Status = u16;

status: Status,
headers: std.ArrayList([2][]const u8),
body: []const u8,

pub const ParseError = error{
    InvalidStatusLine,
    InvalidHeader,
    UnexpectedEof,
    OutOfMemory,
    InvalidCharacter,
    Overflow,
};

/// Parse an HTTP response from a raw byte slice.
/// This is a convenience wrapper for simple use cases.
/// For streaming responses, use `parseReader` instead.
///
/// Caller owns returned Response and must call `deinit`.
pub fn parse(allocator: Allocator, raw: []const u8) ParseError!Response {
    // Find end of header block
    const header_end = std.mem.indexOf(u8, raw, "\r\n\r\n") orelse
        return error.UnexpectedEof;

    const header_block = raw[0..header_end];
    const body = raw[header_end + 4 ..];

    // Parse status line
    var line_iter = std.mem.splitSequence(u8, header_block, "\r\n");
    const status_line = line_iter.next() orelse return error.InvalidStatusLine;

    // HTTP/1.1 200 OK
    var part_iter = std.mem.splitScalar(u8, status_line, ' ');
    const version = part_iter.next() orelse return error.InvalidStatusLine;
    _ = version;

    const code_str = part_iter.next() orelse return error.InvalidStatusLine;
    const status = std.fmt.parseInt(Status, code_str, 10) catch return error.InvalidCharacter;

    // Parse headers
    var headers = try std.ArrayList([2][]const u8).initCapacity(allocator, 8);
    errdefer headers.deinit(allocator);

    while (line_iter.next()) |line| {
        const colon = std.mem.indexOf(u8, line, ": ") orelse continue;
        const name = std.mem.trim(u8, line[0..colon], " ");
        const value = std.mem.trim(u8, line[colon + 2 ..], " ");

        const name_copy = try allocator.dupe(u8, name);
        errdefer allocator.free(name_copy);
        const value_copy = try allocator.dupe(u8, value);
        errdefer allocator.free(value_copy);

        try headers.append(allocator, .{ name_copy, value_copy });
    }

    const body_copy = try allocator.dupe(u8, body);

    return .{
        .status = status,
        .headers = headers,
        .body = body_copy,
    };
}

/// Release all owned memory.
pub fn deinit(self: *Response, allocator: Allocator) void {
    for (self.headers.items) |h| {
        allocator.free(h[0]);
        allocator.free(h[1]);
    }
    self.headers.deinit(allocator);
    allocator.free(self.body);
    self.* = undefined;
}

/// Find the first header with the given name (case-insensitive).
pub fn getHeader(self: Response, name: []const u8) ?[]const u8 {
    for (self.headers.items) |h| {
        if (std.ascii.eqlIgnoreCase(h[0], name)) {
            return h[1];
        }
    }
    return null;
}

// ============================================================================
// Tests
// ============================================================================

test "Response parse basic" {
    const allocator = std.testing.allocator;
    const raw =
        "HTTP/1.1 200 OK\r\n" ++
        "Content-Type: text/html\r\n" ++
        "\r\n" ++
        "<h1>Hello</h1>";

    var resp = try Response.parse(allocator, raw);
    defer resp.deinit(allocator);

    try std.testing.expectEqual(@as(u16, 200), resp.status);
    try std.testing.expectEqualStrings("text/html", resp.getHeader("Content-Type").?);
    try std.testing.expectEqualStrings("<h1>Hello</h1>", resp.body);
}
