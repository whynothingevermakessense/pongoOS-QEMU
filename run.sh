#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

QEMU="${QEMU:-darwin-vm/qemu-sptm/build/qemu-system-aarch64}"
IMAGE="build/Pongo.bin"
MEM=4096
UPLOAD_SOCK="/tmp/pongo-upload.sock"
DISPLAY_MODE=none
GDB=0

if [[ "$(uname -s)" == Darwin ]]; then
    DISPLAY_MODE=cocoa
fi

usage() {
    echo "usage: $0 [-g|-n] [-s|-S] [-m MiB] [-u socket]"
    echo "  -g  show the framebuffer in a Cocoa window (default on macOS)"
    echo "  -n  headless (default elsewhere)"
    echo "  -s  start the gdbstub on :1234; the VM keeps running (attach after boot)"
    echo "  -S  start the gdbstub and wait at reset (adds -s -S)"
    echo "  -m  RAM in MiB (default 4096)"
    echo "  -u  upload socket path (default /tmp/pongo-upload.sock)"
}

while getopts "gnsSm:u:h" opt; do
    case "$opt" in
        g) DISPLAY_MODE=cocoa ;;
        n) DISPLAY_MODE=none ;;
        s) GDB=1 ;;
        S) GDB=2 ;;
        m) MEM="$OPTARG" ;;
        u) UPLOAD_SOCK="$OPTARG" ;;
        *) usage; exit 0 ;;
    esac
done

[[ -x "$QEMU" ]] || { echo "qemu not found: $QEMU (set QEMU=/path/to/qemu-system-aarch64)" >&2; exit 1; }
[[ -f "$IMAGE" ]] || { echo "missing $IMAGE; run 'make' first" >&2; exit 1; }

fix_tty() { stty sane 2>/dev/null || true; }
trap fix_tty EXIT

args=(
    -cpu cortex-a72 -M virt -accel tcg
    -device "loader,file=${IMAGE},addr=0x800100000,force-raw=on"
    -device loader,addr=0x800100000,cpu-num=0
    -m "$MEM"
    -device ramfb
    -display "$DISPLAY_MODE"
    -chardev "socket,id=upload,path=${UPLOAD_SOCK},server=on,wait=off"
    -serial stdio
    -serial chardev:upload
    -no-reboot
)

if [[ "$GDB" == 1 ]]; then
    args+=(-s)
elif [[ "$GDB" == 2 ]]; then
    args+=(-s -S)
fi

"$QEMU" "${args[@]}"
