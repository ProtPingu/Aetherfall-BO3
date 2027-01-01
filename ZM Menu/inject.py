"""Puts compiled.gscc into a running Black Ops III (Steam), in place of one game script.

acts' own "injectbo3" still uses the address from before the 2026 game updates, so
it fails with "Can't read SPT pool entries". This does the same job with the new one.

  python inject.py           inject compiled.gscc
  python inject.py --check   only look, change nothing
"""
import csv
import ctypes as C
import io
import os
import struct
import subprocess
import sys
from ctypes import wintypes as W

# Where the game keeps its script list, relative to BlackOps3.exe. If a game update
# moves it, the checks below fail and this number needs updating.
SCRIPT_POOL = 0x9388AB0
TARGET = "scripts/shared/duplicaterender_mgr.gsc"
SCRIPT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "compiled.gscc")

MAGIC = b"\x80GSC\r\n\x00\x1c"
ENTRY = 24  # name pointer, size, script pointer
READ, WRITE = 0x0410, 0x0438

k32 = C.WinDLL("kernel32", use_last_error=True)
psapi = C.WinDLL("psapi", use_last_error=True)
k32.OpenProcess.restype = W.HANDLE
k32.OpenProcess.argtypes = [W.DWORD, W.BOOL, W.DWORD]
k32.CloseHandle.argtypes = [W.HANDLE]
k32.ReadProcessMemory.argtypes = [W.HANDLE, C.c_void_p, C.c_void_p, C.c_size_t, C.POINTER(C.c_size_t)]
k32.WriteProcessMemory.argtypes = [W.HANDLE, C.c_void_p, C.c_void_p, C.c_size_t, C.POINTER(C.c_size_t)]
k32.VirtualAllocEx.restype = C.c_void_p
k32.VirtualAllocEx.argtypes = [W.HANDLE, C.c_void_p, C.c_size_t, W.DWORD, W.DWORD]
psapi.EnumProcessModules.argtypes = [W.HANDLE, C.POINTER(C.c_void_p), W.DWORD, C.POINTER(W.DWORD)]


class InjectError(Exception):
    pass


def read(proc, address, size):
    buf, done = C.create_string_buffer(size), C.c_size_t()
    if not address or not k32.ReadProcessMemory(proc, address, buf, size, C.byref(done)) or done.value != size:
        return None
    return buf.raw


def write(proc, address, data):
    done = C.c_size_t()
    if not k32.WriteProcessMemory(proc, address, data, len(data), C.byref(done)) or done.value != len(data):
        raise InjectError(f"Could not write to the game (Windows error {C.get_last_error()}).")


def find_games():
    """Every running copy. A game that hung can stay listed after it is closed."""
    out = subprocess.run(["tasklist", "/FI", "IMAGENAME eq BlackOps3.exe", "/FO", "CSV", "/NH"],
                         capture_output=True, text=True, errors="replace").stdout
    return [int(row[1]) for row in csv.reader(io.StringIO(out))
            if len(row) > 1 and row[0].lower() == "blackops3.exe"]


def open_game(access):
    """Opens the first copy of the game that is really running."""
    games = find_games()
    if not games:
        raise InjectError("Black Ops III is not running.")
    for pid in games:
        proc = k32.OpenProcess(access, False, pid)
        error = C.get_last_error()
        if proc:
            try:
                module_base(proc)
                return proc
            except InjectError:
                k32.CloseHandle(proc)
    raise InjectError(f"Could not open the game (Windows error {error}). If it has hung or is closing, "
                      "restart it. If Steam still says it is running, restart the PC.")


def module_base(proc):
    first, needed = (C.c_void_p * 1)(), W.DWORD()
    if not psapi.EnumProcessModules(proc, first, C.sizeof(first), C.byref(needed)):
        raise InjectError("Could not find the game's base address.")
    return first[0]


def includes(data):
    """The game scripts that compiled.gscc needs."""
    table, count = struct.unpack_from("<I", data, 12)[0], data[68]
    starts = struct.unpack_from(f"<{count}I", data, table)
    return [data[o:data.index(b"\0", o)].decode("latin1") for o in starts]


def read_entries(proc, pool_address):
    moved = InjectError("The script list is not where it should be. A game update has probably moved it.")
    header = read(proc, pool_address, 32)
    if not header:
        raise moved
    pool, entry_size, _, _, count = struct.unpack_from("<QIiii", header)
    if entry_size != ENTRY or not 0 < count <= 20000:
        raise moved
    entries = read(proc, pool, count * ENTRY)
    if not entries:
        raise moved
    return pool, [struct.unpack_from("<QQQ", entries, i * ENTRY) for i in range(count)]


def zombies_loaded(proc, pool_address):
    start = b"scripts/zm/"
    return any(read(proc, name, len(start)) == start for name, _, _ in read_entries(proc, pool_address)[1])


def find_entry(proc, pool_address):
    """Returns (address of the target's entry, address of its script)."""
    pool, entries = read_entries(proc, pool_address)
    wanted = TARGET.encode() + b"\0"
    for i, (name, _, script) in enumerate(entries):
        if read(proc, name, len(wanted)) == wanted:
            if read(proc, script, len(MAGIC)) != MAGIC:
                raise InjectError(f"{TARGET} is listed but is not a valid script. Nothing was changed.")
            return pool + i * ENTRY, script
    raise InjectError(f"{TARGET} is not loaded. Go to the zombies lobby and try again.")


def inject(proc, pool_address, data):
    if data[:8] != MAGIC:
        raise InjectError("compiled.gscc is not a compiled Black Ops III script.")
    # The game crashes on a path it can't find, and it only knows forward slashes.
    bad = [path for path in includes(data) if "\\" in path]
    if bad:
        raise InjectError("Use / instead of \\ in the #using lines of headers.gsc: " + ", ".join(bad))
    # Other compilers can leave bogus entries here, and the map then fails with
    # "Error linking script".
    odd = [path for path in includes(data) if not path.startswith("scripts/")]
    if odd:
        raise InjectError("compiled.gscc was not made by acts, and the map would not load with it. "
                          "Run inject.bat, which compiles it again. Bad entries: " + ", ".join(odd))
    entry, old = find_entry(proc, pool_address)
    checksum = read(proc, old + 8, 4)
    if not checksum:
        raise InjectError("Could not read the original script.")
    data = data[:8] + checksum + data[12:]  # the game expects the original's checksum

    block = k32.VirtualAllocEx(proc, None, len(data), 0x3000, 0x04)  # commit + reserve, read/write
    if not block:
        raise InjectError(f"Could not reserve memory in the game (Windows error {C.get_last_error()}).")
    write(proc, block, data)
    if read(proc, block, len(data)) != data:
        raise InjectError("The script did not copy correctly. The game was left as it was.")
    write(proc, entry + 16, struct.pack("<Q", block))  # last step: point the game at it
    return block


def main():
    check = "--check" in sys.argv[1:]
    try:
        proc = open_game(READ if check else WRITE)
        try:
            pool = module_base(proc) + SCRIPT_POOL
            if check:
                find_entry(proc, pool)
                print("Found the script list and the target script. Nothing was changed.")
            else:
                with open(SCRIPT, "rb") as f:
                    block = inject(proc, pool, f.read())
                print(f"Injected at {block:#x}")
            if not zombies_loaded(proc, pool):
                print("WARNING: no zombies scripts are loaded yet. Only start a ZOMBIES map now;")
                print("multiplayer or campaign will crash until you restart the game.")
        finally:
            k32.CloseHandle(proc)
    except (InjectError, OSError) as e:
        print(e)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
