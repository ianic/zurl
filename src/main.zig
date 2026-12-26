const std = @import("std");
const assert = std.debug.assert;
const Certificate = std.crypto.Certificate;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    const now = std.Io.Clock.real.now(io);
    var url: []const u8 = &.{};
    var cacert_path: []const u8 = &.{};

    if (std.mem.eql(u8, args[1], "--version")) {
        var buf: [1024]u8 = undefined;
        var stdout_file_writer: std.Io.File.Writer = .init(.stdout(), io, &buf);
        const out = &stdout_file_writer.interface;
        try out.writeAll("zig curl like replacement for bettertls");
        try out.flush();
        return;
    }

    if (args.len == 6) {
        // simulating curl for bettertls
        // https://github.com/Netflix/bettertls/blob/bc5adea19ed8dc0d14d8be265ce48ee4605047cf/test-suites/impltests/curl.go#L36
        url = args[5];
        cacert_path = args[4];
    } else if (args.len == 3) {
        url = args[1];
        cacert_path = args[2];
    } else if (args.len == 2) {
        url = args[1];
    } else {
        unreachable;
    }

    var root_ca: Certificate.Bundle = .empty;
    if (cacert_path.len > 0) {
        try root_ca.addCertsFromFilePathAbsolute(gpa, io, now, cacert_path);
    } else {
        try root_ca.rescan(gpa, io, now);
    }

    var client = std.http.Client{
        .io = io,
        .allocator = gpa,
        .ca_bundle = root_ca,
        .now = now,
    };
    defer client.deinit();

    const result = try client.fetch(.{
        .location = .{ .url = url },
    });
    assert(result.status == .ok);
}
