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

Build and run the pong_clock sample:
```bash
zig build qemu -Dsample=pong_clock -Ddisplay=gtk
```

## Build Steps

| Step      | Description                                 |
|-----------|---------------------------------------------|
| install   | Copy build artifacts to the prefix path     |
| uninstall | Remove build artifacts from the prefix path |
| qemu      | Emulate the kernel in QEMU                  |

### Build options
Run `zig build -h` to see this list along with all available options.

|   Option  | Description                |         Supported Values        | Default |
|:---------:|----------------------------|:-------------------------------:|:-------:|
| -Dsample  | Sample to be run           | Sample path without .zig suffix | -       |
| -Duart    | UART to attach to terminal | mini, full                      | full    |
| -Ddisplay | Display backend            | none, gtk, sdl                  | none    |
| -Ddebug   | Run in debug mode          | true, false                     | false   |

### Debugging

Start the kernel with the GDB server:
```bash
zig build qemu -Dsample=<sample path> -Ddebug=true
```

Then, in another terminal, attach GDB:
```bash
lldb zig-out/bin/kernel8.elf
(lldb) gdb-remote localhost:1234
```

## Features

At its core, PiZilla runs a preemptive round-robin scheduler with full context switching, driven by an interrupt-based timer and IRQ handling, so multiple tasks actually share the CPU rather than running cooperatively.

For I/O, it talks to the VideoCore GPU through the mailbox interface and drives a framebuffer capable of pixel, line, and bitmap font rendering. Serial input and output are handled by both the Mini UART and PL011 UART drivers, including keyboard input. Along with this, the kernel also supports primitive drivers for the SPI and I2C protocols.

Beyond the core kernel, PiZilla includes a set of synchronization primitives (spinlocks, mutexes, semaphores, and wait queues) and a kernel heap allocator.

## Samples

The kernel uses samples as entry points, each one showcasing a specific set of features. Select which sample to run at build time with the `-Dsample` flag:

```sh
zig build qemu -Dsample=<sample path>
```

Samples live in `samples/` and are grouped by what they demonstrate:

```
samples
├── apps
│   ├── clock.zig
│   ├── pong_clock.zig
│   └── pong.zig
├── drivers
│   ├── mailbox.zig
│   ├── mini.zig
│   └── pl011.zig
├── kernel
│   ├── context_switch.zig
│   ├── sheap.zig
│   └── spanic.zig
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
- **`pong_clock`**: A combined sample that runs the Pong game and the live tick counter as two concurrent preemptive tasks, showing the scheduler and framebuffer working together.

### `drivers/`
Examples demonstrating the use of kernel drivers.
- **`mailbox`**: a demo of the mailbox driver which retrieves information about the board
- **`mini`**: a demo of the mini uart driver
- **`pl011`**: a demo of the pl011 (full) uart driver 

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

## Acknowledgements

- [raspberry-pi-os](https://github.com/s-matyukevich/raspberry-pi-os)
- [NovaPi](https://github.com/moxybaba/NovaPi)
