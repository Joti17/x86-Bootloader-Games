
#!/bin/bash
set -e

nasm -f bin main.asm -o main.bin -Ov
nasm -l main.lst main.asm -o main.bin -Ov

dd if=/dev/zero of=os.img bs=512 count=2880 status=none
dd if=main.bin of=os.img conv=notrunc status=none

mkdir -p iso

cp os.img iso/boot.img

xorriso -as mkisofs \
    -o os.iso \
    -b boot.img \
    -c boot.cat \
    -no-emul-boot \
    iso/

qemu-system-i386 -drive format=raw,file=os.img,if=floppy
