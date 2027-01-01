using System;
using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;

namespace PinguCompiler
{
    /// <summary>Swaps one loaded script in a running Black Ops III (Steam) for ours, and back.</summary>
    class Game : IDisposable
    {
        // Where BlackOps3.exe keeps its script list (2026 updates). Only a first guess:
        // if an update moves it, FindPool searches for it.
        const long KnownPool = 0x9388AB0;
        const int EntrySize = 24; // name pointer, size, script pointer
        public static readonly byte[] Magic = { 0x80, 0x47, 0x53, 0x43, 0x0D, 0x0A, 0x00, 0x1C };

        [DllImport("kernel32", SetLastError = true)] static extern IntPtr OpenProcess(int access, bool inherit, int pid);
        [DllImport("kernel32")] static extern bool CloseHandle(IntPtr h);
        [DllImport("kernel32", SetLastError = true)] static extern bool ReadProcessMemory(IntPtr h, IntPtr at, byte[] buf, IntPtr size, out IntPtr done);
        [DllImport("kernel32", SetLastError = true)] static extern bool WriteProcessMemory(IntPtr h, IntPtr at, byte[] buf, IntPtr size, out IntPtr done);
        [DllImport("kernel32", SetLastError = true)] static extern IntPtr VirtualAllocEx(IntPtr h, IntPtr at, IntPtr size, int type, int protect);
        [DllImport("kernel32")] static extern bool VirtualFreeEx(IntPtr h, IntPtr at, IntPtr size, int type);
        [DllImport("kernel32")] static extern IntPtr VirtualQueryEx(IntPtr h, IntPtr at, out Region info, IntPtr size);

        [StructLayout(LayoutKind.Sequential)]
        struct Region { public long Base, AllocBase; public int AllocProtect, Pad; public long Size; public int State, Protect, Type, Pad2; }

        readonly IntPtr handle; readonly Process process; readonly long image; readonly int imageSize;
        long entry, original, block;

        Game(Process p, IntPtr h, ProcessModule m) { process = p; handle = h; image = m.BaseAddress.ToInt64(); imageSize = m.ModuleMemorySize; }

        public static Game Open(bool write)
        {
            var name = Environment.GetEnvironmentVariable("PINGU_PROCESS") ?? "BlackOps3"; // the tests use a stand-in
            var all = Process.GetProcessesByName(name);
            if (all.Length == 0) throw new BuildError("Black Ops III is not running.");
            foreach (var p in all) // a hung copy can stay listed after it is closed
            {
                var h = OpenProcess(write ? 0x0438 : 0x0410, false, p.Id);
                if (h == IntPtr.Zero) continue;
                try { return new Game(p, h, p.MainModule); }
                catch (Win32Exception) { CloseHandle(h); }
                catch (InvalidOperationException) { CloseHandle(h); }
            }
            throw new BuildError("Black Ops III is listed as running but cannot be opened. Close it fully and start it again.\n" +
                                 "If Steam still says it is running after that, restart the PC.");
        }

        byte[] Read(long at, int size)
        {
            var buf = new byte[size]; IntPtr done;
            if (at <= 0 || !ReadProcessMemory(handle, new IntPtr(at), buf, new IntPtr(size), out done) || done.ToInt64() != size) return null;
            return buf;
        }

        void Write(long at, byte[] data)
        {
            IntPtr done;
            if (!WriteProcessMemory(handle, new IntPtr(at), data, new IntPtr(data.Length), out done) || done.ToInt64() != data.Length)
                throw new BuildError("Could not write to the game (Windows error " + Marshal.GetLastWin32Error() + ").");
        }

        bool NameIs(long at, string wanted, bool startOnly)
        {
            var b = Read(at, wanted.Length + (startOnly ? 0 : 1));
            return b != null && Encoding.ASCII.GetString(b).TrimEnd('\0').Replace('\\', '/')
                .Equals(wanted, StringComparison.OrdinalIgnoreCase) && (startOnly || b[wanted.Length] == 0);
        }

        /// <summary>The entries if this really is the script list, otherwise null.</summary>
        byte[] Entries(byte[] header, int o)
        {
            var list = BitConverter.ToInt64(header, o); var count = BitConverter.ToInt32(header, o + 20);
            if (BitConverter.ToInt32(header, o + 8) != EntrySize || count < 1 || count > 20000 || list < 0x10000 || list > 0x7FFFFFFFFFFF) return null;
            var entries = Read(list, count * EntrySize);
            if (entries == null) return null;
            var valid = 0;
            for (var i = 0; i < count && valid < 3; i++)
            {
                var script = Read(BitConverter.ToInt64(entries, i * EntrySize + 16), 4);
                if (script == null || script[0] != 0x80 || script[1] != 'G' || script[2] != 'S' || script[3] != 'C') continue;
                if (NameIs(BitConverter.ToInt64(entries, i * EntrySize), "scripts/", true)) valid++;
            }
            return valid >= 3 ? entries : null;
        }

