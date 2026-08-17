//! Example: HTTP requests with error handling
//!
//! Run with: zig build run
//!
//! Note: This library currently requires IP addresses for connections.
//! DNS resolution is not yet implemented.

const std = @import("std");
const http = @import("http_client");

fn printResponse(resp: *const http.Response) void {
    std.log.info("Status: {d}", .{resp.status});
    std.log.info("Content-Type: {s}", .{resp.getHeader("Content-Type") orelse "unknown"});
    std.log.info("Body length: {d} bytes", .{resp.body.len});
    const preview_len = @min(resp.body.len, 256);
    if (preview_len > 0) {
        std.log.info("Body preview:\n{s}", .{resp.body[0..preview_len]});
    }
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    std.log.info("Zig HTTP Client Example", .{});

    // --- Example 1: GET httpbin.org (IP: 54.243.123.107) ---
    std.log.info("\n=== GET http://httpbin.org/get ===", .{});
    std.log.info("(httpbin.org returns 301 because it forces HTTPS)", .{});

    var resp = http.fetch.get(allocator, io, "http://54.243.123.107:80/get") catch |err| {
        std.log.err("GET failed: {s}", .{@errorName(err)});
        return;
    };
    defer resp.deinit(allocator);
    printResponse(&resp);

    // --- Example 2: POST JSON to httpbin.org ---
    std.log.info("\n=== POST JSON http://httpbin.org/post ===", .{});

    var post_resp = http.fetch.postJson(
        allocator,
        io,
        "http://54.243.123.107:80/post",
        "{\"name\":\"zig\",\"version\":\"0.16.0\"}",
    ) catch |err| {
        std.log.err("POST failed: {s}", .{@errorName(err)});
        return;
    };
    defer post_resp.deinit(allocator);
    printResponse(&post_resp);

    // --- Example 3: GET example.com (may fail due to no HTTP on 80) ---
    std.log.info("\n=== GET http://example.com/ (93.184.216.34) ===", .{});
    std.log.info("(This may fail if example.com blocks HTTP or IP changed)", .{});

    var ex_resp = http.fetch.get(allocator, io, "http://93.184.216.34/") catch |err| {
        std.log.err("GET example.com failed: {s}", .{@errorName(err)});
        std.log.info("This is expected if example.com does not serve HTTP on port 80.", .{});
        return;
    };
    defer ex_resp.deinit(allocator);
    printResponse(&ex_resp);
}
