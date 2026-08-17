//! HTTP header storage.
//!
//! Headers are stored as an ArrayList of key-value pairs.
//! Lookups are O(n); for a production-grade client, consider
//! switching to a hash map or sorted slice.

const Headers = @This();

const std = @import("std");
const assert = std.debug.assert;
const Allocator = std.mem.Allocator;
const ArrayList = std.ArrayList;

pub const Entry = struct {
    name: []const u8,
    value: []const u8,
};

/// Unmanaged header list. The caller must provide an Allocator
/// for every mutating operation.
items: ArrayList(Entry),

pub const InitError = error{OutOfMemory};

/// Initialize an empty header list. The caller must later call
/// `deinit` with the same Allocator.
pub fn init(allocator: Allocator) InitError!Headers {
    return .{
        .items = try ArrayList(Entry).initCapacity(allocator, 8),
    };
}

/// Release all header memory.
pub fn deinit(self: *Headers, allocator: Allocator) void {
    self.items.deinit(allocator);
    self.* = undefined;
}

/// Append a header. Both `name` and `value` are borrowed; the
/// caller must ensure they outlive the Headers instance.
pub fn append(
    self: *Headers,
    allocator: Allocator,
    name: []const u8,
    value: []const u8,
) Allocator.Error!void {
    try self.items.append(allocator, .{ .name = name, .value = value });
}

/// Find the first header with the given name. Comparison is
/// case-insensitive per RFC 7230.
pub fn get(self: Headers, name: []const u8) ?[]const u8 {
    for (self.items.items) |entry| {
        if (std.ascii.eqlIgnoreCase(entry.name, name)) {
            return entry.value;
        }
    }
    return null;
}

/// Serialize headers into an HTTP/1.1 header block.
/// Caller owns returned memory.
pub fn serialize(
    self: Headers,
    allocator: Allocator,
) Allocator.Error![]u8 {
    var buf = ArrayList(u8).empty;
    defer buf.deinit(allocator);

    for (self.items.items) |entry| {
        try buf.print(allocator, "{s}: {s}\r\n", .{ entry.name, entry.value });
    }

    return buf.toOwnedSlice(allocator);
}

// ============================================================================
// Tests
// ============================================================================

test "Headers append and get" {
    const allocator = std.testing.allocator;
    var h = try Headers.init(allocator);
    defer h.deinit(allocator);

    try h.append(allocator, "Host", "example.com");
    try h.append(allocator, "Content-Type", "application/json");

    try std.testing.expectEqualStrings("example.com", h.get("Host").?);
    try std.testing.expectEqualStrings("application/json", h.get("content-type").?);
    try std.testing.expect(h.get("Missing") == null);
}
