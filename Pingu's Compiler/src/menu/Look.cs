using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Linq;
using System.Windows.Forms;

namespace PinguCompiler
{
    /// <summary>Colours, fonts and the few controls that Windows does not draw the way we want.</summary>
    static class Look
    {
        public static readonly Color Back = Color.FromArgb(14, 19, 27), Surface = Color.FromArgb(21, 28, 39), Raised = Color.FromArgb(32, 42, 57), Hover = Color.FromArgb(26, 34, 47),
            Edge = Color.FromArgb(42, 54, 72), Ink = Color.FromArgb(234, 240, 247), Dim = Color.FromArgb(150, 163, 182), Off = Color.FromArgb(98, 111, 130),
            Accent = Color.FromArgb(94, 190, 255), AccentHover = Color.FromArgb(133, 207, 255), AccentInk = Color.FromArgb(6, 26, 42),
            Good = Color.FromArgb(104, 211, 145), Warn = Color.FromArgb(245, 200, 95), Bad = Color.FromArgb(255, 128, 122);

        static readonly string iconFont = new[] { "Segoe Fluent Icons", "Segoe MDL2 Assets" }.FirstOrDefault(n => FontFamily.Families.Any(f => f.Name == n));
        public const string Add = "\uE710", File = "\uE7C3", Folder = "\uE8B7", Play = "\uE768", Build = "\uE90F", Undo = "\uE7A7", Rename = "\uE8AC", Open = "\uE838", Delete = "\uE74D";

        public static readonly float Scale = ScreenScale();
        static float ScreenScale() { using (var g = Graphics.FromHwnd(IntPtr.Zero)) return g.DpiX / 96; }
        public static int Px(int at96) { return (int)Math.Round(at96 * Scale); }

        /// <summary>Null on a Windows without the icon fonts; the words are enough on their own.</summary>
        public static Font Icons(float size) { return iconFont == null ? null : new Font(iconFont, size); }

