//! HTTP/1.1 client connection.
//!
//! Client is unmanaged: it does not own an Allocator.
//! Network I/O requires an explicit `Io` instance.

const Client = @This();

const std = @import("std");
const Allocator = std.mem.Allocator;
const Request = @import("Request.zig");
const Response = @import("Response.zig");

stream: std.Io.net.Stream,
host: []const u8,

pub const ConnectError = error{
    ConnectionRefused,
    NetworkUnreachable,
    HostNotFound,
    ParseFailed,
    UnresolvedScope,
    OutOfMemory,
} || std.Io.net.IpAddress.ConnectError;

pub const SendError = error{
    BrokenPipe,
    ConnectionResetByPeer,
    OutOfMemory,
    InvalidResponse,
    UnexpectedEof,
    EndOfStream,
    WriteFailed,
    ReadFailed,
    InvalidStatusLine,
    InvalidHeader,
    InvalidCharacter,
    Overflow,
};

/// Establish a TCP connection to `host` on `port`.
///
/// `host` must be an IPv4 address string (e.g. "127.0.0.1").
/// DNS resolution is not yet implemented.
pub fn connect(
    io: std.Io,
    host: []const u8,
    port: u16,
) ConnectError!Client {
    const addr = try std.Io.net.IpAddress.parse(host, port);
    const stream = try addr.connect(io, .{ .mode = .stream });

    return .{
        .stream = stream,
        .host = host,
    };
}

/// Close the underlying TCP connection.
pub fn close(self: *Client, io: std.Io) void {
    self.stream.close(io);
    self.* = undefined;
}

/// Send an HTTP request and wait for the complete response.
/// Blocking, synchronous operation.
pub fn send(
    self: *Client,
    allocator: Allocator,
    io: std.Io,
    request: *Request,
) SendError!Response {
    // Ensure Host header is present
    if (request.headers.get("Host") == null) {
        try request.headers.append(allocator, "Host", self.host);
    }

    // Serialize and send
    const raw_request = try request.serialize(allocator);
    defer allocator.free(raw_request);

    {
        var buf: [4096]u8 = undefined;
        var w = self.stream.writer(io, &buf);
        try w.interface.writeAll(raw_request);
        try w.interface.flush();
    }

    // Read response
    var response_buf = std.ArrayList(u8).empty;
    defer response_buf.deinit(allocator);

    {
        var buf: [4096]u8 = undefined;
        var r = self.stream.reader(io, &buf);

        while (true) {
            const n = r.interface.readSliceShort(&buf) catch return error.ReadFailed;
            if (n == 0) break;
            try response_buf.appendSlice(allocator, buf[0..n]);
        }
    }

    return Response.parse(allocator, response_buf.items) catch |err| switch (err) {
        error.InvalidStatusLine => return error.InvalidStatusLine,
        error.InvalidHeader => return error.InvalidHeader,
        error.UnexpectedEof => return error.UnexpectedEof,
        error.OutOfMemory => return error.OutOfMemory,
        error.InvalidCharacter => return error.InvalidCharacter,
        error.Overflow => return error.Overflow,
    };
}
