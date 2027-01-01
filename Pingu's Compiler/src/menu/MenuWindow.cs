using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;

namespace PinguCompiler
{
    class MenuWindow : Form
    {
        static readonly Color Ink = Look.Ink, Dim = Look.Dim, Good = Look.Good, Warn = Look.Warn, Bad = Look.Bad;

        [DllImport("dwmapi")] static extern int DwmSetWindowAttribute(IntPtr window, int what, ref int value, int size);
        [DllImport("user32")] static extern bool ShowScrollBar(IntPtr window, int which, bool show);
        [DllImport("uxtheme", CharSet = CharSet.Unicode)] static extern int SetWindowTheme(IntPtr window, string app, string ids);

        readonly string compiler; readonly SavedMenus saved;
        readonly ListView list; readonly RichTextBox log; readonly Header header; readonly SlimBar bar; readonly Panel listRoom; readonly EmptyList empty;
        readonly Button addFolder, addFile, inject, build, restore, open, rename, remove;
        readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer { Interval = 2000 };
        int hovered = -1;
        GameMessage message;
        Game injected; // open for as long as our script is in the game
        bool busy;
        readonly System.Collections.Generic.HashSet<string> accepted = new System.Collections.Generic.HashSet<string>(); // account warnings already answered with Yes

        // The tests replace these, so that no dialog has to be answered.
        public Func<string, bool> Ask; public Func<string> PickFolder, PickFile; public Func<Game, IntPtr> GameWindow = g => g.Window;

        public MenuWindow(string home)
        {
            compiler = Path.Combine(home, "bin", "pingu.exe");
            saved = new SavedMenus(Path.Combine(home, "saved menus.txt"));
            Ask = text => MessageBox.Show(this, text, "Pingu's Compiler", MessageBoxButtons.YesNo, MessageBoxIcon.Warning, MessageBoxDefaultButton.Button2) == DialogResult.Yes;
            PickFolder = () => FolderPicker.Show(Handle, "Choose the menu's folder", StartFolder());
            PickFile = () =>
            {
                using (var d = new OpenFileDialog { Title = "Choose a compiled script", Filter = "Compiled scripts|*.gsc;*.gscc|All files|*.*", InitialDirectory = StartFolder() })
                    return d.ShowDialog(this) == DialogResult.OK ? d.FileName : null;
            };

            SuspendLayout();
            AutoScaleMode = AutoScaleMode.None; // sizes go through Look.Px instead
            Font = new Font("Segoe UI", 9.75f); Text = "Pingu's Compiler"; BackColor = Look.Back; ForeColor = Ink; Icon = MakeIcon();
            ClientSize = new Size(Look.Px(900), Look.Px(680)); MinimumSize = new Size(Look.Px(780), Look.Px(560)); StartPosition = FormStartPosition.CenterScreen;
            AllowDrop = true; DoubleBuffered = true;

            var rows = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 1, RowCount = 6, Padding = new Padding(Look.Px(24), Look.Px(18), Look.Px(24), Look.Px(24)) };
            rows.RowStyles.Add(new RowStyle(SizeType.AutoSize)); rows.RowStyles.Add(new RowStyle(SizeType.AutoSize)); rows.RowStyles.Add(new RowStyle(SizeType.Percent, 60));
            rows.RowStyles.Add(new RowStyle(SizeType.AutoSize)); rows.RowStyles.Add(new RowStyle(SizeType.AutoSize)); rows.RowStyles.Add(new RowStyle(SizeType.Percent, 40));
            header = new Header();

            addFolder = MakeButton("Add &folder...", Look.Add, ButtonKind.Normal, AddFolder); addFile = MakeButton("Add &compiled file...", Look.File, ButtonKind.Normal, AddFile);
            var add = SplitRow(new Control[] { Heading("Your menus") }, new Control[] { addFolder, addFile }, 0, 10);

