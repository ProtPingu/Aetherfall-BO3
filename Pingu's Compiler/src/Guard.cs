using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;

namespace PinguCompiler
{
    /// <summary>Checks that the program's own files and compiled menus are what they should be.</summary>
    static class Guard
    {
        // The engine files this program was made with (SHA-256).
        static readonly Dictionary<string, string> Engine = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
        {
            { "Ionic.Zip.dll", "3b3e541682e48f3fd2872f85a06278da2f3e7877ee956da89b90d732a1eaa0bd" },
            { "Irony.dll", "478bbd56ca1763ac23938919d7c680d7ce734320da83e9147a3a9de324a1b999" },
            { "T7CompilerLib.dll", "d8419bd128b2807955a162b2112c395e2890151d3b20a94419676ddd8284490b" },
            { "T89CompilerLib.dll", "116fc436f61fa5651d771757071409fe32703986bfbd185f799f57cda8e226b3" },
            { "TreyarchCompiler.dll", "73f9872a51c477ddf38fb7baa8677c0e00b3424456110cd9c52aa983b5a35bd8" },
            { "t7pcv2.db", "e4e5a60e3240166c3adf53c899c77f73d95c3992adf10575aa32130342570dcc" }
        };
        const string Fresh = "\nNothing was run. Replace the program with a fresh copy.";

        public static string Hash(byte[] data)
        {
            using (var sha = SHA256.Create()) return BitConverter.ToString(sha.ComputeHash(data)).Replace("-", "").ToLowerInvariant();
        }

        /// <summary>Stops if a file in bin was changed, is missing, or is a program file that does not belong there.</summary>
        public static void CheckEngine(string bin)
        {
            foreach (var f in Engine)
            {
                var path = Path.Combine(bin, f.Key);
                if (!File.Exists(path)) throw new BuildError("A program file is missing: " + path + "\nNothing was run. Run \"Get engine files.cmd\" in the program's folder, which gets it.");
                if (Hash(File.ReadAllBytes(path)) != f.Value) throw new BuildError("A program file was changed or is damaged: " + path + Fresh);
            }
            foreach (var path in Directory.GetFiles(bin))
            {
                var name = Path.GetFileName(path);
                if (Regex.IsMatch(name, @"\.(dll|exe|config|manifest|local)$", RegexOptions.IgnoreCase) && !Engine.ContainsKey(name) && !name.Equals("pingu.exe", StringComparison.OrdinalIgnoreCase))
                    throw new BuildError("There is a file in the program's folder that does not belong to it: " + path + "\nNothing was run. Delete it if you did not put it there.");
            }
        }

        /// <summary>For the window: also checks pingu.exe, whose hash rebuild.cmd stores inside the window's own program.</summary>
        public static void CheckCompiler(string exe)
        {
            CheckEngine(Path.GetDirectoryName(exe)); var wanted = "";
            using (var s = typeof(Guard).Assembly.GetManifestResourceStream("pingu.sha256"))
                if (s != null) using (var r = new StreamReader(s)) wanted = Regex.Match(r.ReadToEnd().Replace(" ", ""), @"(?m)^[0-9a-fA-F]{64}\r?$").Value.Trim().ToLowerInvariant();
            if (!File.Exists(exe)) throw new BuildError("A program file is missing: " + exe + Fresh);
            if (Hash(File.ReadAllBytes(exe)) != wanted) throw new BuildError("A program file was changed or is damaged: " + exe + Fresh);
        }

        // ---- compiled menus ----

        /// <summary>Writes a compiled menu and its checksum, which sits next to it in the usual sha256sum format.</summary>
        public static void Save(string path, byte[] data)
        {
            Replace(path, data); Replace(path + ".sha256", Encoding.ASCII.GetBytes(Hash(data) + " *" + Path.GetFileName(path) + "\n"));
        }

        /// <summary>Makes a new file in place of the old one. Writing into the old one could follow a link to somewhere else.</summary>
        static void Replace(string path, byte[] data)
        {
            var temp = path + ".new"; File.Delete(temp);
            using (var f = new FileStream(temp, FileMode.CreateNew, FileAccess.Write)) f.Write(data, 0, data.Length);
            File.Delete(path); File.Move(temp, path);
        }

        /// <summary>The checksum stored next to a compiled menu. Null if there is none.</summary>
        public static string Recorded(string path)
        {
            path += ".sha256"; if (!File.Exists(path) || new FileInfo(path).Length > 4096) return null;
            var m = Regex.Match(File.ReadAllText(path), @"^[0-9a-fA-F]{64}\b"); return m.Success ? m.Value.ToLowerInvariant() : null;
        }

        // ---- what a menu does ----

        // Game functions that change things saved with the player's account.
        static readonly string[] Account =
        {
            "uploadstats", "uploadleaderboards", "adddstat", "setdstat", "addplayerstat", "addplayerstatwithgametype", "addweaponstat",
            "addrankxp", "addrankxpvalue", "setrank", "giveachievement", "reportlootreward"
        };

        /// <summary>The account functions that a compiled script calls by name.</summary>
        public static List<string> AccountCalls(byte[] d)
        {
            var wanted = Account.ToDictionary(NameHash); var found = new List<string>();
            long at = BitConverter.ToUInt32(d, 0x24); var count = BitConverter.ToUInt16(d, 0x3C);
            for (var i = 0; i < count; i++)
            {
                if (at + 12 > d.Length) throw new BuildError("The compiled script is damaged.");
                string name; if (wanted.TryGetValue(BitConverter.ToUInt32(d, (int)at), out name) && !found.Contains(name)) found.Add(name);
                at += 12 + 4 * BitConverter.ToUInt16(d, (int)at + 8);
            }
            return found;
        }

        static uint NameHash(string name)
        {
            unchecked { var v = 0x4B9ACE2Fu; foreach (var c in name) v = (c ^ v) * 0x1000193u; return v * 0x1000193u; }
        }
    }
}
