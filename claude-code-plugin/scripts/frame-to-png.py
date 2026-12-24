import base64
import os
import struct
import sys
import zlib

# Claude Code refuses pictures larger than this.
MAX_PNG_BYTES = 2 * 1024 * 1024


def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def encode(pixels, width, height, channels):
    stride = width * channels
    rows = b"".join(b"\0" + pixels[y * stride : (y + 1) * stride] for y in range(height))
    header = struct.pack(">IIBBBBB", width, height, 8, 6 if channels == 4 else 2, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(rows, 1))
        + chunk(b"IEND", b"")
    )


def halve(pixels, width, height, channels):
    stride = width * channels
    half_width, half_height = width // 2, height // 2
    rows = []
    for y in range(half_height):
        row = pixels[y * 2 * stride : (y * 2 + 1) * stride]
        out = bytearray(half_width * channels)
        for channel in range(channels):
            out[channel::channels] = row[channel :: channels * 2][:half_width]
        rows.append(out)
    return b"".join(rows), half_width, half_height


def main():
    name, pixel_format, width, height = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
    channels = 4 if pixel_format == "rgba" else 3
    path = os.path.join("/dev/shm", os.path.basename(name))
    size = width * height * channels
    with open(path, "rb") as frame:
        pixels = frame.read(size)
    os.unlink(path)
    if len(pixels) != size:
        sys.exit(f"frame {name} holds {len(pixels)} bytes, expected {size}")
    png = encode(pixels, width, height, channels)
    while len(png) > MAX_PNG_BYTES:
        pixels, width, height = halve(pixels, width, height, channels)
        png = encode(pixels, width, height, channels)
    sys.stdout.write(base64.b64encode(png).decode())


main()