        byte[] FindPool(out long list)
        {
            var known = Read(image + KnownPool, 32); byte[] entries;
            if (known != null && (entries = Entries(known, 0)) != null) { list = BitConverter.ToInt64(known, 0); return entries; }
            Console.WriteLine("The script list is not in its usual place. Searching for it...");
            Region r; const int step = 1 << 20;
            for (var at = image; at < image + imageSize; at = r.Base + r.Size)
            {
                if (VirtualQueryEx(handle, new IntPtr(at), out r, new IntPtr(Marshal.SizeOf(typeof(Region)))) == IntPtr.Zero) break;
                if (r.State != 0x1000 || (r.Protect & 0xCC) == 0 || (r.Protect & 0x100) != 0) continue; // writable only
                for (long p = r.Base; p < r.Base + r.Size; p += step)
                {
                    var b = Read(p, (int)Math.Min(step + 32, r.Base + r.Size - p));
                    if (b == null) continue;
                    for (var o = 0; o + 32 <= b.Length; o += 8)
                        if (BitConverter.ToInt32(b, o + 8) == EntrySize && (entries = Entries(b, o)) != null)
                        {
                            Console.WriteLine("Found it at BlackOps3.exe+0x" + (p + o - image).ToString("X"));
                            list = BitConverter.ToInt64(b, o); return entries;
                        }
                }
            }
            throw new BuildError("Could not find the game's script list. If the game is still starting, wait for the menu and try again.");
        }

        /// <summary>Finds the script to replace. Changes nothing.</summary>
        public void Find(string target)
        {
            long list; var entries = FindPool(out list);
            bool zombies = false, multiplayer = false; entry = 0;
            for (var i = 0; i < entries.Length; i += EntrySize)
            {
                var name = BitConverter.ToInt64(entries, i);
                if (!zombies && NameIs(name, "scripts/zm/", true)) zombies = true;
                if (!multiplayer && NameIs(name, "scripts/mp/", true)) multiplayer = true;
                if (entry == 0 && NameIs(name, target, false)) { entry = list + i; original = BitConverter.ToInt64(entries, i + 16); }
            }
            Mode = zombies ? PinguCompiler.Mode.Zombies : multiplayer ? PinguCompiler.Mode.Multiplayer : "";
            if (entry == 0) throw new BuildError(target + " is not loaded. Go to the lobby of the mode you want and try again.");
            var magic = Read(original, 8);
            if (magic == null || BitConverter.ToInt64(magic, 0) != BitConverter.ToInt64(Magic, 0))
                throw new BuildError(target + " is listed but is not a valid script. Nothing was changed.");
            Region r;
            AlreadyReplaced = VirtualQueryEx(handle, new IntPtr(original), out r, new IntPtr(Marshal.SizeOf(typeof(Region)))) != IntPtr.Zero && r.AllocBase == original;
        }

        /// <summary>Which mode's scripts the game has loaded.</summary>
        public string Mode { get; private set; }

        /// <summary>The game keeps its scripts inside bigger blocks. One that is a block of its own was put there by an injector.</summary>
        public bool AlreadyReplaced { get; private set; }

        public void Inject(string target, byte[] script)
        {
            Find(target);
            var data = (byte[])script.Clone();
            Array.Copy(Read(original + 8, 4), 0, data, 8, 4); // the game expects the original's checksum
            block = VirtualAllocEx(handle, IntPtr.Zero, new IntPtr(data.Length), 0x3000, 4).ToInt64();
            if (block == 0) throw new BuildError("Could not reserve memory in the game (Windows error " + Marshal.GetLastWin32Error() + ").");
            Write(block, data);
            Write(entry + 16, BitConverter.GetBytes(block)); // last step: point the game at it
        }

        /// <summary>Puts the original script back. False if the game has closed or has since loaded something else there.</summary>
        public bool Restore()
        {
            if (block == 0 || process.HasExited) return false;
            var now = Read(entry + 16, 8);
            if (now == null || BitConverter.ToInt64(now, 0) != block) return false;
            Write(entry + 16, BitConverter.GetBytes(original));
            VirtualFreeEx(handle, new IntPtr(block), IntPtr.Zero, 0x8000);
            block = 0; return true;
        }

        /// <summary>The game's window, or zero.</summary>
        public IntPtr Window { get { process.Refresh(); return process.HasExited ? IntPtr.Zero : process.MainWindowHandle; } }

        public void Dispose() { CloseHandle(handle); }
    }
}
