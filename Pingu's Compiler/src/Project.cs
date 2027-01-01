using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;

namespace PinguCompiler
{
    /// <summary>A script folder and the settings in its gsc.conf.</summary>
    class Project
    {
        public const string DefaultTarget = "scripts/shared/duplicaterender_mgr.gsc";
        public string Folder, Scripts, Output = "compiled", Target = DefaultTarget;
        public readonly List<string> Symbols = new List<string> { "BO3" };
        public readonly List<string> Warnings = new List<string>();

        public static Project Load(string folder)
        {
            var p = new Project { Folder = Path.GetFullPath(folder) };
            if (!Directory.Exists(p.Folder)) throw new BuildError("No such folder: " + p.Folder);
            var conf = Path.Combine(p.Folder, "gsc.conf");
            if (File.Exists(conf))
                foreach (var raw in File.ReadAllLines(conf))
                {
                    var line = raw.Trim(); var eq = line.IndexOf('=');
                    if (line.StartsWith("#") || eq < 1) continue;
                    var value = line.Substring(eq + 1).Trim();
                    switch (line.Substring(0, eq).Trim().ToLowerInvariant())
                    {
                        case "symbols": p.Symbols.AddRange(value.Split(',')); break;
                        case "script": p.Target = value.Replace('\\', '/').ToLowerInvariant(); break;
                        case "scriptlocation": p.Scripts = Inside(p.Folder, value); break;
                        case "file": p.Output = PlainName(value); break;
                        case "game":
                            if (!value.Equals("t7", StringComparison.OrdinalIgnoreCase))
                                throw new BuildError("gsc.conf says game=" + value + ". Pingu's Compiler only builds for Black Ops III (t7).");
                            break;
                        case "hot":
                            if (!value.Equals("none", StringComparison.OrdinalIgnoreCase))
                                p.Warnings.Add("gsc.conf: hot loading is not supported; ignored.");
                            break;
                    }
                }
            if (!p.Target.EndsWith(".gsc")) p.Target += ".gsc";
            if (p.Scripts == null)
                p.Scripts = Directory.Exists(Path.Combine(p.Folder, "scripts")) ? Path.Combine(p.Folder, "scripts") : p.Folder;
            if (!Directory.Exists(p.Scripts)) throw new BuildError("No such script folder: " + p.Scripts);
            return p;
        }

        // A menu from the internet brings its own gsc.conf, so its settings may not reach outside the menu's folder.
        static string Inside(string folder, string value)
        {
            string full;
            try { full = Path.GetFullPath(Path.Combine(folder, value)).TrimEnd('\\'); }
            catch (Exception e) { if (e is ArgumentException || e is NotSupportedException || e is PathTooLongException) full = ""; else throw; }
            if (!(full + "\\").StartsWith(folder.TrimEnd('\\') + "\\", StringComparison.OrdinalIgnoreCase))
                throw new BuildError("Blocked: gsc.conf says scriptlocation=" + value + ", which is outside the menu's own folder.");
            return full + (full.EndsWith(":") ? "\\" : "");
        }

        static string PlainName(string value)
        {
            if (value == "" || value.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0 || value.Trim('.') == "" ||
                System.Text.RegularExpressions.Regex.IsMatch(value, @"^(con|prn|aux|nul|com\d|lpt\d)(\.|$)", System.Text.RegularExpressions.RegexOptions.IgnoreCase))
                throw new BuildError("Blocked: gsc.conf says file=" + value + ". It can only be a plain file name, so that a menu cannot save outside its own folder.");
            return value;
        }
    }

    /// <summary>Zombies or multiplayer: what a menu is made for, and what the game has loaded. "" is either, or unknown.</summary>
    static class Mode
    {
        public const string Zombies = "zm", Multiplayer = "mp";

        public static string Name(string mode) { return mode == Zombies ? "zombies" : mode == Multiplayer ? "multiplayer" : "zombies or multiplayer"; }

        /// <summary>The scripts a menu uses say it best. Otherwise a symbol in gsc.conf can.</summary>
        public static string Of(byte[] script, IEnumerable<string> symbols)
        {
            var paths = CompiledScript.Paths(script).Select(x => x.ToLowerInvariant()).ToList();
            var s = symbols.Select(x => x.Trim().ToLowerInvariant()).ToList();
            bool zm = paths.Any(x => x.StartsWith("scripts/zm/")), mp = paths.Any(x => x.StartsWith("scripts/mp/"));
            if (!zm && !mp) { zm = s.Contains(Zombies); mp = s.Contains(Multiplayer); }
            return zm == mp ? "" : zm ? Zombies : Multiplayer;
        }

        /// <summary>Why this menu does not fit what the game has loaded. Null if it does.</summary>
        public static string Problem(string menu, string game)
        {
            if (game == "") return "The game has no " + Name(menu) + " scripts loaded. Go to the " + Name(menu) + " lobby first, or the menu will probably crash the game.";
            if (menu == "" || menu == game) return null;
            return "This is a " + Name(menu) + " menu, but the game is in " + Name(game) + ". It will probably crash the game.";
        }
    }

    /// <summary>A script that is already compiled.</summary>
    class CompiledScript
    {
        public byte[] Data; public string Target = Project.DefaultTarget, Mode = "";

        public static bool Is(string file)
        {
            var start = new byte[4];
            using (var f = File.OpenRead(file)) if (f.Read(start, 0, 4) < 4) return false;
            return start.SequenceEqual(Game.Magic.Take(4)) || Encoding.ASCII.GetString(start) == "GSIC";
        }

        public static CompiledScript Load(string file)
        {
            var d = File.ReadAllBytes(file); var s = new CompiledScript { Data = d };
            if (d.Length > 4 && Encoding.ASCII.GetString(d, 0, 4) == "GSIC")
                throw new BuildError("This script uses detours. Those need T7 Compiler's in-game runtime, which was made for the old\n" +
                                     "game version, so it cannot be injected.");
            if (d.Length < 0x50 || !d.Take(8).SequenceEqual(Game.Magic))
                throw new BuildError(file + " is not a compiled Black Ops III script.");
            var name = Text(d, BitConverter.ToUInt32(d, 0x34)).Replace('\\', '/').ToLowerInvariant();
            if (name.StartsWith("scripts/") && name.EndsWith(".gsc")) s.Target = name;
            CheckPaths(d); s.Mode = PinguCompiler.Mode.Of(d, new string[0]);
            return s;
        }

        public static List<string> Paths(byte[] d)
        {
            var list = new List<string>(); long table = BitConverter.ToUInt32(d, 0xC);
            if (table + d[0x44] * 4 > d.Length) throw new BuildError("The compiled script is damaged.");
            for (var i = 0; i < d[0x44]; i++) list.Add(Text(d, BitConverter.ToUInt32(d, (int)table + i * 4)));
            return list;
        }

        /// <summary>The game crashes on a script path it cannot find, so stop anything that cannot be one.</summary>
        public static void CheckPaths(byte[] d)
        {
            foreach (var path in Paths(d))
                if (!System.Text.RegularExpressions.Regex.IsMatch(path, @"^scripts/[\w/.\-]+$"))
                    throw new BuildError("Not injected, because it would crash the game: the script asks for \"" + path + "\".\n" +
                                         "Check the #include and #using lines. Each needs a path like scripts/zm/_zm");
        }

        static string Text(byte[] d, uint at)
        {
            if (at >= d.Length) return "";
            var end = Array.IndexOf(d, (byte)0, (int)at);
            return Encoding.ASCII.GetString(d, (int)at, (end < 0 ? d.Length : end) - (int)at);
        }
    }
}
