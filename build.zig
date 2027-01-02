const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const test_step = b.step("test", "Run tests");
    const bench_step = b.step("bench", "Run a benchmark");
    const run_step = b.step("run", "Run the executable");

    const root_source_file = b.path("src/main.zig");
    const exe_name = "zbf";

    // tests
    const tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = root_source_file,
            .target = b.graph.host,
            .optimize = .debug,
        }),
    });

    const run_tests = b.addRunArtifact(tests);
    test_step.dependOn(&run_tests.step);

    // benchmark
    const run_bench = b.addSystemCommand(&.{ "hyperfine", "--warmup", "2", "--min-runs", "10" });
    const optimized_exe = b.addExecutable(.{
        .name = exe_name,
        .root_module = b.createModule(.{
            .root_source_file = root_source_file,
            .target = b.graph.host,
            .optimize = .fast,
        }),
    });
    run_bench.addArtifactArg2(optimized_exe, .{ .suffix = " examples/mandelbrot.bf" });
    bench_step.dependOn(&run_bench.step);

    // executable
    const exe = b.addExecutable(.{
        .name = exe_name,
        .root_module = b.createModule(.{
            .root_source_file = root_source_file,
            .target = target,
            .optimize = optimize,
        }),
    });

    // run executable
    const run_exe = b.addRunArtifact(exe);
    run_exe.addPassthruArgs();
    run_step.dependOn(&run_exe.step);

    b.installArtifact(exe);
}
