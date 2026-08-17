//! High-level convenience API for simple HTTP requests.
//!
//! For complex use cases (custom headers, streaming, connection reuse),
//! use `Client` directly.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Client = @import("Client.zig");
const Request = @import("Request.zig");
const Response = @import("Response.zig");
const Url = @import("Url.zig");

pub const FetchError = error{
    MissingScheme,
    InvalidPort,
    InvalidCharacter,
    Overflow,
    ConnectionRefused,
    NetworkUnreachable,
    HostNotFound,
    ParseFailed,
    UnresolvedScope,
    OutOfMemory,
    BrokenPipe,
    ConnectionResetByPeer,
    InvalidResponse,
    UnexpectedEof,
    EndOfStream,
    WriteFailed,
    ReadFailed,
    InvalidStatusLine,
    InvalidHeader,
} || Client.ConnectError || Client.SendError;

/// Perform a simple GET request to a URL string.
///
/// `url_str` must be a full URL: `http://host:port/path`
/// The returned `Response` must be freed with `resp.deinit(allocator)`.
///
/// This function creates a new TCP connection for every call.
/// For connection reuse, use `Client` directly.
pub fn get(
    allocator: Allocator,
    io: std.Io,
    url_str: []const u8,
) FetchError!Response {
    const url = try Url.parse(url_str);

    var client = try Client.connect(io, url.host, url.port);
    defer client.close(io);

    var req = try Request.init(.GET, url.path);
    defer req.deinit(allocator);

    try req.headers.append(allocator, "Host", url.host);
    try req.headers.append(allocator, "User-Agent", "zig-http-client/0.1.0");
    try req.headers.append(allocator, "Accept", "*/*");
    try req.headers.append(allocator, "Connection", "close");

    return try client.send(allocator, io, &req);
}

/// Perform a simple POST request with a plain text body.
///
/// `content_type` is the full MIME type, e.g. "application/json".
pub fn post(
    allocator: Allocator,
    io: std.Io,
    url_str: []const u8,
    content_type: []const u8,
    body: []const u8,
) FetchError!Response {
    const url = try Url.parse(url_str);

    var client = try Client.connect(io, url.host, url.port);
    defer client.close(io);

    var req = try Request.init(.POST, url.path);
    defer req.deinit(allocator);

    try req.headers.append(allocator, "Host", url.host);
    try req.headers.append(allocator, "User-Agent", "zig-http-client/0.1.0");
    try req.headers.append(allocator, "Accept", "*/*");
    try req.headers.append(allocator, "Content-Type", content_type);
    try req.headers.append(allocator, "Connection", "close");
    req.setBody(body);

    return try client.send(allocator, io, &req);
}

/// Perform a simple POST request with a JSON body.
/// Automatically sets `Content-Type: application/json`.
pub fn postJson(
    allocator: Allocator,
    io: std.Io,
    url_str: []const u8,
    json_body: []const u8,
) FetchError!Response {
    return post(allocator, io, url_str, "application/json", json_body);
}
