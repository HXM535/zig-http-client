//! Example: fetch http://httpbin.org/get
//!
//! Run with: zig build run

const std = @import("std");
const http = @import("http_client");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    std.log.info("Zig HTTP Client Example", .{});

    // httpbin.org IP (update if DNS changes)
    const host = "54.243.123.107";
    const port: u16 = 80;

    std.log.info("Connecting to {s}:{d}...", .{ host, port });

    var client = try http.Client.connect(io, host, port);
    defer client.close(io);

    std.log.info("TCP connected", .{});

    // Build GET request
    var req = try http.Request.init(.GET, "/get");
    defer req.deinit(allocator);

    try req.headers.append(allocator, "Host", "httpbin.org");
    try req.headers.append(allocator, "User-Agent", "zig-http-client/0.1.0");
    try req.headers.append(allocator, "Accept", "application/json");
    try req.headers.append(allocator, "Connection", "close");  // ← 关键：让服务器发完就断

    // Send and receive
    var resp = try client.send(allocator, io, &req);
    defer resp.deinit(allocator);

    std.log.info("Status: {d}", .{resp.status});
    std.log.info("Content-Type: {s}", .{resp.getHeader("Content-Type") orelse "unknown"});
    std.log.info("Body length: {d} bytes", .{resp.body.len});

    const preview_len = @min(resp.body.len, 512);
    std.log.info("Body preview:\n{s}", .{resp.body[0..preview_len]});
}
