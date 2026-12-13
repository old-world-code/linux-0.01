#!/usr/bin/env python3
"""Build the Linux 0.01 boot filesystem without mounting it."""

import argparse
import stat
import struct
from dataclasses import dataclass, field
from pathlib import Path


BLOCK_SIZE = 1024
BLOCK_COUNT = 64
INODE_COUNT = 32
INODE_SIZE = struct.calcsize("<HHIIBB9H")
DIRECT_ZONES = 7
ZONES_PER_BLOCK = BLOCK_SIZE // 2
INODE_TABLE = 4  # boot block, superblock, inode bitmap, zone bitmap
FIRST_ZONE = INODE_TABLE + (INODE_COUNT * INODE_SIZE + BLOCK_SIZE - 1) // BLOCK_SIZE


@dataclass
class Inode:
    mode: int
    data: bytes = b""
    children: dict = field(default_factory=dict)
    device: int = 0


def executable(payload):
    # ZMAGIC a.out with a zero entry point and payload at the second block.
    header = struct.pack("<8I", 0o413, len(payload), 0, 0, 0, 0, 0, 0)
    return Inode(stat.S_IFREG | 0o755, header.ljust(BLOCK_SIZE, b"\0") + payload)


def dir_entry(name, inode):
    name = name.encode("ascii")
    if len(name) > 14:
        raise ValueError(f"directory name too long: {name!r}")
    return struct.pack("<H14s", inode, name)


def bitmap(used, limit):
    # Bit zero is reserved. Mark bits beyond the filesystem as unavailable.
    result = bytearray(b"\xff" * BLOCK_SIZE)
    for bit in range(used + 1, limit):
        result[bit // 8] &= ~(1 << (bit % 8))
    return result


def make_image(root):
    image = bytearray(BLOCK_COUNT * BLOCK_SIZE)
    next_inode = 1
    next_zone = FIRST_ZONE

    def store_block(data):
        nonlocal next_zone
        if next_zone >= BLOCK_COUNT:
            raise ValueError("root filesystem out of blocks")
        zone = next_zone
        next_zone += 1
        offset = zone * BLOCK_SIZE
        image[offset:offset + len(data)] = data
        return zone

    def store_inode(node, parent=None):
        nonlocal next_inode
        if next_inode > INODE_COUNT:
            raise ValueError("root filesystem out of inodes")
        number = next_inode
        next_inode += 1
        if stat.S_ISDIR(node.mode):
            entries = [dir_entry(".", number), dir_entry("..", parent or number)]
            links = 2
            for name, child in node.children.items():
                entries.append(dir_entry(name, store_inode(child, number)))
                links += stat.S_ISDIR(child.mode)
            data = b"".join(entries)
        else:
            data = node.data
            links = 1
        zones = [store_block(data[i:i + BLOCK_SIZE]) for i in range(0, len(data), BLOCK_SIZE)]
        if node.device:
            zones.append(node.device)
        if len(zones) > DIRECT_ZONES:
            indirect = zones[DIRECT_ZONES:]
            zones = zones[:DIRECT_ZONES] + [store_block(struct.pack(f"<{len(indirect)}H", *indirect))]
        zones += [0] * (9 - len(zones))
        offset = INODE_TABLE * BLOCK_SIZE + (number - 1) * INODE_SIZE
        struct.pack_into("<HHIIBB9H", image, offset, node.mode, 0, len(data), 0, 0, links, *zones)
        return number

    store_inode(root)
    max_size = (DIRECT_ZONES + ZONES_PER_BLOCK + ZONES_PER_BLOCK ** 2) * BLOCK_SIZE
    struct.pack_into("<6HIHH", image, BLOCK_SIZE,
                     INODE_COUNT, BLOCK_COUNT, 1, 1, FIRST_ZONE, 0, max_size, 0x137F, 1)
    image[2 * BLOCK_SIZE:3 * BLOCK_SIZE] = bitmap(next_inode - 1, INODE_COUNT + 1)
    image[3 * BLOCK_SIZE:4 * BLOCK_SIZE] = bitmap(next_zone - FIRST_ZONE, BLOCK_COUNT - FIRST_ZONE + 1)
    return image


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("shell", type=Path)
    parser.add_argument("update", type=Path)
    args = parser.parse_args()

    directory = stat.S_IFDIR | 0o755
    root = Inode(directory, children={
        "bin": Inode(directory, children={
            "sh": executable(args.shell.read_bytes()),
            "update": executable(args.update.read_bytes()),
        }),
        "dev": Inode(directory, children={
            "tty0": Inode(stat.S_IFCHR | 0o666, device=0x0400),
        }),
        "README": Inode(stat.S_IFREG | 0o644, b"Linux 0.01\nType help to list shell commands.\n"),
    })
    args.output.write_bytes(make_image(root))


if __name__ == "__main__":
    main()