            list = new ListView
            {
                View = View.Details, HeaderStyle = ColumnHeaderStyle.None, FullRowSelect = true, MultiSelect = false, HideSelection = false,
                LabelEdit = true, OwnerDraw = true, BorderStyle = BorderStyle.None, BackColor = Look.Surface, ForeColor = Ink, Margin = new Padding(0),
                SmallImageList = new ImageList { ImageSize = new Size(1, Look.Px(60)) }, // row height
                ShowItemToolTips = true, AccessibleName = "Saved menus"
            };
            list.Columns.Add("Name"); list.DrawItem += DrawRow;
            list.SelectedIndexChanged += (s, e) => Refresh(false);
            list.MouseMove += (s, e) => HoverRow(list.GetItemAt(e.X, e.Y)); list.MouseLeave += (s, e) => HoverRow(null);
            list.AfterLabelEdit += (s, e) =>
            {
                e.CancelEdit = true; var menu = (SavedMenu)list.Items[e.Item].Tag;
                if (e.Label != null) Try(() => { saved.Rename(menu, e.Label); list.Items[e.Item].Text = menu.Name; });
            };
            list.KeyDown += (s, e) => { if (e.KeyCode == Keys.Delete) RemoveSelected(); else if (e.KeyCode == Keys.F2) rename.PerformClick(); };
            empty = new EmptyList();
            bar = new SlimBar(list); listRoom = new Panel { Dock = DockStyle.Fill, Margin = new Padding(0), BackColor = Look.Surface };
            listRoom.Controls.Add(bar); listRoom.Controls.Add(list); listRoom.Controls.Add(empty); listRoom.Resize += (s, e) => FitColumns();
            var listBox = new Card(); listBox.Controls.Add(listRoom);

            inject = MakeButton("&Inject", Look.Play, ButtonKind.Main, InjectSelected); build = MakeButton("&Build only", Look.Build, ButtonKind.Normal, BuildSelected);
            restore = MakeButton("&Restore original", Look.Undo, ButtonKind.Normal, RestoreOriginal);
            rename = MakeButton("Re&name", Look.Rename, ButtonKind.Quiet, () => { var i = SelectedItem(); if (i != null) { list.Focus(); i.BeginEdit(); } });
            open = MakeButton("&Open folder", Look.Open, ButtonKind.Quiet, OpenSelected); remove = MakeButton("Remo&ve", Look.Delete, ButtonKind.Quiet, RemoveSelected);
            var tips = new ToolTip();
            tips.SetToolTip(inject, "Compile the chosen menu and load it into the game"); tips.SetToolTip(build, "Check the chosen menu for mistakes without touching the game");
            tips.SetToolTip(restore, "Take the menu out of the game again. Do this in the lobby."); tips.SetToolTip(remove, "Take it off this list. Its files are not deleted.");
            var actions = SplitRow(new Control[] { inject, build, restore }, new Control[] { rename, open, remove }, 14, 20);

            log = new RichTextBox
            {
                Dock = DockStyle.Fill, ReadOnly = true, BorderStyle = BorderStyle.None, BackColor = Look.Surface, ForeColor = Ink, Font = new Font("Segoe UI", 9.75f),
                Margin = new Padding(0), DetectUrls = false, AccessibleName = "Activity", TabStop = false
            };
            var logBox = new Card { Padding = new Padding(Look.Px(16), Look.Px(12), Look.Px(8), Look.Px(12)) }; logBox.Controls.Add(log);
            var activity = Heading("Activity"); activity.Margin = new Padding(0, 0, 0, Look.Px(8));

            rows.Controls.Add(header, 0, 0); rows.Controls.Add(add, 0, 1); rows.Controls.Add(listBox, 0, 2);
            rows.Controls.Add(actions, 0, 3); rows.Controls.Add(activity, 0, 4); rows.Controls.Add(logBox, 0, 5);
            Controls.Add(rows);
            ResumeLayout(true);

