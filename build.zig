const std = @import("std");

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{}); 

    const target = b.resolveTargetQuery(.{
        .cpu_arch = .aarch64,
        .os_tag = .freestanding,
        .abi = .none,
        .cpu_features_sub = std.Target.aarch64.featureSet(&.{ .neon, .fp_armv8 }),
    });
    
    const lib_mod = b.addModule("lib", .{
        .root_source_file = b.path("lib/root.zig"),
        .target = target
    });

    const mm_mod = b.addModule("mm", .{
        .root_source_file = b.path("mm/root.zig"),
        .target = target
    });

    const irq_mod = b.addModule("irq", .{
        .root_source_file = b.path("irq/root.zig"),
        .target = target
    }); 

    const boot_mod = b.addModule("boot", .{
        .root_source_file = b.path("boot/root.zig"),
        .target = target
    });

    const drivers_mod = b.addModule("drivers", .{
        .root_source_file = b.path("drivers/root.zig"),
        .target = target
    });

    const sync_mod = b.addModule("sync", .{
        .root_source_file = b.path("sync/root.zig"),
        .target = target
    });

    const sched_mod = b.addModule("sched", .{
        .root_source_file = b.path("sched/root.zig"),
        .target = target
    });

    lib_mod.addImport("drivers", drivers_mod);
    
    mm_mod.addImport("drivers", drivers_mod);

    irq_mod.addImport("drivers", drivers_mod);
    irq_mod.addImport("sched", sched_mod);
    irq_mod.addImport("lib", lib_mod);
        
    drivers_mod.addImport("lib", lib_mod);

    sync_mod.addImport("irq", irq_mod);
    sync_mod.addImport("sched", sched_mod);

    sched_mod.addImport("boot", boot_mod);
    sched_mod.addImport("irq", irq_mod);
    sched_mod.addImport("mm", mm_mod);

    const sample = b.option(
        []const u8,
        "sample",
        "Sample to run (e.g. pong_clock, spinlock)",
    ) orelse "context_switch";

    const uart = enum {
        mini,
        full,
    };

    const display = enum {
        none,
        gtk,
        sdl,
    };

    const uart_type = b.option(
        uart,
        "uart",
        "UART to attach to the terminal under QEMU",
    ) orelse uart.mini;

    const display_type = b.option(
        display,
        "display",
        "QEMU display backend"
    ) orelse display.none;

    const debug = b.option(
        bool,
        "debug",
        "Start QEMU paused and wait for a GDB connection on port 1234",
    ) orelse false;

    const sample_path = b.fmt("samples/{s}.zig", .{sample});

    const kernel = b.addExecutable(.{
        .name = "kernel8.elf",
        .root_module = b.createModule(.{
            .root_source_file = b.path(sample_path),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "boot", .module = boot_mod },
                .{ .name = "irq", .module = irq_mod },
                .{ .name = "drivers", .module = drivers_mod },
                .{ .name = "sched", .module = sched_mod },
                .{ .name = "lib", .module = lib_mod },
                .{ .name = "sync", .module = sync_mod },
                .{ .name = "mm", .module = mm_mod },
            },
        }),
    }); 

    kernel.setLinkerScript(b.path("linker.ld"));
    kernel.root_module.strip = false;
    kernel.pie = false;

    kernel.root_module.addIncludePath(b.path("."));

    kernel.root_module.addCSourceFiles(.{
        .files = &[_][]const u8{
            "./asm/boot.S",
            "./asm/mm.S",
            "./asm/entry.S",
            "./asm/irq.S",
            "./asm/schedule.S",
            "./asm/atomic.S"
        },
        .flags = &[_][]const u8{ "-x", "assembler-with-cpp" },
    });

    b.installArtifact(kernel);
    const elf = kernel.getEmittedBin();

    const qemu = b.addSystemCommand(&.{
        "qemu-system-aarch64",
        "-M", "raspi3b", 
    });

    if (uart_type == uart.mini) {
        qemu.addArgs(&.{
            "-serial", "null",
        });
    }

    const disp_str: []const u8 = switch (display_type) {
        display.none => "none",
        display.gtk => "gtk",
        display.sdl => "sdl",
    };

    qemu.addArgs(&.{
        "-serial", "stdio",
        "-display", disp_str,
    });

    if (debug) {
        qemu.addArgs(&.{
            "-S", "-s",
        });
    }

    qemu.addArg("-kernel");
    qemu.addFileArg(elf);
    qemu.step.dependOn(&kernel.step);

    const qemu_step = b.step(
        "qemu",
        "Emulate the kernel in QEMU",
    );

    qemu_step.dependOn(&qemu.step);
}
