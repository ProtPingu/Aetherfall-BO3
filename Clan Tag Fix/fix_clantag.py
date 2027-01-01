"""Gets the Black Ops III clan tag editor working again when the saved tag is ^B^.

"^B...^" is a button icon, and the editor crashes when it measures an unfinished
one. This swaps the tag for plain letters everywhere in the running game and keeps
doing so, because the game refills its copies. Then set a real tag in the game's
own editor: that is what saves it.

  python fix_clantag.py --check   only look, change nothing
  python fix_clantag.py           swap ^B^ for abc, and hold it for 3 minutes
"""
import csv
import ctypes as C
import io
import subprocess
import sys
import time
from ctypes import wintypes as W

OLD, NEW = b"^B^\0", b"abc\0"  # must stay the same length
READ, WRITE = 0x0410, 0x0438
WRITABLE = 0x04 | 0x08 | 0x40 | 0x80
STEP = 16 * 1024 * 1024
TOP = 0x7FFFFFFF0000  # end of the memory a program can use
HOLD = 180  # seconds

k32 = C.WinDLL("kernel32", use_last_error=True)
psapi = C.WinDLL("psapi", use_last_error=True)


class Region(C.Structure):
    _fields_ = [("base", C.c_ulonglong), ("alloc", C.c_ulonglong), ("alloc_protect", W.DWORD), ("pad1", W.DWORD),
                ("size", C.c_ulonglong), ("state", W.DWORD), ("protect", W.DWORD), ("type", W.DWORD), ("pad2", W.DWORD)]


class ModuleInfo(C.Structure):
    _fields_ = [("base", C.c_void_p), ("size", W.DWORD), ("entry", C.c_void_p)]


k32.OpenProcess.restype = W.HANDLE
k32.OpenProcess.argtypes = [W.DWORD, W.BOOL, W.DWORD]
k32.CloseHandle.argtypes = [W.HANDLE]
k32.ReadProcessMemory.argtypes = [W.HANDLE, C.c_void_p, C.c_void_p, C.c_size_t, C.POINTER(C.c_size_t)]
k32.WriteProcessMemory.argtypes = [W.HANDLE, C.c_void_p, C.c_void_p, C.c_size_t, C.POINTER(C.c_size_t)]
k32.VirtualQueryEx.argtypes = [W.HANDLE, C.c_void_p, C.POINTER(Region), C.c_size_t]
k32.VirtualQueryEx.restype = C.c_size_t
psapi.EnumProcessModules.argtypes = [W.HANDLE, C.POINTER(C.c_void_p), W.DWORD, C.POINTER(W.DWORD)]
psapi.GetModuleInformation.argtypes = [W.HANDLE, C.c_void_p, C.POINTER(ModuleInfo), W.DWORD]


def read(proc, address, size):
    buf, done = C.create_string_buffer(size), C.c_size_t()
    k32.ReadProcessMemory(proc, address, buf, size, C.byref(done))
    return buf.raw[:done.value]


def write(proc, address, data):
    done = C.c_size_t()
    return bool(k32.WriteProcessMemory(proc, address, data, len(data), C.byref(done))) and done.value == len(data)


def find(proc, start, end, loose=True):
    """Addresses of every copy of the broken tag in writable memory. Outside the
    game's own data (loose=False), only ones that look like a stored piece of text."""
    found, at, region = [], start, Region()
    while at < end and k32.VirtualQueryEx(proc, at, C.byref(region), C.sizeof(region)):
        stop = min(region.base + region.size, end)
        # Committed, writable, not a guard page, not a shared file.
        if (region.state == 0x1000 and region.protect & WRITABLE and not region.protect & 0x100
                and region.type != 0x40000):
            pos = at
            while pos < stop:
                data = read(proc, pos, min(STEP + 7, stop - pos))
                i = data.find(OLD)
                while i >= 0:
                    if i < STEP and (loose or (pos + i) % 4 == 0 or data[i + 4:i + 8] == bytes(4)):
                        found.append(pos + i)
                    i = data.find(OLD, i + 1)
                pos += STEP
        at = stop
    return found


def swap(proc, places):
    """Checks each place again just before writing, in case the game moved on."""
    return sum(read(proc, a, len(OLD)) == OLD and write(proc, a, NEW) for a in places)


def hold(proc, start, end, seconds, ready=None):
    """Swaps every copy, then keeps swapping any the game puts back."""
    places = set(find(proc, start, end)) | set(find(proc, 0x10000, TOP, False))
    if not places:
        return 0, 0
    swap(proc, places)
    if ready:
        ready(len(places))
    again, stop = 0, time.monotonic() + seconds
    next_game, next_all = time.monotonic() + 1, time.monotonic() + 20
    while time.monotonic() < stop:
        again += swap(proc, places)
        now = time.monotonic()
        if now >= next_all:
            places.update(find(proc, 0x10000, TOP, False))
            next_all = time.monotonic() + 20
        elif now >= next_game:
            places.update(find(proc, start, end))
            next_game = time.monotonic() + 1
        time.sleep(0.002)
        if not read(proc, start, 1):  # the game has closed
            break
    return len(places), again


def say_ready(count):
    print(f"Swapped {count} copies of the ^B^ tag for plain letters.")
    print()
    print("NOW open the clan tag editor, type a normal tag and save it.")
    print(f"Leave this window open. It holds the swap for {HOLD // 60} minutes (Ctrl+C stops it).", flush=True)


def open_game(access):
    out = subprocess.run(["tasklist", "/FI", "IMAGENAME eq BlackOps3.exe", "/FO", "CSV", "/NH"],
                         capture_output=True, text=True, errors="replace").stdout
    for row in csv.reader(io.StringIO(out)):
        if len(row) < 2 or row[0].lower() != "blackops3.exe":
            continue
        proc = k32.OpenProcess(access, False, int(row[1]))
        if not proc:
            continue
        first, needed, info = (C.c_void_p * 1)(), W.DWORD(), ModuleInfo()
        # A hung leftover copy stays listed but has no modules: skip it.
        if (psapi.EnumProcessModules(proc, first, C.sizeof(first), C.byref(needed)) and
                psapi.GetModuleInformation(proc, first[0], C.byref(info), C.sizeof(info))):
            return proc, info.base, info.base + info.size
        k32.CloseHandle(proc)
    return None


def main():
    check = "--check" in sys.argv[1:]
    game = open_game(READ if check else WRITE)
    if not game:
        print("Black Ops III is not running, or could not be opened.")
        return 1
    proc, start, end = game
    try:
        if check:
            inside, outside = find(proc, start, end), find(proc, 0x10000, TOP, False)
            print(f"Found {len(set(inside) | set(outside))} copies of the ^B^ tag. Nothing was changed.")
            return 0
        print("Searching the game's memory. This can take a minute...", flush=True)
        try:
            count, again = hold(proc, start, end, HOLD, say_ready)
        except KeyboardInterrupt:
            print("Stopped.")
            return 0
        if not count:
            print("The ^B^ tag was not found. Nothing was changed.")
            print("Wait until you can see the checkerboard in the lobby, then try again.")
            return 1
        print(f"Finished. The game put the old tag back {again} times, and each was swapped again.")
        return 0
    finally:
        k32.CloseHandle(proc)


if __name__ == "__main__":
    sys.exit(main())
