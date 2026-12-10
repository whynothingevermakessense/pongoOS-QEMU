pongoOS for QEMU
================

![screenshot](./.github/screenshot.png)

Fork of pongoOS that boots in QEMU (`-M virt`) to an interactive `pongoOS>` shell.

Working:

- Framebuffer (ramfb) with the colored checkra1n logo
- UART/serial (pl011) and the interactive shell
- GICv2 interrupts and the arch-timer scheduler tick
- Device tree parsing (the `fdt` command)
- Host file upload over a second serial (`upload` command), for `modload`, `ramdisk` and `bootr`

Not working:

- USB — the SoC's USB gadget controller is not emulated; use `upload` instead
- Booting XNU — Apple-specific
- Hardware drivers (MIPI, AES, tz, ...)

## Build

The build uses the iOS arm64 toolchain.

On macOS with Xcode and the command-line tools:

```bash
make clean all
```

Or build in the bundled Docker image (no local toolchain needed):

```bash
docker build -t build-pongo .
docker run --rm -v "$PWD":/pongo build-pongo
```

Either way the output is `build/Pongo` and the raw `build/Pongo.bin` (via `vmacho`).

The build targets Cortex-A72 (`-mcpu=cortex-a72`) so clang emits LL/SC atomics
instead of the ARMv8.1 LSE instructions that QEMU's TCG cannot execute here.

## QEMU

pongoOS expects RAM at `0x800000000`, so stock QEMU will not work. Use
[jprx/qemu-sptm](https://github.com/jprx/qemu-sptm) and apply the bundled patch:

```bash
git clone https://github.com/jprx/qemu-sptm.git
cd qemu-sptm
git checkout bad6336            # tested base commit
git apply /path/to/pongoOS-QEMU/qemu-sptm.patch
# build QEMU as usual for your platform
```

`qemu-sptm.patch` sets the `virt` RAM base to `0x800000000` and fixes a couple
of build issues on current macOS/Python.

## Run

```bash
./run.sh          # Cocoa window on macOS; serial console in this terminal
./run.sh -n       # headless (serial on stdio)
./run.sh -s       # gdbstub on :1234, VM keeps running (attach after boot)
./run.sh -S       # gdbstub on :1234, halted at reset (adds -s -S)
```

`run.sh` boots `build/Pongo.bin` with the QEMU build in `darwin-vm/qemu-sptm`
(override with `QEMU=/path/to/qemu-system-aarch64`). It wires the upload socket
(see below) and uses `-serial stdio` for input.

Type at the `pongoOS>` prompt in the terminal running QEMU. The Cocoa window is
display-only; keyboard input stays on the serial console.

Manual equivalent:

```bash
qemu-system-aarch64 \
    -cpu cortex-a72 -M virt -accel tcg \
    -device loader,file=build/Pongo.bin,addr=0x800100000,force-raw=on \
    -device loader,addr=0x800100000,cpu-num=0 -m 4096 \
    -device ramfb -display cocoa \
    -chardev socket,id=upload,path=/tmp/pongo-upload.sock,server=on,wait=off \
    -serial stdio -serial chardev:upload
```

## Uploading files

The second serial is a chardev socket for host uploads (this is what replaces the
USB loader in QEMU). At the `pongoOS>` prompt type:

```
upload
```

then on the host:

```bash
python3 scripts/upload_qemu.py <file> [command]
```

The file is copied into pongo's loader buffer and `command` (default `modload`)
is queued to run. Examples:

```bash
python3 scripts/upload_qemu.py example/testmodule/test_module modload
python3 scripts/upload_qemu.py ramdisk.dmg ramdisk
python3 scripts/upload_qemu.py image.raw bootr
```

If `-serial chardev:upload` is omitted, the `upload` command reports that no
upload UART is present.

## Debugging

QEMU's gdbstub replaces `r2pongo`, which needs USB that QEMU does not provide.
Start with `./run.sh -s` and attach radare2 (or gdb/lldb) over the remote target:

```bash
r2 -a arm -b 64 gdb://127.0.0.1:1234
> s 0x100000000; pd
```

`-s` starts the stub and keeps the VM running, so attach after the prompt
appears. `-S` halts at reset and waits for the debugger. TCG only.

Hypervisor.framework (`-accel hvf`) was the original path but is not tested
with this QEMU fork; use TCG.