        public static GraphicsPath Round(RectangleF r, float radius)
        {
            var p = new GraphicsPath(); var d = radius * 2;
            p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right - d, r.Y, d, d, 270, 90); p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90); p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            p.CloseFigure(); return p;
        }

        public static void Box(Graphics g, RectangleF r, float radius, Color? fill, Color? edge, float width = 1)
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            using (var p = Round(r, radius))
            {
                if (fill.HasValue) using (var b = new SolidBrush(fill.Value)) g.FillPath(b, p);
                if (edge.HasValue) using (var pen = new Pen(edge.Value, width)) g.DrawPath(pen, p);
            }
        }

        /// <summary>The logo: a penguin's face on an ice-blue tile.</summary>
        public static void Logo(Graphics g, RectangleF r)
        {
            var s = g.Save(); g.SmoothingMode = SmoothingMode.AntiAlias; g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.TranslateTransform(r.X, r.Y); g.ScaleTransform(r.Width / 100, r.Height / 100);
            using (var tile = Round(new RectangleF(0, 0, 100, 100), 24))
            using (var ice = new LinearGradientBrush(new PointF(0, -1), new PointF(0, 101), Color.FromArgb(152, 217, 255), Color.FromArgb(62, 156, 236)))
            {
                g.FillPath(ice, tile); g.SetClip(tile, CombineMode.Intersect);
                using (var navy = new SolidBrush(Color.FromArgb(16, 27, 46))) using (var white = new SolidBrush(Color.White)) using (var beak = new SolidBrush(Color.FromArgb(255, 160, 56)))
                {
                    g.FillEllipse(navy, 16, 16, 68, 74); g.FillRectangle(navy, 16, 53, 68, 50);
                    g.FillEllipse(white, 23, 34, 31, 36); g.FillEllipse(white, 46, 34, 31, 36); g.FillEllipse(white, 25, 46, 50, 66);
                    g.FillEllipse(navy, 34, 45, 9.5f, 11.5f); g.FillEllipse(navy, 56.5f, 45, 9.5f, 11.5f);
                    using (var p = new GraphicsPath()) { p.AddBezier(38, 62, 44, 56, 56, 56, 62, 62); p.AddBezier(62, 62, 58, 71, 53, 75, 50, 75); p.AddBezier(50, 75, 47, 75, 42, 71, 38, 62); g.FillPath(beak, p); }
                }
            }
            g.Restore(s);
        }
    }

    enum ButtonKind { Main, Normal, Quiet }

    class RoundButton : Button
    {
        readonly string icon; readonly ButtonKind kind; readonly Font iconFont; bool over, down;

        public RoundButton(string text, string icon, ButtonKind kind)
        {
            Text = text; this.icon = icon; this.kind = kind; AutoSize = true; AutoSizeMode = AutoSizeMode.GrowAndShrink; BackColor = Look.Back; Cursor = Cursors.Hand;
            Font = new Font(kind == ButtonKind.Main ? "Segoe UI Semibold" : "Segoe UI", kind == ButtonKind.Main ? 10.5f : 9.5f); iconFont = Look.Icons(kind == ButtonKind.Main ? 10f : 9.5f);
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
        }

        string Words { get { return Text.Replace("&", ""); } }
        int IconWidth { get { return iconFont == null ? 0 : Look.Px(kind == ButtonKind.Main ? 25 : 23); } }

        public override Size GetPreferredSize(Size proposed)
        {
            var side = Look.Px(kind == ButtonKind.Main ? 22 : kind == ButtonKind.Normal ? 13 : 9);
            return new Size(TextRenderer.MeasureText(Words, Font, Size.Empty, TextFormatFlags.NoPadding).Width + IconWidth + side * 2, Look.Px(kind == ButtonKind.Main ? 40 : 34));
        }

        protected override void OnMouseEnter(EventArgs e) { over = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { over = down = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnMouseDown(MouseEventArgs e) { down = true; Invalidate(); base.OnMouseDown(e); }
        protected override void OnMouseUp(MouseEventArgs e) { down = false; Invalidate(); base.OnMouseUp(e); }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics; g.Clear(Parent == null ? Look.Back : Parent.BackColor);
            var box = new RectangleF(1, 1, Width - 3, Height - 3); var main = kind == ButtonKind.Main; Color? fill, edge; Color ink;
            if (!Enabled) { fill = main ? Look.Surface : (Color?)null; edge = kind == ButtonKind.Quiet ? (Color?)null : Look.Edge; ink = Look.Off; }
            else if (main) { fill = down ? Look.Accent : over ? Look.AccentHover : Look.Accent; edge = null; ink = Look.AccentInk; }
            else if (kind == ButtonKind.Normal) { fill = down ? Look.Hover : over ? Look.Raised : Look.Surface; edge = Look.Edge; ink = Look.Ink; }
            else { fill = down ? Look.Surface : over ? Look.Raised : (Color?)null; edge = null; ink = over ? Look.Ink : Look.Dim; }
            Look.Box(g, box, Look.Px(8), fill, edge);
            if (Focused && ShowFocusCues) Look.Box(g, new RectangleF(3, 3, Width - 7, Height - 7), Look.Px(6), null, main ? Look.AccentInk : Look.Accent, 1.5f);
            const TextFormatFlags flags = TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine;
            var width = TextRenderer.MeasureText(Words, Font, Size.Empty, TextFormatFlags.NoPadding).Width; var x = (Width - width - IconWidth) / 2;
            if (iconFont != null) TextRenderer.DrawText(g, icon, iconFont, new Rectangle(x, 1, IconWidth, Height), ink, flags);
            TextRenderer.DrawText(g, Words, Font, new Rectangle(x + IconWidth, 0, width + 4, Height - 1), ink, flags);
        }
    }

    /// <summary>A rounded box around other controls.</summary>
    class Card : Panel
    {
        public Card() { DoubleBuffered = true; ResizeRedraw = true; BackColor = Look.Back; Dock = DockStyle.Fill; Margin = new Padding(0); Padding = new Padding(Look.Px(7)); }
        protected override void OnPaint(PaintEventArgs e) { Look.Box(e.Graphics, new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f), Look.Px(10), Look.Surface, Look.Edge); }
    }

    /// <summary>The logo and name on the left, and whether the game is open on the right.</summary>
    class Header : Control
    {
        readonly Font name = new Font("Segoe UI Semibold", 15f), small = new Font("Segoe UI", 9.5f); bool open;

        public Header()
        {
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
            TabStop = false; Dock = DockStyle.Fill; Height = Look.Px(44); Margin = new Padding(0, 0, 0, Look.Px(18)); AccessibleName = "Pingu's Compiler";
        }

        public bool GameOpen { get { return open; } set { if (open == value) return; open = value; Invalidate(); } }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics; g.Clear(Look.Back); var s = Look.Px(44); const TextFormatFlags flags = TextFormatFlags.NoPadding | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPrefix;
            Look.Logo(g, new RectangleF(0, 0, s - 1, s - 1));
            TextRenderer.DrawText(g, "Pingu's Compiler", name, new Rectangle(s + Look.Px(14), 0, Width, s - 2), Look.Ink, flags);
            var text = open ? "Black Ops III is open" : "Black Ops III is closed"; var w = TextRenderer.MeasureText(text, small, Size.Empty, TextFormatFlags.NoPadding).Width;
            var h = Look.Px(30); var pill = new RectangleF(Width - w - Look.Px(42), (s - h) / 2, w + Look.Px(41), h);
            Look.Box(g, pill, h / 2f - 0.5f, Look.Surface, Look.Edge);
            var dot = Look.Px(8); using (var b = new SolidBrush(open ? Look.Good : Look.Off)) g.FillEllipse(b, pill.X + Look.Px(14), pill.Y + (h - dot) / 2f, dot, dot);
            TextRenderer.DrawText(g, text, small, new Rectangle((int)pill.X + Look.Px(29), (int)pill.Y, w + 4, h - 1), open ? Look.Ink : Look.Dim, flags);
        }
    }

    /// <summary>A slim scrollbar for a list with equal rows. Windows only has a white one that goes with our rows.</summary>
    class SlimBar : Control
    {
        readonly ListView list; int top = -1, grab = -1; bool over;

        public SlimBar(ListView list)
        {
            this.list = list; TabStop = false; Dock = DockStyle.Right; Width = Look.Px(10); BackColor = Look.Surface; Visible = false;
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
        }

        int RowsShown { get { return Math.Max(1, Height / (list.Items.Count == 0 ? Look.Px(60) : Math.Max(1, list.Items[0].Bounds.Height))); } }
        int Last { get { return Math.Max(0, list.Items.Count - RowsShown); } }
        int ThumbHeight { get { return Math.Max(Look.Px(28), Height * RowsShown / Math.Max(1, list.Items.Count)); } }
        int ThumbTop { get { return Last == 0 ? 0 : (Height - ThumbHeight) * Math.Min(top, Last) / Last; } }

        /// <summary>Follows the list. Cheap enough to call on every drawn row.</summary>
        public void Follow()
        {
            var now = list.TopItem == null ? 0 : list.TopItem.Index; if (now == top) return;
            top = now; Invalidate();
        }

        public void Fit() { top = -1; Follow(); Visible = Last > 0; Invalidate(); }

        protected override void OnMouseEnter(EventArgs e) { over = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { over = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnMouseUp(MouseEventArgs e) { grab = -1; Invalidate(); base.OnMouseUp(e); }
        protected override void OnMouseDown(MouseEventArgs e)
        {
            var inside = e.Y >= ThumbTop && e.Y < ThumbTop + ThumbHeight; grab = inside ? e.Y - ThumbTop : ThumbHeight / 2; Drag(e.Y); base.OnMouseDown(e);
        }
        protected override void OnMouseMove(MouseEventArgs e) { if (grab >= 0) Drag(e.Y); base.OnMouseMove(e); }

        void Drag(int y)
        {
            var room = Height - ThumbHeight; if (room <= 0 || Last == 0) return;
            list.TopItem = list.Items[Math.Max(0, Math.Min(Last, (int)Math.Round((y - grab) * (double)Last / room)))]; Follow();
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            e.Graphics.Clear(Look.Surface); if (Last == 0) return;
            var w = Look.Px(5); Look.Box(e.Graphics, new RectangleF(Width - w - 1, ThumbTop + 2, w, ThumbHeight - 5), w / 2f - 0.1f, over || grab >= 0 ? Look.Off : Look.Edge, null);
        }
    }

    /// <summary>What the list shows before there is anything in it.</summary>
    class EmptyList : Control
    {
        readonly Font big = new Font("Segoe UI Semibold", 12f), small = new Font("Segoe UI", 9.75f), icon = Look.Icons(26f);

        public EmptyList() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true); TabStop = false; Dock = DockStyle.Fill; }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics; g.Clear(Look.Surface); var y = Height / 2 - Look.Px(58); const TextFormatFlags flags = TextFormatFlags.HorizontalCenter | TextFormatFlags.Top;
            if (icon != null) TextRenderer.DrawText(g, Look.Folder, icon, new Rectangle(0, y, Width, Look.Px(48)), Look.Accent, flags);
            TextRenderer.DrawText(g, "Add your first menu", big, new Rectangle(0, y + Look.Px(56), Width, Look.Px(28)), Look.Ink, flags);
            TextRenderer.DrawText(g, "Choose a menu's folder, or drag it in here. It stays in this list.", small, new Rectangle(0, y + Look.Px(86), Width, Look.Px(24)), Look.Dim, flags);
        }
    }
}
