const mm = @import("mm.zig");

const HeapChunk = struct {
    start: usize,
    size: usize,
    free: bool,
    next: ?*HeapChunk,
};

var heap: HeapChunk = undefined;

pub fn init() void {
    const addr = mm.allocPage();
    heap.start = addr;

    //One page is 4MiB wide
    heap.size = 1 << 22; 
    heap.next = null;
}

pub fn kMalloc(size: usize) usize {
    var heap_chunk: ?*HeapChunk = &heap;

    //Find a heap chunk atleast 'size' bytes wide
    while (heap_chunk.?.*.next != null) {
        if (heap_chunk.?.*.size >= size and heap_chunk.?.*.free) {
            break;
        } else {
            heap_chunk = heap_chunk.?.*.next;
        }
    }

    const chunk = heap_chunk.?;

    //Split the chunk into suitable sections
    const chunk_size = chunk.*.size;
    const next_chunk: ?*HeapChunk = chunk.*.next;

    const start_addr = chunk.*.start;
    const split_addr = start_addr + size;

    chunk.*.size = size;
    chunk.*.free = false;
    chunk.*.next = @as(?*HeapChunk, @ptrFromInt(split_addr));

    chunk.*.next.?.*.start = split_addr;
    chunk.*.next.?.*.size = chunk_size - size;
    chunk.*.next.?.*.free = true;
    chunk.*.next.?.*.next = next_chunk;

    return start_addr;
}

pub fn kFree(addr: usize) void {
    var heap_chunk: ?*HeapChunk = &heap;

    //Find a heap chunk with start addr = addr
    while (heap_chunk.?.*.next != null) {
        if (heap_chunk.?.*.start == addr) {
            break;
        } else {
            heap_chunk = heap_chunk.?.*.next;
        }
    }

    //Free the chunk
    const chunk = heap_chunk.?;
    chunk.*.free = true;
    const next_chunk = chunk.*.next;

    //Check if the next chunk is free, if so, merge them
    if (next_chunk.?.*.free) {
        const next_next_chunk = next_chunk.?.*.next;
        const next_size = next_chunk.?.*.size;

        heap_chunk.?.*.size += next_size;
        heap_chunk.?.*.next = next_next_chunk;
    }
}
