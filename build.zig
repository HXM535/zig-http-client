const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Library module exported to downstream consumers.
    _ = b.addModule("http_client", .{
        .root_source_file = b.path("src/lib.zig"),
    });

    // Example executable demonstrating library usage.
    const exe = b.addExecutable(.{
        .name = "http_example",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/example.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });

    const http_mod = b.addModule("http_client", .{
        .root_source_file = b.path("src/lib.zig"),
    });
    exe.root_module.addImport("http_client", http_mod);

    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());

    const run_step = b.step("run", "Run the HTTP example");
    run_step.dependOn(&run_cmd.step);
}
