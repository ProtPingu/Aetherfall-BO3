using System;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace PinguCompiler
{
    /// <summary>
    /// A short message on top of the game's window. It is an ordinary window of ours: it does not touch the game, take the
    /// focus or catch clicks. It shows at once, and again when the player switches to the game, so that it is not missed.
    /// </summary>
    class GameMessage : Form
    {
        [StructLayout(LayoutKind.Sequential)] struct Box { public int Left, Top, Right, Bottom; }
        [DllImport("user32")] static extern bool GetWindowRect(IntPtr window, out Box box);
        [DllImport("user32")] static extern bool IsIconic(IntPtr window);
        [DllImport("user32")] static extern bool IsWindow(IntPtr window);
        [DllImport("user32")] static extern IntPtr GetForegroundWindow();
        [DllImport("user32")] static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int w, int h, int flags);
        [DllImport("dwmapi")] static extern int DwmSetWindowAttribute(IntPtr window, int what, ref int value, int size);

        const int Tick = 50, Stay = 5000, GiveUp = 120000;
        readonly IntPtr game; readonly string title, text; readonly Timer timer = new Timer { Interval = Tick };
        readonly Font big = new Font("Segoe UI Semibold", 17f), small = new Font("Segoe UI", 11.5f);
        int age, before, during; // milliseconds: in all, shown before the player was in the game, shown in the game

        public GameMessage(IntPtr game, string title, string text)
        {
            this.game = game; this.title = title; this.text = text; Text = title;
            AutoScaleMode = AutoScaleMode.None; FormBorderStyle = FormBorderStyle.None; StartPosition = FormStartPosition.Manual; ShowInTaskbar = false; DoubleBuffered = true;
            BackColor = Look.Surface; Opacity = 0;
            var width = Math.Max(TextRenderer.MeasureText(title, big).Width, TextRenderer.MeasureText(text, small).Width);
            Size = new Size(width + Look.Px(118), Look.Px(92)); Place();
            timer.Tick += (s, e) => Step(); timer.Start();
        }

        protected override bool ShowWithoutActivation { get { return true; } }

        protected override CreateParams CreateParams
        {
            get { var p = base.CreateParams; p.ExStyle |= 0x08 | 0x20 | 0x80 | 0x80000 | 0x08000000; return p; } // topmost, clicks go through, not in Alt+Tab, layered, never active
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            try { var round = 2; DwmSetWindowAttribute(Handle, 33, ref round, 4); } catch (DllNotFoundException) { } // Windows 11; square before that
        }

        bool Place()
        {
            Box b; if (IsIconic(game) || !GetWindowRect(game, out b) || b.Right <= b.Left) return false;
            var at = new Point(b.Left + (b.Right - b.Left - Width) / 2, b.Top + (b.Bottom - b.Top) / 9);
            if (Location != at) Location = at;
            return true;
        }

        void Step()
        {
            age += Tick; if (!IsWindow(game) || age > GiveUp) { Close(); return; }
            var there = Place(); var playing = there && GetForegroundWindow() == game; var show = playing ? during < Stay : there && before < Stay;
            if (show) { if (playing) during += Tick; else before += Tick; SetWindowPos(Handle, new IntPtr(-1), 0, 0, 0, 0, 0x13); } // stay on top; no move, size or focus
            Opacity = Math.Max(0, Math.Min(0.96, Opacity + (show ? 0.16 : -0.12)));
            if (!show && during >= Stay && Opacity <= 0) Close();
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics; const TextFormatFlags flags = TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix; var s = Look.Px(56);
            using (var b = new SolidBrush(Look.Accent)) g.FillRectangle(b, 0, Height - Look.Px(4), Width, Look.Px(4));
            Look.Logo(g, new RectangleF(Look.Px(18), (Height - Look.Px(4) - s) / 2, s, s));
            TextRenderer.DrawText(g, title, big, new Point(Look.Px(90), Look.Px(13)), Look.Ink, flags); TextRenderer.DrawText(g, text, small, new Point(Look.Px(91), Look.Px(50)), Look.Accent, flags);
        }

        protected override void OnFormClosed(FormClosedEventArgs e) { timer.Dispose(); big.Dispose(); small.Dispose(); base.OnFormClosed(e); }
    }
}
