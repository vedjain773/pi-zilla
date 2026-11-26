const mm = @import("mm.zig");

const HeapHdr = struct {
    start: usize,
    size: usize,
    free: bool,
    next: ?*HeapHdr,
};

var heap: ?*HeapHdr = null;

pub fn init() void {
    const addr = mm.allocPage();
    heap = @ptrFromInt(addr);
    heap.?.start = addr;

    //One page is 4KiB wide
    heap.?.size = 1 << 12; 
    heap.?.next = null;
}

pub fn kMalloc(size: usize) usize {
    var heap_chunk: ?*HeapHdr = heap;
    const hdr_size = @sizeOf(HeapHdr);
    const total_size = size + hdr_size;
        
    //Find a heap chunk atleast 'total_size' bytes wide
    while (heap_chunk.?.next != null) {
        if (heap_chunk.?.size >= total_size and heap_chunk.?.free) {
            break;
        } else {
            heap_chunk = heap_chunk.?.next;
        }
    }

    const chunk = heap_chunk.?;

    //Split the chunk into suitable sections
    const chunk_size = chunk.size;
    const next_chunk: ?*HeapHdr = chunk.next;

    const start_addr = chunk.start;
    const split_addr = start_addr + size;

    chunk.size = size;
    chunk.free = false;

    const new_chunk: *HeapHdr = @ptrFromInt(split_addr);
    chunk.next = new_chunk;

    new_chunk.* = .{
        .start = split_addr,
        .size = chunk_size - size,
        .free = true,
        .next = next_chunk,
    };

    return start_addr + hdr_size;
}

pub fn kFree(addr: usize) void {
    var heap_chunk: ?*HeapHdr = heap;
    const off_addr = addr - @sizeOf(HeapHdr);

    //Find a heap chunk with start addr = addr
    while (heap_chunk.?.next != null) {
        if (heap_chunk.?.start == off_addr) {
            break;
        } else {
            heap_chunk = heap_chunk.?.next;
        }
    }

    //Free the chunk
    const chunk = heap_chunk.?;
    chunk.free = true;
    const next_chunk = chunk.next;

    //Check if the next chunk is free, if so, merge them
    if (next_chunk.?.free) {
        const next_next_chunk = next_chunk.?.next;
        const next_size = next_chunk.?.size;

        heap_chunk.?.size += next_size;
        heap_chunk.?.next = next_next_chunk;
    }
}