            DragEnter += (s, e) => e.Effect = !busy && e.Data.GetDataPresent(DataFormats.FileDrop) ? DragDropEffects.Copy : DragDropEffects.None;
            DragDrop += (s, e) => { foreach (var p in (string[])e.Data.GetData(DataFormats.FileDrop)) Add(p); };
            timer.Tick += (s, e) => Refresh(true);
            FillList(null); Refresh(true);
            Say("Open the game, go to the zombies or multiplayer lobby, choose a menu and click Inject. Then start the map.\nUse menus in solo or private matches; public matches can get an account banned.", Dim);
            timer.Start();
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e); var on = 1;
            try { DwmSetWindowAttribute(Handle, 20, ref on, 4); var bar = ColorTranslator.ToWin32(Look.Back); DwmSetWindowAttribute(Handle, 35, ref bar, 4); SetWindowTheme(list.Handle, "DarkMode_CFD", null); SetWindowTheme(log.Handle, "DarkMode_Explorer", null); }
            catch (DllNotFoundException) { }
        }

        static Button MakeButton(string text, string icon, ButtonKind kind, Action click)
        {
            var b = new RoundButton(text, icon, kind) { Anchor = AnchorStyles.Left, Margin = new Padding(0, 0, Look.Px(8), 0) };
            b.Click += (s, e) => click();
            return b;
        }

        static Label Heading(string text) { return new Label { Text = text, Font = new Font("Segoe UI Semibold", 11f), ForeColor = Ink, AutoSize = true, Anchor = AnchorStyles.Left, Margin = new Padding(0) }; }

        /// <summary>A row with some controls on the left and some on the right.</summary>
        static Control SplitRow(Control[] left, Control[] right, int above, int below)
        {
            var row = new TableLayoutPanel { Dock = DockStyle.Fill, AutoSize = true, ColumnCount = 2, Margin = new Padding(0, Look.Px(above), 0, Look.Px(below)) };
            row.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100)); row.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            foreach (var side in new[] { left, right })
            {
                var flow = new FlowLayoutPanel { AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, WrapContents = false, Anchor = side == left ? AnchorStyles.Left : AnchorStyles.Right, Margin = new Padding(0) };
                flow.Controls.AddRange(side); if (side == right) right.Last().Margin = new Padding(0);
                row.Controls.Add(flow, side == left ? 0 : 1, 0);
            }
            return row;
        }

        static Icon MakeIcon()
        {
            using (var b = new Bitmap(64, 64)) { using (var g = Graphics.FromImage(b)) Look.Logo(g, new RectangleF(0, 0, 64, 64)); return Icon.FromHandle(b.GetHicon()); }
        }

        // ---- list ----

        ListViewItem SelectedItem() { return list.SelectedItems.Count == 0 ? null : list.SelectedItems[0]; }
        SavedMenu Selected { get { var i = SelectedItem(); return i == null ? null : (SavedMenu)i.Tag; } }

        string StartFolder()
        {
            var last = saved.Items.Where(m => m.Exists).Select(m => Path.GetDirectoryName(m.Path)).LastOrDefault();
            return last ?? Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
        }

        void FillList(SavedMenu select)
        {
            list.BeginUpdate(); list.Items.Clear();
            foreach (var m in saved.Items)
            {
                var i = new ListViewItem(m.Name) { Tag = m, ToolTipText = m.Path };
                list.Items.Add(i);
                if (m == select) { i.Selected = true; i.Focused = true; i.EnsureVisible(); }
            }
            if (select == null && list.Items.Count > 0) list.Items[0].Selected = true;
            list.EndUpdate(); list.Visible = list.Items.Count > 0; empty.Visible = !list.Visible;
            FitColumns(); Refresh(false);
        }

        void FitColumns()
        {
            if (bar == null || listRoom.Width <= 50) return;
            // wider than the room it is in, so that the Windows scrollbar is out of sight
            list.SetBounds(0, 0, listRoom.Width + SystemInformation.VerticalScrollBarWidth + 2, listRoom.Height);
            bar.Fit(); list.Columns[0].Width = listRoom.Width - (bar.Visible ? bar.Width : 0);
            if (list.IsHandleCreated) ShowScrollBar(list.Handle, 0, false); // Windows leaves the sideways one behind after shrinking
        }

        void HoverRow(ListViewItem item)
        {
            var now = item == null ? -1 : item.Index; if (now == hovered) return;
            var before = hovered; hovered = now;
            foreach (var i in new[] { before, now }) if (i >= 0 && i < list.Items.Count) list.Invalidate(list.Items[i].Bounds);
        }

        readonly Font rowName = new Font("Segoe UI Semibold", 10.5f), rowSmall = new Font("Segoe UI", 9f), rowIcon = Look.Icons(14f);

        /// <summary>One row: icon, name over path, and what kind of menu it is.</summary>
        void DrawRow(object sender, DrawListViewItemEventArgs e)
        {
            var m = (SavedMenu)e.Item.Tag; var r = e.Bounds; if (r.Width <= 0) return;
            var g = e.Graphics; var chosen = e.Item.Selected; var exists = m.Exists; var folder = m.IsFolder;
            bar.Follow();
            using (var b = new SolidBrush(Look.Surface)) g.FillRectangle(b, r);
            if (chosen || e.ItemIndex == hovered)
                Look.Box(g, new RectangleF(r.X + 1, r.Y + 2, r.Width - 3, r.Height - 5), Look.Px(7), chosen ? Look.Raised : Look.Hover, chosen ? Look.Accent : (Color?)null, 1.4f);
            const TextFormatFlags flags = TextFormatFlags.NoPrefix | TextFormatFlags.SingleLine | TextFormatFlags.NoPadding | TextFormatFlags.VerticalCenter;
            if (rowIcon != null) TextRenderer.DrawText(g, folder ? Look.Folder : Look.File, rowIcon, new Rectangle(r.X + Look.Px(16), r.Y, Look.Px(28), r.Height), !exists ? Look.Off : Look.Accent, flags);
            var kind = folder ? "Project" : exists ? "Compiled file" : "Missing"; var tag = TextRenderer.MeasureText(kind, rowSmall, Size.Empty, TextFormatFlags.NoPadding).Width + Look.Px(20);
            var box = new Rectangle(r.Right - tag - Look.Px(16), r.Y + (r.Height - Look.Px(24)) / 2, tag, Look.Px(24)); var left = r.X + Look.Px(52); var width = box.X - left - Look.Px(16);
            TextRenderer.DrawText(g, m.Name, rowName, new Rectangle(left, r.Y + Look.Px(8), width, Look.Px(22)), exists ? Ink : Dim, flags | TextFormatFlags.EndEllipsis);
            TextRenderer.DrawText(g, m.Path, rowSmall, new Rectangle(left, r.Y + Look.Px(30), width, Look.Px(20)), Dim, flags | TextFormatFlags.PathEllipsis);
            Look.Box(g, box, box.Height / 2f - 0.5f, null, exists ? Look.Edge : Bad);
            TextRenderer.DrawText(g, kind, rowSmall, new Rectangle(box.X, box.Y, box.Width, box.Height - 1), exists ? Dim : Bad, flags | TextFormatFlags.HorizontalCenter);
        }

        void AddFolder() { Try(() => { var p = PickFolder(); if (p != null) Add(p); }); }
        void AddFile() { Try(() => { var p = PickFile(); if (p != null) Add(p); }); }

        void Add(string path)
        {
            Try(() =>
            {
                var before = saved.Items.Count; var m = saved.Add(path); FillList(m);
                Say(saved.Items.Count > before ? "Saved " + m.Name + " to your list." : m.Name + " is already in your list.", Ink);
            });
        }

        void RemoveSelected()
        {
            var m = Selected; if (m == null || busy) return;
            Try(() => { saved.Remove(m); FillList(null); Say("Removed " + m.Name + " from the list. Its files were not touched.", Ink); });
        }

        void OpenSelected()
        {
            var m = Selected; if (m == null) return;
            Try(() => Process.Start("explorer.exe", m.IsFolder ? "\"" + m.Path + "\"" : "/select,\"" + m.Path + "\""));
        }

        // ---- build and inject ----

        void BuildSelected() { var m = Selected; if (m != null) Work(() => { if (Prepare(m) != null) Say("Build finished.", Good); }); }

        void InjectSelected()
        {
            var m = Selected; if (m == null) return;
            Work(() =>
            {
                var script = Prepare(m); if (script == null || !Trusted(m, script)) return;
                PutBack(); // otherwise our last script would be taken for the original
                var game = Game.Open(true);
                try
                {
                    game.Find(script.Target);
                    var problem = Mode.Problem(script.Mode, game.Mode);
                    if (problem != null && !OnWindow(() => Ask(problem + "\n\nInject " + m.Name + " anyway?")))
                    { Say("Not injected. Go to the " + Mode.Name(script.Mode) + " lobby first.", Warn); game.Dispose(); return; }
                    if (game.AlreadyReplaced && !OnWindow(() => Ask("Another script is already injected in the game, maybe by another program or by a window you closed.\n\nRestarting the game is the safe way to clear it. If you replace it now, Restore original will bring back that script, not the game's own.\n\nReplace it anyway?")))
                    { Say("Not injected. Restart the game to clear the script that is already in it.", Warn); game.Dispose(); return; }
                    game.Inject(script.Target, script.Data);
                }
                catch { game.Dispose(); throw; }
                injected = game;
                try { OnWindow(() => { Tell(GameWindow(game)); return true; }); } catch (InvalidOperationException) { } // the game closed just now
                Say("Injected " + m.Name + ". Start the map now.\nWhen you are back in the lobby and finished, click Restore original.", Good);
                if (game.Mode == Mode.Multiplayer) Say("Private and custom matches only. In public ones it is unfair to the others and gets accounts banned.", Warn);
            });
        }

        /// <summary>Asks before using a compiled file that was changed, or a menu that can change the player's account.</summary>
        bool Trusted(SavedMenu m, CompiledScript script)
        {
            if (!m.IsFolder)
            {
                var hash = Guard.Hash(script.Data); var known = m.Hash ?? Guard.Recorded(m.Path);
                if (known != null && known != hash && !OnWindow(() => Ask(m.Name + " is not the same file as before. It was changed after it was compiled or added here.\n\nChoose Yes only if you updated it yourself. Inject it?")))
                { Say("Not injected. " + m.Name + " was changed.", Warn); return false; }
                if (m.Hash != hash) OnWindow(() => { m.Hash = hash; saved.Save(); return true; });
            }
            var calls = string.Join(", ", Guard.AccountCalls(script.Data)); var key = m.Path + "|" + calls;
            if (calls == "" || accepted.Contains(key)) return true;
            if (!OnWindow(() => Ask(m.Name + " can change stats or rewards that are saved with your account, and that may not be undoable.\n\nIt uses: " + calls + "\n\nInject it?")))
            { Say("Not injected. " + m.Name + " can change your account.", Warn); return false; }
            accepted.Add(key); return true;
        }

        /// <summary>Says it on top of the game too, so that the player does not have to look here.</summary>
        void Tell(IntPtr window)
        {
            if (message != null) message.Close();
            message = null; if (window == IntPtr.Zero) return;
            message = new GameMessage(window, "Menu injected", "Now start the map, you bozo."); message.Show();
        }

        void RestoreOriginal()
        {
            Work(() => Say(PutBack() ? "Original script restored." : "Nothing to restore: the game has closed or reloaded its scripts.", Good));
        }

        bool PutBack()
        {
            var game = injected; if (game == null) return false;
            injected = null;
            using (game) return game.Restore();
        }

        /// <summary>The script to inject. Projects are compiled first. Null if that failed.</summary>
        CompiledScript Prepare(SavedMenu m)
        {
            if (!m.Exists) throw new BuildError("Not found: " + m.Path + "\nIf you moved it, remove it from the list and add it again.");
            if (!m.IsFolder) return CompiledScript.Load(m.Path);
            Say("Building " + m.Name + "...", Dim);
            Guard.CheckCompiler(compiler);
            var start = new ProcessStartInfo(compiler, "build \"" + m.Path + (m.Path.EndsWith("\\") ? "\\" : "") + "\"")
            { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, StandardOutputEncoding = Encoding.UTF8 };
            string made = null;
            using (var p = Process.Start(start))
            {
                string line;
                while ((line = p.StandardOutput.ReadLine()) != null)
                {
                    if (line.StartsWith("Compiled ")) made = line.Substring(9, line.LastIndexOf(" (", StringComparison.Ordinal) - 9);
                    Say(line, line.StartsWith("Compiled ") ? Good : line.Contains(": warning:") || line.StartsWith("Careful: ") ? Warn : line.Contains("error:") ? Bad : Ink);
                }
                p.WaitForExit();
                if (p.ExitCode != 0 || made == null) { Say("Build failed.", Bad); return null; }
            }
            var script = CompiledScript.Load(made);
            if (Guard.Hash(script.Data) != Guard.Recorded(made)) throw new BuildError("Stopped: " + made + " was changed by something else right after it was built.");
            var project = Project.Load(m.Path); script.Target = project.Target; script.Mode = Mode.Of(script.Data, project.Symbols);
            return script;
        }

        // ---- plumbing ----

        T OnWindow<T>(Func<T> f) { return (T)Invoke(f); }

        void Say(string text, Color color)
        {
            if (InvokeRequired) { Invoke(new Action(() => Say(text, color))); return; }
            log.SelectionStart = log.TextLength; log.SelectionColor = color;
            log.AppendText((log.TextLength == 0 ? "" : "\n") + text); log.SelectionStart = log.TextLength; log.ScrollToCaret();
        }

        void Fail(Exception e) { Say(e is BuildError || e is IOException || e is UnauthorizedAccessException ? e.Message : "Unexpected problem: " + e.Message, Bad); }

        void Try(Action a) { try { a(); } catch (Exception e) { Fail(e); } }

        void Work(Action a)
        {
            if (busy) return;
            busy = true; Refresh(false);
            new Thread(() =>
            {
                try { a(); } catch (Exception e) { Fail(e); }
                finally { BeginInvoke(new Action(() => { busy = false; Refresh(true); })); }
            }) { IsBackground = true }.Start();
        }

        public bool Busy { get { return busy; } }

        void Refresh(bool game)
        {
            if (game)
            {
                var all = Process.GetProcessesByName(Environment.GetEnvironmentVariable("PINGU_PROCESS") ?? "BlackOps3");
                // a hung copy of the game can stay listed without a window
                var on = all.Any(p => p.MainWindowHandle != IntPtr.Zero);
                header.GameOpen = on;
                foreach (var p in all) p.Dispose();
            }
            var any = Selected != null;
            addFolder.Enabled = addFile.Enabled = !busy; inject.Enabled = build.Enabled = rename.Enabled = remove.Enabled = any && !busy;
            open.Enabled = any; restore.Enabled = injected != null && !busy; list.Enabled = !busy;
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (busy) e.Cancel = true;
            else if (injected != null && e.CloseReason == CloseReason.UserClosing &&
                     Ask("Your menu is still in the game. Put the original script back before closing?\n\nChoose Yes only if you are in the lobby. In a match it will probably crash the game."))
                Try(() => PutBack());
            base.OnFormClosing(e);
            if (!e.Cancel) { timer.Stop(); if (message != null) message.Close(); if (injected != null) injected.Dispose(); }
        }
    }

    static class MenuProgram
    {
        [DllImport("user32")] static extern bool SetProcessDPIAware();

        [STAThread]
        static void Main()
        {
            SetProcessDPIAware(); Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MenuWindow(AppDomain.CurrentDomain.BaseDirectory));
        }
    }
}
