//! Simple URL parser for HTTP/HTTPS addresses.
//!
//! Supports: `http://host:port/path` and `http://host/path`
//! Does NOT support: userinfo, query encoding, fragments, IPv6 brackets.

const Url = @This();

const std = @import("std");

scheme: []const u8,
host: []const u8,
port: u16,
path: []const u8,

pub const ParseError = error{
    MissingScheme,
    InvalidPort,
    InvalidCharacter,
    Overflow,
};

/// Parse a URL string into its components.
/// The returned slices borrow from `url_str`.
pub fn parse(url_str: []const u8) ParseError!Url {
    // Find scheme (e.g. "http://")
    const scheme_sep = std.mem.indexOf(u8, url_str, "://") orelse return error.MissingScheme;
    const scheme = url_str[0..scheme_sep];

    const after_scheme = url_str[scheme_sep + 3 ..];

    // Find path start
    const path_start = std.mem.indexOf(u8, after_scheme, "/") orelse after_scheme.len;
    const host_port = after_scheme[0..path_start];
    const path = if (path_start < after_scheme.len) after_scheme[path_start..] else "/";

    // Split host and port
    var host: []const u8 = undefined;
    var port: u16 = undefined;

    if (std.mem.indexOf(u8, host_port, ":")) |colon| {
        host = host_port[0..colon];
        port = try std.fmt.parseInt(u16, host_port[colon + 1 ..], 10);
    } else {
        host = host_port;
        port = if (std.mem.eql(u8, scheme, "https")) 443 else 80;
    }

    return .{
        .scheme = scheme,
        .host = host,
        .port = port,
        .path = path,
    };
}

// ============================================================================
// Tests
// ============================================================================

test "Url parse basic" {
    const url = try Url.parse("http://example.com:8080/api/v1");
    try std.testing.expectEqualStrings("http", url.scheme);
    try std.testing.expectEqualStrings("example.com", url.host);
    try std.testing.expectEqual(@as(u16, 8080), url.port);
    try std.testing.expectEqualStrings("/api/v1", url.path);
}

test "Url parse default port and path" {
    const url = try Url.parse("http://example.com");
    try std.testing.expectEqualStrings("example.com", url.host);
    try std.testing.expectEqual(@as(u16, 80), url.port);
    try std.testing.expectEqualStrings("/", url.path);
}

test "Url parse https default port" {
    const url = try Url.parse("https://example.com/secure");
    try std.testing.expectEqual(@as(u16, 443), url.port);
    try std.testing.expectEqualStrings("/secure", url.path);
}
