# PiZilla

A bare metal OS kernel for the Raspberry Pi 3B, written in Zig.

![Demo](./assets/demo.png)

## Requirements

- [Zig](https://ziglang.org/) 0.17.1+
- [QEMU](https://www.qemu.org/) with `qemu-system-aarch64`
- [LLDB](https://lldb.llvm.org/) (optional, only for debugging)

## Getting Started

Clone the repository:
```bash
git clone https://github.com/vedjain773/pi-zilla.git
cd pi-zilla
```

Build and run the kernel in QEMU with a display window:
```bash
zig build qemu-d
```

Select a sample with the `-Dsample` flag (see [Samples](#samples)):
```bash
zig build qemu-d -Dsample=pong_clock
```

## Build Steps

| Step | Description |
|------|-------------|
| `install` (default) | Copy build artifacts to the prefix path |
| `uninstall` | Remove build artifacts from the prefix path |
| `qemu-d` | Run the kernel in QEMU with a display |
| `qemu-nd` | Run the kernel in QEMU without a display (serial output in the terminal) |
| `qemu-dbg` | Run the kernel in QEMU without a display, with a GDB remote server on port 1234 |

Run `zig build -h` to see this list along with all available options.

### Debugging

Start the kernel with the GDB server:
```bash
zig build qemu-dbg -Dsample=<sample path>
```

Then, in another terminal, attach GDB:
```bash
lldb zig-out/bin/kernel8.elf
(lldb) gdb-remote localhost:1234
```

## Features

At its core, PiZilla runs a preemptive round-robin scheduler with full context switching, driven by an interrupt-based timer and IRQ handling, so multiple tasks actually share the CPU rather than running cooperatively.

For I/O, it talks to the VideoCore GPU through the mailbox interface and drives a framebuffer capable of pixel, line, and bitmap font rendering. Serial input and output are handled by both the Mini UART and PL011 UART drivers, including keyboard input.

Beyond the core kernel, PiZilla includes a set of synchronization primitives (spinlocks, mutexes, semaphores, and wait queues) and a kernel heap allocator.

## Samples

The kernel uses samples as entry points, each one showcasing a specific set of features. Select which sample to run at build time with the `-Dsample` flag:

```sh
zig build qemu-nd -Dsample=<sample path>
```

Samples live in `samples/` and are grouped by what they demonstrate:

```
samples
├── apps
│   ├── clock.zig
│   └── pong.zig
├── kernel
│   ├── context_switch.zig
│   └── sheap.zig
├── pong_clock.zig
└── sync
    ├── dining.zig
    ├── pro_cons.zig
    ├── sema.zig
    ├── smutex.zig
    ├── spinlock.zig
    └── wait_queue.zig
```

### `apps/`
Standalone programs that exercise the framebuffer, timer, and input drivers.
- **`clock`**: a live tick counter rendered on screen
- **`pong`**: a playable Pong game

### `kernel/`
Demonstrations of core kernel internals.
- **`context_switch`**: a simple context switch demonstration
- **`sheap`**: exercises the kernel heap allocator

### `sync/`
Examples of the synchronization primitives, each built on top of the preemptive scheduler.
- **`spinlock`**: two tasks increment a shared counter using a spinlock
- **`smutex`**: two tasks increment a shared counter using a mutex
- **`sema`**: task coordination using semaphores
- **`wait_queue`**: two tasks block on a wait queue and are woken by a third task after a set number of ticks
- **`pro_cons`**: the classic producer-consumer problem
- **`dining`**: the dining philosophers problem, solved with the primitives above

### `pong_clock`
A combined sample that runs the Pong game and the live tick counter as two concurrent preemptive tasks, showing the scheduler and framebuffer working together.

## Acknowledgements

- [raspberry-pi-os](https://github.com/s-matyukevich/raspberry-pi-os)
- [NovaPi](https://github.com/moxybaba/NovaPi)
