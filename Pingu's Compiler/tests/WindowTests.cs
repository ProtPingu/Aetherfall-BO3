using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using PinguCompiler;

/// <summary>Clicks through the real window, on a separate Windows desktop so that nothing shows on screen.</summary>
static class WindowTests
{
    [DllImport("user32", CharSet = CharSet.Unicode)] static extern IntPtr CreateDesktop(string name, IntPtr a, IntPtr b, int flags, uint access, IntPtr c);
    [DllImport("kernel32", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool CreateProcess(string app, StringBuilder command, IntPtr a, IntPtr b, bool inherit, int flags, IntPtr env, string dir, ref Startup start, out Started made);
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct Startup { public int Size; public string R, Desktop, Title; public int X, Y, W, H, Cw, Ch, Fill, Flags; public short Show, R2; public IntPtr R3, In, Out, Err; }
    [StructLayout(LayoutKind.Sequential)] struct Started { public IntPtr Process, Thread; public int Pid, Tid; }
    [DllImport("user32", CharSet = CharSet.Unicode)] static extern IntPtr FindWindow(string cls, string title);
    [DllImport("user32")] static extern bool PostMessage(IntPtr window, int message, IntPtr w, IntPtr l);
    [DllImport("user32")] static extern IntPtr SendMessage(IntPtr window, int message, IntPtr w, IntPtr l);
    [DllImport("user32", CharSet = CharSet.Unicode)] static extern bool SetWindowText(IntPtr window, string text);
    [DllImport("user32")] static extern bool PrintWindow(IntPtr window, IntPtr dc, int flags);
    [DllImport("user32")] static extern bool SetProcessDPIAware();

    public static void Run(string dir, Action<string, bool, string> check)
    {
        var name = "pingu-tests-" + Process.GetCurrentProcess().Id; var results = Path.Combine(dir, "window.txt");
        CreateDesktop(name, IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
        var start = new Startup { Desktop = name }; start.Size = Marshal.SizeOf(start); Started made;
        var exe = typeof(WindowTests).Assembly.Location;
        if (!CreateProcess(exe, new StringBuilder("\"" + exe + "\" window \"" + dir + "\""), IntPtr.Zero, IntPtr.Zero, false, 0x08000000, IntPtr.Zero, null, ref start, out made))
        { check("window tests start", false, "Windows error " + Marshal.GetLastWin32Error()); return; }
        using (var p = Process.GetProcessById(made.Pid))
            if (!p.WaitForExit(50000)) { p.Kill(); p.WaitForExit(); check("window tests finish", false, "stuck"); }
        foreach (var line in File.Exists(results) ? File.ReadAllLines(results) : new string[0])
        { var f = line.Split('\t'); check(f[1], f[0] == "ok", f[2]); }
        check("window tests ran to the end", File.Exists(results) && File.ReadAllText(results).Contains("\tend\t"), "");
    }

    /// <summary>The other side: runs in its own process on the separate desktop.</summary>
    public static int Child(string dir)
    {
        var results = Path.Combine(dir, "window.txt");
        Action<string, bool, string> note = (n, ok, d) => File.AppendAllText(results, (ok ? "ok" : "no") + "\t" + n + "\t" + d.Replace("\r", "").Replace('\n', '|').Replace('\t', ' ') + "\n");
        try { SetProcessDPIAware(); Application.EnableVisualStyles(); Click(dir, note); note("end", true, ""); }
        catch (Exception e) { note("no crash", false, e.ToString()); }
        return 0;
    }

    static T Find<T>(Control c, Func<T, bool> f) where T : Control
    {
        foreach (Control x in c.Controls) { var t = x as T; if (t != null && f(t)) return t; var r = Find(x, f); if (r != null) return r; }
        return null;
    }

    static void Click(MenuWindow w, string text)
    {
        var b = Find<Button>(w, x => x.Text.Replace("&", "") == text);
        if (!b.Enabled) throw new Exception(text + " is disabled");
        b.PerformClick(); Wait(w);
    }

    static void Wait(MenuWindow w)
    {
        var s = Stopwatch.StartNew();
        do { Application.DoEvents(); Thread.Sleep(10); } while (w.Busy && s.ElapsedMilliseconds < 15000);
        Application.DoEvents();
    }

    static void Pause(int ms) { var s = Stopwatch.StartNew(); while (s.ElapsedMilliseconds < ms) { Application.DoEvents(); Thread.Sleep(10); } }
    [DllImport("user32")] static extern int GetWindowLong(IntPtr window, int what);

    static void Shot(Form w, string name)
    {
        var to = Environment.GetEnvironmentVariable("PINGU_SHOTS"); if (to == null) return;
        w.Refresh(); Application.DoEvents();
        using (var b = new Bitmap(w.Width, w.Height)) using (var g = Graphics.FromImage(b))
        { var dc = g.GetHdc(); PrintWindow(w.Handle, dc, 2); g.ReleaseHdc(dc); b.Save(Path.Combine(to, name + ".png")); }
    }

    static string Project(string dir, string name, string script)
    {
        var p = Path.Combine(dir, "menus", name); Directory.CreateDirectory(Path.Combine(p, "scripts"));
        File.WriteAllText(Path.Combine(p, "gsc.conf"), "game=t7\n"); File.WriteAllText(Path.Combine(p, "scripts", "main.gsc"), script);
        return p;
    }

    static void Click(string dir, Action<string, bool, string> check)
    {
        var home = Path.Combine(dir, "Pingu's home"); Directory.CreateDirectory(Path.Combine(home, "bin"));
        foreach (var f in Directory.GetFiles(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "..", "bin"))) File.Copy(f, Path.Combine(home, "bin", Path.GetFileName(f)));
        var good = Project(dir, "Zombies Menu", "#using scripts/codescripts/struct;\n#include scripts\\shared\\util_shared;\nf()\n{\n    return 1;\n}\n"); var bad = Project(dir, "Broken \u00E9 Menu", "f()\n{\n    a = 1\n    b = 2;\n}\n");
        var savedFile = Path.Combine(home, "saved menus.txt"); string pick = null;
        Func<MenuWindow> make = () =>
        {
            var n = new MenuWindow(home); n.PickFolder = n.PickFile = () => pick; n.Ask = x => { throw new Exception("unexpected question: " + x); };
            n.Show(); Application.DoEvents(); return n;
        };
        var w = make(); var list = Find<ListView>(w, x => true); var log = Find<RichTextBox>(w, x => true);
        Func<string, bool> said = x => log.Text.Contains(x);
        Shot(w, "1-empty");
        check("nothing to inject at first", !Find<Button>(w, x => x.Text == "&Inject").Enabled, "");
        pick = null; Click(w, "Add folder..."); check("cancelled picker adds nothing", list.Items.Count == 0, "");
        pick = good; Click(w, "Add folder..."); check("added folder is listed and saved", list.Items.Count == 1 && File.ReadAllText(savedFile).Contains("Zombies Menu\t" + good), log.Text);
        pick = Path.Combine(good, "scripts"); Click(w, "Add folder..."); check("its scripts folder is the same menu", list.Items.Count == 1 && said("already in your list"), log.Text);
        var none = Path.Combine(dir, "menus", "nothing"); Directory.CreateDirectory(none);
        pick = none; Click(w, "Add folder..."); check("folder without scripts is refused", list.Items.Count == 1 && said("no .gsc scripts"), log.Text);
        pick = Path.Combine(good, "scripts", "main.gsc"); Click(w, "Add compiled file..."); check("source file is refused", list.Items.Count == 1 && said("not a compiled one"), log.Text);

        Click(w, "Build only"); check("build", said("Build finished.") && File.Exists(Path.Combine(good, "compiled.gscc")), log.Text);
        var paths = string.Join(",", CompiledScript.Paths(File.ReadAllBytes(Path.Combine(good, "compiled.gscc"))).OrderBy(x => x));
        check("compiled script asks only for real scripts", paths == "scripts/codescripts/struct,scripts/shared/util_shared", paths);
        var ready = Path.Combine(dir, "menus", "Ready Made.gsc"); File.Copy(Path.Combine(good, "compiled.gscc"), ready);
        pick = ready; Click(w, "Add compiled file..."); check("compiled file is added", list.Items.Count == 2, log.Text);
        var crash = Path.Combine(dir, "menus", "Crash.gscc"); var bytes = File.ReadAllBytes(ready);
        bytes[Encoding.ASCII.GetString(bytes).IndexOf("scripts/shared/util")] = (byte)'#'; File.WriteAllBytes(crash, bytes);
        pick = crash; Click(w, "Add compiled file..."); Click(w, "Inject"); check("script with a bad path is stopped", said("it would crash the game"), log.Text);
        Click(w, "Remove");
        pick = bad; Click(w, "Add folder..."); Click(w, "Build only");
        check("build error names the file and line", said(Path.Combine(bad, "scripts", "main.gsc") + "(4,5): error") && said("Build failed."), log.Text);

        Click(w, "Inject"); check("broken menu is not injected", !Find<Button>(w, x => x.Text == "&Restore original").Enabled, log.Text);
        list.Items[0].Selected = true; Application.DoEvents(); Click(w, "Inject"); check("game not open", said("not running"), log.Text);

        var exe = Path.Combine(dir, "pingu-window-standin.exe"); File.Copy(typeof(WindowTests).Assembly.Location, exe);
        Environment.SetEnvironmentVariable("PINGU_PROCESS", "pingu-window-standin");
        var p = Process.Start(new ProcessStartInfo(exe, "standin") { UseShellExecute = false, RedirectStandardInput = true, RedirectStandardOutput = true });
        try
        {
            p.StandardOutput.ReadLine();
            Func<string> state = () => { p.StandardInput.WriteLine("state"); return p.StandardOutput.ReadLine(); };
            var before = state();
            list.Items[0].Selected = true; Application.DoEvents(); Click(w, "Inject"); var first = state();
            check("no message when the game has no window", !Application.OpenForms.OfType<GameMessage>().Any(), "");
            check("inject project", first != null && first != before && said("Injected Zombies Menu"), log.Text); Shot(w, "2-injected");
            Click(w, "Restore original"); check("restore", state() == before && said("Original script restored."), log.Text);
            list.Items[1].Selected = true; Application.DoEvents(); Click(w, "Inject"); check("inject compiled file", state() == first && said("Injected Ready Made"), log.Text);
            Click(w, "Inject"); Click(w, "Restore original");
            // the message on top of the game; a plain window plays the game
            using (var fake = new Form { Text = "fake game", FormBorderStyle = FormBorderStyle.None, StartPosition = FormStartPosition.Manual, Bounds = new Rectangle(40, 30, 1100, 500), BackColor = Color.DarkOliveGreen })
            {
                fake.Show(); fake.Activate(); w.GameWindow = g => fake.Handle; Click(w, "Inject"); var m = Application.OpenForms.OfType<GameMessage>().Single();
                Pause(700); check("message shows over the game", m.Visible && m.Opacity > 0.9 && Math.Abs(m.Left + m.Width / 2 - fake.Left - fake.Width / 2) <= 1 && m.Top > fake.Top && m.Bottom < fake.Bottom, m.Bounds + " " + m.Opacity);
                check("message does not take the focus or clicks", !m.Focused && Form.ActiveForm != m && (GetWindowLong(m.Handle, -20) & 0x08000028) == 0x08000028, ""); Shot(m, "8-message");
                fake.Left += 100; Pause(150); check("message follows the game's window", Math.Abs(m.Left + m.Width / 2 - fake.Left - fake.Width / 2) <= 1, m.Bounds.ToString());
                Click(w, "Inject"); check("injecting again leaves one message", Application.OpenForms.OfType<GameMessage>().Count() == 1, "");
                fake.Close(); Pause(200); check("message goes away with the game", !Application.OpenForms.OfType<GameMessage>().Any(), "");
                w.GameWindow = g => g.Window; Click(w, "Restore original");
            }
            // a compiled file that was changed since it was added
            var was = File.ReadAllBytes(ready); var changed = (byte[])was.Clone(); changed[8] ^= 1; File.WriteAllBytes(ready, changed); var question = "";
            w.Ask = x => { question = x; return false; }; Click(w, "Inject"); check("changed file: asks, and No leaves the game alone", question.Contains("not the same file") && state() == before, question);
            w.Ask = x => true; Click(w, "Inject"); w.Ask = x => { throw new Exception("unexpected question: " + x); }; Click(w, "Inject"); check("changed file: Yes is remembered", state() != before, log.Text);
            File.WriteAllBytes(ready, was); w.Ask = x => true; Click(w, "Inject"); Click(w, "Restore original"); check("back to normal", state() == before, log.Text);
            // a menu that touches the account
            pick = Project(dir, "Stats Menu", "f(){ uploadstats(); }"); Click(w, "Add folder..."); question = "";
            w.Ask = x => { question = x; return false; }; Click(w, "Inject"); check("account menu: asks, and No leaves the game alone", question.Contains("uploadstats") && state() == before, question);
            Click(w, "Remove"); list.Items[1].Selected = true; Application.DoEvents();
            // a multiplayer menu while the game is in zombies
            pick = Project(dir, "MP Menu", "#include scripts\\mp\\_util;\nf(){}"); Click(w, "Add folder..."); question = "";
            Click(w, "Inject"); check("wrong mode: asks, and No leaves the game alone", question.Contains("multiplayer menu, but the game is in zombies") && said("Go to the multiplayer lobby first") && state() == before, question);
            Click(w, "Remove"); list.Items[1].Selected = true; Application.DoEvents();
            // somebody else's script is already in there
            using (var other = Game.Open(true))
            {
                other.Inject("scripts/shared/duplicaterender_mgr.gsc", was); var theirs = state(); question = "";
                Click(w, "Inject"); check("double inject: asks, and No leaves the game alone", question.Contains("already injected") && state() == theirs, question);
                other.Restore();
            }
            // a changed program file
            var dll = Path.Combine(home, "bin", "Irony.dll"); var old = File.ReadAllBytes(dll); var hit = (byte[])old.Clone(); hit[500] ^= 1; File.WriteAllBytes(dll, hit);
            list.Items[0].Selected = true; Application.DoEvents(); Click(w, "Inject"); check("changed program file stops it", said("changed or is damaged") && state() == before, log.Text); Shot(w, "7-tampered"); File.WriteAllBytes(dll, old);
            list.Items[1].Selected = true; Application.DoEvents(); w.Ask = x => { throw new Exception("unexpected question: " + x); };
            check("injecting twice still restores the original", state() == before, log.Text);
            Click(w, "Inject"); var asked = ""; w.Ask = x => { asked = x; return true; };
            w.Close(); check("closing offers to restore", asked.Contains("still in the game") && state() == before, asked);
        }
        finally { p.StandardInput.Close(); if (!p.WaitForExit(3000)) p.Kill(); p.WaitForExit(); }

        w = make(); list = Find<ListView>(w, x => true); log = Find<RichTextBox>(w, x => true);
        check("list is still there next time", list.Items.Count == 3 && list.Items[2].Text == "Broken \u00E9 Menu", File.ReadAllText(savedFile));
        list.Items[1].Selected = true; Application.DoEvents(); Click(w, "Rename");
        var edit = SendMessage(list.Handle, 0x1018, IntPtr.Zero, IntPtr.Zero); SetWindowText(edit, "My Favourite"); PostMessage(edit, 0x100, new IntPtr(13), IntPtr.Zero); Wait(w);
        check("rename", list.Items[1].Text == "My Favourite" && File.ReadAllText(savedFile).Contains("My Favourite\t" + ready), File.ReadAllText(savedFile));
        Directory.Delete(bad, true); w.Refresh(); list.Items[2].Selected = true; Application.DoEvents(); Click(w, "Build only"); check("moved menu is explained", said("If you moved it"), log.Text); Shot(w, "4-missing");
        Click(w, "Remove"); check("remove", list.Items.Count == 2 && File.ReadAllLines(savedFile).Length == 2, "");
        Click(w, "Remove"); check("remove leaves the files", list.Items.Count == 1 && Directory.Exists(good), "");
        w.Size = w.MinimumSize; Application.DoEvents(); Shot(w, "3-small");

        for (var i = 1; i < 7; i++) { pick = Project(dir, "Menu " + i, "f(){}"); Click(w, "Add folder..."); }
        Shot(w, "5-scroll");
        var slim = Find<SlimBar>(w, x => true); check("slim scrollbar shows for a long list", slim.Visible && list.TopItem.Index > 0, "top " + list.TopItem.Index);
        SendMessage(slim.Handle, 0x201, new IntPtr(1), new IntPtr(slim.Height - 3 << 16 | 4)); SendMessage(slim.Handle, 0x200, new IntPtr(1), new IntPtr(1 << 16 | 4)); SendMessage(slim.Handle, 0x202, IntPtr.Zero, new IntPtr(1 << 16 | 4)); Application.DoEvents();
        check("dragging it scrolls to the top", list.TopItem.Index == 0, "top " + list.TopItem.Index); Shot(w, "6-top");
        // the real folder window: answer it with its own OK button
        var timer = new System.Windows.Forms.Timer { Interval = 400 }; var tries = 0;
        timer.Tick += (s, e) =>
        {
            var d = FindWindow(null, "Pingu picker test"); if (d == IntPtr.Zero) return;
            PostMessage(d, 0x111, new IntPtr(++tries > 8 ? 2 : 1), IntPtr.Zero);
        };
        timer.Start(); var got = FolderPicker.Show(w.Handle, "Pingu picker test", good); timer.Stop();
        check("real folder window returns the folder", got == good, "got: " + got);
        w.Close();
    }
}
