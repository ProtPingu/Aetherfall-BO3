using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using PinguCompiler;

/// <summary>Tests for the source passes, and for injection against a stand-in process, so the game is never touched.</summary>
static class Tests
{
    [DllImport("kernel32")] static extern bool VirtualProtect(IntPtr at, IntPtr size, int protect, out int old);
    const string Target = "scripts/shared/duplicaterender_mgr.gsc";
    static int failed, passed; static readonly object dirLock = new object();

    static void Check(string name, bool ok, string detail = "")
    {
        lock (dirLock) { if (ok) passed++; else failed++; }
        Console.WriteLine((ok ? "ok    " : "FAIL  ") + name + (ok ? "" : "  " + detail));
    }

    [STAThread]
    static int Main(string[] args)
    {
        // First of all, so that no test can ever find the real game, whichever tests are run.
        Environment.SetEnvironmentVariable("PINGU_PROCESS", "pingu-no-such-game");
        if (args.Length == 2 && args[0] == "window") return WindowTests.Child(args[1]);
        if (args.Length > 0) return StandIn(args[0]);
        var dir = Path.Combine(Path.GetTempPath(), "pingu-tests-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(dir);
        try
        {
            var window = new System.Threading.Thread(() => WindowTests.Run(dir, Check)); window.Start(); // has its own process, so it can run alongside
            try { SourceTests(dir); SecurityTests(dir); ModeTests(dir); InjectTests(dir); } finally { window.Join(); }
        }
        finally { Directory.Delete(dir, true); }
        Console.WriteLine("{0} passed, {1} failed", passed, failed);
        return failed == 0 ? 0 : 1;
    }

    static Source Make(string dir, string text)
    {
        var d = Path.Combine(dir, Guid.NewGuid().ToString("N")); Directory.CreateDirectory(d);
        File.WriteAllText(Path.Combine(d, "a.gsc"), text); return Source.Load(d);
    }

    static string Squash(string s) { return string.Join(" ", s.Split(new[] { ' ', '\n' }, StringSplitOptions.RemoveEmptyEntries)); }

    static void Cond(string dir, string name, string text, string expected, params string[] symbols)
    {
        var s = Make(dir, text); var lines = s.Text.Count(c => c == '\n'); s.Conditionals(symbols);
        Check(name, Squash(s.Text) == expected && s.Text.Count(c => c == '\n') == lines, "got: " + Squash(s.Text));
    }

    static void Syntax(string dir, string name, string text, string expected)
    {
        var s = Make(dir, text); var lines = s.Text.Count(c => c == '\n'); s.ModToolsSyntax();
        Check(name, Squash(s.Text) == expected && s.Text.Count(c => c == '\n') == lines, "got: " + Squash(s.Text));
    }

    static void Fails(string name, string part, Action act)
    {
        try { act(); Check(name, false, "no error"); }
        catch (BuildError e) { Check(name, e.Message.Contains(part), "got: " + e.Message); }
    }

    static void SourceTests(string dir)
    {
        Cond(dir, "ifdef on", "#ifdef ZM\na\n#else\nb\n#endif\nc", "a c", "zm");
        Cond(dir, "ifdef off", "#ifdef ZM\na\n#else\nb\n#endif\nc", "b c");
        Cond(dir, "ifndef", "#ifndef ZM\na\n#endif\nc", "a c");
        Cond(dir, "nested inside off", "#ifdef X\na\n#ifdef ZM\nb\n#else\nc\n#endif\nd\n#else\ne\n#endif\nf", "e f", "zm");
        Cond(dir, "nested inside on", "#ifdef ZM\na\n#ifdef X\nb\n#else\nc\n#endif\nd\n#else\ne\n#endif\nf", "a c d f", "zm");
        Cond(dir, "directives in comments and strings", "// #ifdef X\nx=\"#ifdef X\";", "// #ifdef X x=\"#ifdef X\";");
        Fails("unclosed ifdef", "a.gsc(2,1)", () => Make(dir, "a\n#ifdef X\nb").Conditionals(new string[0]));
        Fails("stray endif", "without an #ifdef", () => Make(dir, "#endif\nb").Conditionals(new string[0]));
        Syntax(dir, "&func", "f(){ a=&g; h(&x, &u::v); return &g; [[ &g ]](); }", "f(){ a=::g; h(::x, u::v); return ::g; [[ ::g ]](); }");
        Syntax(dir, "binary & kept", "f(){ a=b & c; d=(b)&c; e=b[0]&c; if(a && b){} a&=c; }", "f(){ a=b & c; d=(b)&c; e=b[0]&c; if(a && b){} a&=c; }");
        Syntax(dir, "&\"ISTRING\" kept", "f(){ a=&\"X\"; }", "f(){ a=&\"X\"; }");
        Syntax(dir, "#define", "#define A 5\n#define B = 6;\n#define C (1,2,3)\nf(){}", "#define A = 5; #define B = 6; #define C = (1,2,3); f(){}");
        Syntax(dir, "private", "function private f(){} g(){ private = 1; }", "function f(){} g(){ private = 1; }");
        Syntax(dir, "#precache", "#precache( \"a\", \"b\" );\nf(){}", "f(){}");
        Syntax(dir, "#using", "#using scripts/a/b;\n#using scripts\\c;\nf(){}", "#include scripts/a/b; #include scripts\\c; f(){}");
        Fails("macro rejected", "macros", () => Make(dir, "#define A(x) x\nf(){}").ModToolsSyntax());
        Fails("duplicate function", "a.gsc(3,1)", () => Make(dir, "f(){}\n\nF(a){}").CheckDuplicates());
        Make(dir, "f(){ g(); if(a){} g(); }\ng(){}\ndetour x<scripts\\a.gsc>::g(){}").CheckDuplicates(); Check("no false duplicates", true);
        var own = Path.Combine(dir, "own"); Directory.CreateDirectory(own);
        File.WriteAllText(Path.Combine(own, "a.gsc"), "f(){}"); File.WriteAllBytes(Path.Combine(own, "compiled.gscc"), Game.Magic);
        Check("own output is not read as source", Source.Load(own).Text == "f(){}\n");
        Fails("unclosed string", "a.gsc(2,3)", () => Make(dir, "f\na=\"b;\n").Scan());
        Fails("unclosed comment", "a.gsc(1,2)", () => Make(dir, "f/* b;\n").Scan());
    }

    static string Conf(string dir, string conf)
    {
        var d = Path.Combine(dir, Guid.NewGuid().ToString("N"), "menu"); Directory.CreateDirectory(Path.Combine(d, "scripts"));
        File.WriteAllText(Path.Combine(d, "scripts", "a.gsc"), "f(){ uploadstats(); return 1; }"); File.WriteAllText(Path.Combine(d, "gsc.conf"), conf); return d;
    }

    static int Pingu(string bin, string args, out string said)
    {
        using (var p = Process.Start(new ProcessStartInfo(Path.Combine(bin, "pingu.exe"), args) { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true }))
        { said = p.StandardOutput.ReadToEnd(); p.WaitForExit(); return p.ExitCode; }
    }

    static void SecurityTests(string dir)
    {
        foreach (var bad in new[] { @"..\escaped", "../escaped", @"C:\escaped", @"sub\x", @"\\host\share\x", "a:b", "..", "", "nul", "con.x" })
            Fails("output name blocked: " + bad, "Blocked", () => Project.Load(Conf(dir, "file=" + bad)));
        foreach (var bad in new[] { "..", @"..\menu2", @"C:\Windows", @"\\host\share", "//host/share", "scripts/../..", "a|b" })
            Fails("script folder blocked: " + bad, "Blocked", () => Project.Load(Conf(dir, "scriptlocation=" + bad)));
        foreach (var fine in new[] { "scripts", @".\scripts\", ".", "scripts/../scripts" }) Check("script folder allowed: " + fine, Directory.Exists(Project.Load(Conf(dir, "scriptlocation=" + fine)).Scripts));
        Check("plain output name allowed", Project.Load(Conf(dir, "file=My menu v1.2")).Output == "My menu v1.2");

        var bin = Path.Combine(dir, "bin copy"); Directory.CreateDirectory(bin); string said;
        foreach (var f in Directory.GetFiles(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "..", "bin"))) File.Copy(f, Path.Combine(bin, Path.GetFileName(f)));
        var menu = Conf(dir, ""); var made = Path.Combine(menu, "compiled.gscc"); var build = "build \"" + menu + "\"";
        Check("untouched program builds", Pingu(bin, build, out said) == 0 && File.Exists(made), said);
        Check("account functions are pointed out", said.Contains("Careful") && said.Contains("uploadstats"), said);
        Check("checksum is right", Guard.Recorded(made) == Guard.Hash(File.ReadAllBytes(made)) && Pingu(bin, "verify \"" + made + "\"", out said) == 0, said);
        var b = File.ReadAllBytes(made); b[b.Length - 1] ^= 1; File.WriteAllBytes(made, b);
        Check("changed menu is noticed", Pingu(bin, "verify \"" + made + "\"", out said) == 1 && said.Contains("CHANGED"), said);

        var target = Path.Combine(dir, "precious.txt"); File.WriteAllText(target, "keep me"); File.Delete(made);
        if (CreateHardLink(made, target, IntPtr.Zero)) { Pingu(bin, build, out said); Check("a linked output file does not overwrite its target", File.ReadAllText(target) == "keep me" && new FileInfo(made).Length > 50, said); }
        else Check("could make a link", false);

        File.Delete(made);
        foreach (var name in new[] { "TreyarchCompiler.dll", "Irony.dll", "t7pcv2.db" })
        {
            var f = Path.Combine(bin, name); var was = File.ReadAllBytes(f); var now = (byte[])was.Clone(); now[now.Length / 2] ^= 1; File.WriteAllBytes(f, now);
            Check("one changed bit in " + name + " stops it", Pingu(bin, build, out said) == 1 && said.Contains("changed or is damaged") && !File.Exists(made), said);
            File.WriteAllBytes(f, was);
        }
        File.WriteAllText(Path.Combine(bin, "version.dll"), "x"); Fails("foreign dll is noticed", "does not belong", () => Guard.CheckCompiler(Path.Combine(bin, "pingu.exe"))); File.Delete(Path.Combine(bin, "version.dll"));
        Guard.CheckCompiler(Path.Combine(bin, "pingu.exe")); Check("real pingu.exe is accepted", true);
        File.AppendAllText(Path.Combine(bin, "pingu.exe"), "x"); Fails("changed pingu.exe is noticed", "changed or is damaged", () => Guard.CheckCompiler(Path.Combine(bin, "pingu.exe")));
    }

    [DllImport("kernel32", CharSet = CharSet.Unicode)] static extern bool CreateHardLink(string link, string target, IntPtr none);

    static void InjectTests(string dir)
    {
        var exe = Path.Combine(dir, "pingu-standin.exe"); File.Copy(typeof(Tests).Assembly.Location, exe);
        Fails("tests cannot see the real game", "not running", () => Game.Open(false));
        Environment.SetEnvironmentVariable("PINGU_PROCESS", "pingu-standin");
        Fails("game not running", "not running", () => Game.Open(false));
        var p = Process.Start(new ProcessStartInfo(exe, "standin") { UseShellExecute = false, RedirectStandardInput = true, RedirectStandardOutput = true });
        try
        {
            p.StandardOutput.ReadLine();
            Func<string> state = () => { p.StandardInput.WriteLine("state"); return p.StandardOutput.ReadLine(); };
            var before = state(); var script = new byte[4096];
            for (var i = 0; i < script.Length; i++) script[i] = (byte)(i * 7);
            Game.Magic.CopyTo(script, 0);
            using (var g = Game.Open(false)) { g.Find(Target); Check("finds a moved script list", true); Check("sees zombies scripts", g.Mode == Mode.Zombies, g.Mode); Check("game's own script is not taken for an injected one", !g.AlreadyReplaced); }
            Check("check changes nothing", state() == before);
            using (var g = Game.Open(true)) Fails("missing script", "not loaded", () => g.Inject("scripts/nope.gsc", script));
            Check("failed inject changes nothing", state() == before);
            using (var g = Game.Open(true))
            {
                g.Inject(Target, script);
                var want = (byte[])script.Clone(); BitConverter.GetBytes(0x11223302).CopyTo(want, 8);
                Check("script arrives with the original checksum", state() == "2:" + Convert.ToBase64String(want), state());
                using (var other = Game.Open(false)) { other.Find(Target); Check("notices a script that is already injected", other.AlreadyReplaced); }
                Check("restore", g.Restore() && state() == before);
                Check("second restore does nothing", !g.Restore() && state() == before);
            }
        }
        finally { if (!p.HasExited) { p.StandardInput.Close(); if (!p.WaitForExit(3000)) p.Kill(); } p.WaitForExit(); }
    }

    static void ModeTests(string dir)
    {
        Check("right mode is fine", Mode.Problem("mp", "mp") == null && Mode.Problem("zm", "zm") == null && Mode.Problem("", "mp") == null);
        Check("wrong mode is explained", Mode.Problem("zm", "mp").Contains("zombies menu, but the game is in multiplayer") && Mode.Problem("mp", "zm").Contains("multiplayer menu, but the game is in zombies"));
        Check("no lobby is explained", Mode.Problem("mp", "").Contains("multiplayer lobby") && Mode.Problem("", "").Contains("zombies or multiplayer lobby"));
        var bin = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "..", "bin"); string said;
        Func<string, string, string> modeOf = (conf, script) =>
        {
            var d = Conf(dir, conf); File.WriteAllText(Path.Combine(d, "scripts", "a.gsc"), script); Pingu(bin, "build \"" + d + "\"", out said);
            return Mode.Of(File.ReadAllBytes(Path.Combine(d, "compiled.gscc")), Project.Load(d).Symbols);
        };
        Check("mode from symbols", modeOf("symbols=serious,mp", "f(){}") == "mp" && modeOf("symbols=zm", "f(){}") == "zm" && modeOf("", "f(){}") == "" && modeOf("symbols=zm,mp", "f(){}") == "");
        Check("mode from scripts wins", modeOf("symbols=zm", "#include scripts\\mp\\_util;\nf(){}") == "mp");
        var fresh = Path.Combine(dir, "fresh mp"); var ok = Pingu(bin, "new \"" + fresh + "\" --mp", out said) == 0 && Pingu(bin, "build \"" + fresh + "\"", out said) == 0;
        Check("mp starter project builds", ok && Mode.Of(File.ReadAllBytes(Path.Combine(fresh, "compiled.gscc")), Project.Load(fresh).Symbols) == "mp" && File.ReadAllText(Path.Combine(fresh, "scripts", "main.gsc")).Contains("if(!menu_allowed())"), said);
        var zm = Path.Combine(dir, "fresh zm"); Check("zombies starter project builds", Pingu(bin, "new \"" + zm + "\"", out said) == 0 && Pingu(bin, "build \"" + zm + "\"", out said) == 0 && !File.ReadAllText(Path.Combine(zm, "scripts", "main.gsc")).Contains("menu_allowed"), said);

        // the command line, against stand-ins in each mode
        foreach (var kind in new[] { "mp", "none" })
        {
            var exe = Path.Combine(dir, "pingu-sm-" + kind + ".exe"); File.Copy(typeof(Tests).Assembly.Location, exe);
            var p = Process.Start(new ProcessStartInfo(exe, "standin-" + kind) { UseShellExecute = false, RedirectStandardInput = true, RedirectStandardOutput = true });
            try
            {
                p.StandardOutput.ReadLine(); Func<string> state = () => { p.StandardInput.WriteLine("state"); return p.StandardOutput.ReadLine(); }; var before = state();
                Func<string, string, int> inject = (d, more) =>
                {
                    var i = new ProcessStartInfo(Path.Combine(bin, "pingu.exe"), "inject \"" + d + "\" " + more) { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, RedirectStandardInput = true };
                    i.EnvironmentVariables["PINGU_PROCESS"] = "pingu-sm-" + kind;
                    using (var q = Process.Start(i)) { q.StandardInput.Close(); said = q.StandardOutput.ReadToEnd(); q.WaitForExit(); return q.ExitCode; }
                };
                Check(kind + ": zombies menu is refused", inject(zm, "") == 1 && said.Contains("Not injected") && state() == before, said);
                if (kind == "none") { Check("none: mp menu is refused", inject(fresh, "") == 1 && state() == before, said); continue; }
                Check("mp: mp menu goes in, with the reminder", inject(fresh, "") == 0 && said.Contains("It is in multiplayer") && said.Contains("Private and custom") && state() != before, said);
            }
            finally { p.StandardInput.Close(); if (!p.WaitForExit(3000)) p.Kill(); p.WaitForExit(); }
        }
    }

    /// <summary>Lays out a script list like the game's inside this program's own image.</summary>
    static int StandIn(string kind)
    {
        var m = Process.GetCurrentProcess().MainModule; var image = m.BaseAddress.ToInt64();
        var at = image + (m.ModuleMemorySize / 2 & ~0xFFF) + 0x3A8; int old; // inside the padding resource
        if (!VirtualProtect(new IntPtr(at & ~0xFFFL), new IntPtr(0x1000), 4, out old)) return 2;
        var names = new[] { kind == "standin-mp" ? "scripts/mp/_util.gsc" : kind == "standin-none" ? "scripts/core/_x.gsc" : "scripts/zm/_zm.gsc", "scripts/shared/util_shared.gsc", Target, "scripts/shared/duplicaterender_mgr.csc" };
        var list = Marshal.AllocHGlobal(names.Length * 24);
        for (var i = 0; i < names.Length; i++)
        {
            var s = Marshal.AllocHGlobal(4096); Marshal.Copy(new byte[4096], 0, s, 4096); Marshal.Copy(Game.Magic, 0, s, 8); Marshal.WriteInt32(s, 8, 0x11223300 + i);
            Marshal.WriteInt64(list, i * 24, Marshal.StringToHGlobalAnsi(names[i]).ToInt64()); Marshal.WriteInt64(list, i * 24 + 8, 4096); Marshal.WriteInt64(list, i * 24 + 16, s.ToInt64());
        }
        var h = new IntPtr(at); Marshal.WriteInt64(h, list.ToInt64()); Marshal.WriteInt32(h, 8, 24); Marshal.WriteInt32(h, 12, 0); Marshal.WriteInt32(h, 16, 0); Marshal.WriteInt32(h, 20, names.Length);
        Console.WriteLine("ready");
        while (Console.ReadLine() != null)
        {
            var b = new byte[4096]; Marshal.Copy(new IntPtr(Marshal.ReadInt64(list, 2 * 24 + 16)), b, 0, 4096);
            Console.WriteLine("2:" + Convert.ToBase64String(b));
        }
        return 0;
    }
}
