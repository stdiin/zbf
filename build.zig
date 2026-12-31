const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.graph.host;
    const test_step = b.step("test", "Run tests");
    const optimize = b.standardOptimizeOption(.{
        .preferred_optimize_mode = .fast,
    });

    const tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
        }),
    });

    const run_tests = b.addRunArtifact(tests);
    test_step.dependOn(&run_tests.step);

    const exe = b.addExecutable(.{
        .name = "zbf",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });

    b.installArtifact(exe);
}
