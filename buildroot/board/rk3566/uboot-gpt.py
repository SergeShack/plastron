#!/usr/bin/env python3
"""The GPT beside the card's own partition table, for the RG ARC-D.

Its internal storage has Rockchip's SPL, which runs before anything on the
card. It looks on the card first, for a GPT partition called "uboot", and
starts the U-Boot there; without one it goes on to Android. So sectors 1 to 33,
which the MBR leaves empty, hold a GPT with that one partition: sector 16384,
where the card's own SPL has its U-Boot too.

Nothing else sees it. The MBR has no entry of type EE, and without that Linux,
Windows, sfdisk and mainline U-Boot all go by the MBR. Anbernic's own card for
the RG ARC-D has the two side by side in the same way.

    uboot-gpt.py OUT          the 33 sectors, for sector 1 of a card
    uboot-gpt.py -i IMAGE     into a card's image
"""
import struct
import sys
import uuid
import zlib

START, END = 16384, 32767          # up to the boot partition, at 16 MiB
NS = uuid.UUID(int=0x35660001)     # fixed, so the same image every time


def table():
    kind = uuid.uuid5(NS, "rockchip uboot").bytes_le
    entry = kind + uuid.uuid5(NS, "uboot").bytes_le + struct.pack("<QQQ", START, END, 0)
    entry += "uboot".encode("utf-16le").ljust(72, b"\0")
    entries = entry.ljust(128 * 128, b"\0")

    def header(crc):
        return struct.pack("<8sIIIIQQQQ16sQIII", b"EFI PART", 0x10000, 92, crc, 0,
                           1, END, 34, END, uuid.uuid5(NS, "card").bytes_le,
                           2, 128, 128, zlib.crc32(entries))

    return header(zlib.crc32(header(0))).ljust(512, b"\0") + entries


if sys.argv[1] == "-i":
    with open(sys.argv[2], "r+b") as f:
        f.seek(512)
        if any(f.read(33 * 512)):
            sys.exit("uboot-gpt: sectors 1 to 33 aren't empty")
        f.seek(512)
        f.write(table())
else:
    with open(sys.argv[1], "wb") as f:
        f.write(table())
