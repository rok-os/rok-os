#!/usr/bin/python3
# Adds /usr/lib/dracut/hooks -> ../../../var/lib/dracut/hooks inside the compressed part of a
# dracut initramfs (early microcode cpio + one zstd cpio), keeping it a single zstd stream.
#
# Why: Ventoy copies its boot hooks into /lib/dracut/hooks, but dracut 107+ keeps them in
# /var/lib/dracut/hooks, so a Ventoy stick stopped in emergency mode ("/dev/ventoy does not
# exist"). Ventoy unpacks the initramfs itself and reads only the zstd stream, so the link must
# be inside that stream; an extra cpio appended after it is ignored ("not in zstd format").
#
# usage: initrd-ventoy-link.py <initramfs.img>   (rewritten in place)
import re
import subprocess
import sys

LINK, TARGET = b"usr/lib/dracut/hooks", b"../../../var/lib/dracut/hooks"


def newc(name, mode, size, ino):
    fields = [ino, mode, 0, 0, 1, 0, size, 0, 0, 0, 0, len(name) + 1, 0]
    h = b"070701" + b"".join(b"%08X" % v for v in fields) + name + b"\0"
    return h + b"\0" * (-len(h) % 4)


def main(path):
    data = open(path, "rb").read()
    # Skip the uncompressed early cpio (microcode) up to its TRAILER and the zero padding.
    off = 0
    while data[off:off + 6] == b"070701":
        while True:
            namesize = int(data[off + 94:off + 102], 16)
            filesize = int(data[off + 54:off + 62], 16)
            name = data[off + 110:off + 110 + namesize - 1]
            off = (off + 110 + namesize + 3) & ~3
            off = (off + filesize + 3) & ~3
            if name == b"TRAILER!!!":
                break
        while off < len(data) and data[off] == 0:
            off += 1
    if data[off:off + 4] != b"\x28\xb5\x2f\xfd":
        sys.exit(f"{path}: no zstd stream at offset {off}")
    main_cpio = subprocess.run(["zstd", "-dc"], input=data[off:], check=True,
                               stdout=subprocess.PIPE).stdout
    end = main_cpio.rfind(b"070701")
    while end >= 0 and main_cpio[end + 110:end + 120] != b"TRAILER!!!":
        end = main_cpio.rfind(b"070701", 0, end)
    if end < 0:
        sys.exit(f"{path}: no cpio TRAILER in the zstd stream")
    if re.search(rb"070701[0-9A-Fa-f]{104}" + re.escape(LINK) + rb"\0", main_cpio[:end]):
        print(f"{path}: link already present")
        return
    entry = newc(LINK, 0o120777, len(TARGET), 0x7F0001) + TARGET
    entry += b"\0" * (-len(entry) % 4)
    new_cpio = main_cpio[:end] + entry + newc(b"TRAILER!!!", 0, 0, 0)
    packed = subprocess.run(["zstd", "-15", "-q", "-T0", "-c"], input=new_cpio, check=True,
                            stdout=subprocess.PIPE).stdout
    with open(path, "wb") as f:
        f.write(data[:off] + packed)
    print(f"{path}: added {LINK.decode()} -> {TARGET.decode()}")


if __name__ == "__main__":
    main(sys.argv[1])
