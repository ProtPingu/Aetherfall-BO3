using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;

namespace PinguCompiler
{
    /// <summary>An error the user can act on. Shown without a stack trace.</summary>
    class BuildError : Exception { public BuildError(string m) : base(m) { } }

    enum Kind { Word, Text, Symbol }

    struct Token
    {
        public Kind Kind; public string Value; public int Start;
        public int End { get { return Start + Value.Length; } }
    }

    /// <summary>All scripts of a project joined into one text, which is how the engine wants them.
    /// Every pass keeps the line count, so an engine line always maps back to a file.</summary>
    class Source
    {
        public string Text;
        public readonly List<string> Warnings = new List<string>();
        readonly List<KeyValuePair<string, int>> origin = new List<KeyValuePair<string, int>>();

        public static Source Load(string folder)
        {
            // Windows also matches *.gsc to .gscc, our own output
            var files = Directory.GetFiles(folder, "*.gsc", SearchOption.AllDirectories)
                .Where(f => f.EndsWith(".gsc", StringComparison.OrdinalIgnoreCase)).ToArray();
            Array.Sort(files, StringComparer.OrdinalIgnoreCase);
            if (files.Length == 0) throw new BuildError("No .gsc files in " + folder);
            var s = new Source();
            var sb = new StringBuilder();
            foreach (var file in files)
            {
                var text = File.ReadAllText(file);
                if (text.StartsWith("\u0080GSC") || text.StartsWith("\uFFFDGSC"))
                    throw new BuildError(file + " is already compiled. Only source scripts can be built.");
                var n = 0;
                foreach (var line in text.Replace("\r\n", "\n").Replace('\r', '\n').Split('\n'))
                {
                    sb.Append(line).Append('\n');
                    s.origin.Add(new KeyValuePair<string, int>(file, ++n));
                }
            }
            s.Text = sb.ToString();
            return s;
        }

        /// <summary>file(line,column) in the form that editors make clickable.</summary>
        public string Where(int line, int column)
        {
            if (origin.Count == 0) return "";
            var o = origin[Math.Max(0, Math.Min(line, origin.Count - 1))];
            return string.Format("{0}({1},{2})", o.Key, o.Value, column + 1);
        }

        public string WhereAt(int position)
        {
            var line = 0; var start = 0;
            for (var i = 0; i < position; i++) if (Text[i] == '\n') { line++; start = i + 1; }
            return Where(line, position - start);
        }

        static bool IsWord(char c) { return char.IsLetterOrDigit(c) || c == '_'; }

        /// <summary>Splits into tokens. Comments and /# dev blocks #/ are left out.</summary>
        public List<Token> Scan()
        {
            var t = Text; var list = new List<Token>(); var i = 0;
            while (i < t.Length)
            {
                var c = t[i]; var next = i + 1 < t.Length ? t[i + 1] : '\0';
                if (char.IsWhiteSpace(c)) { i++; continue; }
                if (c == '/' && next == '/') { while (i < t.Length && t[i] != '\n') i++; continue; }
                if (c == '/' && (next == '*' || next == '#'))
                {
                    var end = t.IndexOf(next == '*' ? "*/" : "#/", i + 2, StringComparison.Ordinal);
                    if (end < 0) throw new BuildError(WhereAt(i) + ": error: this comment is never closed");
                    i = end + 2; continue;
                }
                var start = i; Kind kind;
                if (c == '"')
                {
                    kind = Kind.Text; i++;
                    while (i < t.Length && t[i] != '"' && t[i] != '\n') i += t[i] == '\\' && i + 1 < t.Length ? 2 : 1;
                    if (i >= t.Length || t[i] != '"') throw new BuildError(WhereAt(start) + ": error: this string is never closed");
                    i++;
                }
                else if (c == '$')
                {
                    kind = Kind.Text; i = t.IndexOf('$', i + 1) + 1;
                    if (i == 0) throw new BuildError(WhereAt(start) + ": error: this $ string is never closed");
                }
                else if (IsWord(c)) { kind = Kind.Word; while (i < t.Length && IsWord(t[i])) i++; }
                else
                {
                    kind = Kind.Symbol;
                    i += (c == next && "&|:=+-<>".IndexOf(c) >= 0) || (c == '&' && next == '=') ? 2 : 1;
                }
                list.Add(new Token { Kind = kind, Value = t.Substring(start, i - start), Start = start });
            }
            return list;
        }

        static void Blank(char[] text, int from, int to)
        {
            for (var i = from; i < to; i++) if (text[i] != '\n') text[i] = ' ';
        }

        /// <summary>#ifdef, #ifndef, #else and #endif.</summary>
        public void Conditionals(IEnumerable<string> symbols)
        {
            var on = new HashSet<string>(symbols.Select(x => x.Trim()), StringComparer.OrdinalIgnoreCase);
            var text = Text.ToCharArray(); var tokens = Scan();
            // for each open block: was the outside active, is this branch, where it began, seen #else
            var open = new Stack<Tuple<bool, bool, int, bool>>();
            var active = true; var offFrom = 0;
            for (var i = 0; i + 1 < tokens.Count; i++)
            {
                if (tokens[i].Value != "#" || tokens[i + 1].Start != tokens[i].End) continue;
                var at = tokens[i].Start; var word = tokens[i + 1].Value; var end = tokens[i + 1].End; var was = active;
                if (word == "ifdef" || word == "ifndef")
                {
                    if (i + 2 >= tokens.Count || tokens[i + 2].Kind != Kind.Word)
                        throw new BuildError(WhereAt(at) + ": error: #" + word + " needs a symbol name");
                    end = tokens[i + 2].End;
                    var branch = on.Contains(tokens[i + 2].Value) == (word == "ifdef");
                    open.Push(Tuple.Create(active, branch, at, false));
                    active = active && branch;
                }
                else if (word == "else" || word == "endif")
                {
                    if (open.Count == 0) throw new BuildError(WhereAt(at) + ": error: #" + word + " without an #ifdef");
                    var b = open.Pop();
                    if (word == "endif") active = b.Item1;
                    else
                    {
                        if (b.Item4) throw new BuildError(WhereAt(at) + ": error: second #else in one #ifdef");
                        open.Push(Tuple.Create(b.Item1, !b.Item2, b.Item3, true));
                        active = b.Item1 && !b.Item2;
                    }
                }
                else continue;
                if (!was) Blank(text, offFrom, at);
                Blank(text, at, end);
                if (!active) offFrom = was ? end : Math.Max(offFrom, end);
            }
            if (open.Count > 0) throw new BuildError(WhereAt(open.Peek().Item3) + ": error: this #ifdef has no #endif");
            Text = new string(text);
        }

        static readonly HashSet<string> BeforeValue = new HashSet<string> { "return", "case", "thread", "in", "and", "or", "not", "else" };

        /// <summary>Turns official mod tools and ACTS spelling into what the engine reads:
        /// #using, &amp;func, #define NAME value, private functions and #precache.</summary>
        public void ModToolsSyntax()
        {
            var tokens = Scan(); var sb = new StringBuilder(); var copied = 0; var depth = 0;
            Action<int, int, string> replace = (from, to, with) =>
            {
                sb.Append(Text, copied, from - copied).Append(with); copied = to;
            };
            for (var i = 0; i < tokens.Count; i++)
            {
                var k = tokens[i];
                var next = i + 1 < tokens.Count ? tokens[i + 1] : new Token { Value = "" };
                if (k.Kind == Kind.Symbol && k.Value == "{") depth++;
                else if (k.Kind == Kind.Symbol && k.Value == "}") depth--;
                else if (k.Value == "&" && next.Kind == Kind.Word && !char.IsDigit(next.Value[0]))
                {
                    var p = i > 0 ? tokens[i - 1] : new Token { Value = "", Kind = Kind.Symbol };
                    var binary = p.Kind == Kind.Text || p.Value == ")" || p.Value == "]" ||
                                 (p.Kind == Kind.Word && !BeforeValue.Contains(p.Value.ToLowerInvariant()));
                    if (binary) continue;
                    var spaced = i + 2 < tokens.Count && tokens[i + 2].Value == "::";
                    replace(k.Start, k.End, spaced ? " " : "::");
                }
                // the engine accepts #using, but then adds "#using" itself to the scripts the game must load, which crashes it
                else if (k.Value == "#" && next.Start == k.End && next.Value == "using") replace(k.Start, next.End, "#include");
                else if (depth == 0 && k.Value == "private" && next.Kind == Kind.Word) replace(k.Start, k.End, "       ");
                else if (k.Value == "#" && next.Start == k.End && next.Value == "define" && i + 3 < tokens.Count && tokens[i + 3].Value != "=")
                {
                    var name = tokens[i + 2];
                    var eol = Text.IndexOf('\n', name.End);
                    var last = i + 3;
                    while (last < tokens.Count && tokens[last].Start < eol) last++;
                    if (last == i + 3 || (tokens[i + 3].Value == "(" && tokens[i + 3].Start == name.End))
                        throw new BuildError(WhereAt(k.Start) + ": error: only #define NAME value is supported, not macros");
                    var end = tokens[last - 1];
                    replace(name.End, name.End, " =");
                    if (end.Value != ";") replace(end.End, end.End, ";");
                    i = last - 1;
                }
                else if (k.Value == "#" && next.Start == k.End && next.Value == "precache")
                {
                    Warnings.Add(WhereAt(k.Start) + ": warning: #precache does nothing in an injected script; line ignored");
                    var end = i; while (end < tokens.Count && tokens[end].Value != ";") end++;
                    if (end == tokens.Count) throw new BuildError(WhereAt(k.Start) + ": error: #precache needs a ; at the end");
                    replace(k.Start, tokens[end].End, new string('\n', Text.Substring(k.Start, tokens[end].End - k.Start).Count(c => c == '\n')));
                    i = end;
                }
                else if (k.Value == "#" && next.Start == k.End && (next.Value == "insert" || next.Value == "using_animtree"))
                    throw new BuildError(WhereAt(k.Start) + ": error: #" + next.Value + " is not supported");
            }
            sb.Append(Text, copied, Text.Length - copied);
            Text = sb.ToString();
        }

        /// <summary>Reports every function defined twice, with both places. The engine gives no line for this.</summary>
        public void CheckDuplicates()
        {
            var seen = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
            var errors = new List<string>(); var tokens = Scan(); var depth = 0;
            for (var i = 0; i < tokens.Count; i++)
            {
                if (tokens[i].Value == "{") { depth++; continue; }
                if (tokens[i].Value == "}") { depth--; continue; }
                if (depth != 0 || tokens[i].Kind != Kind.Word || tokens[i].Value == "autoexec") continue;
                if (i + 1 >= tokens.Count || tokens[i + 1].Value != "(") continue;
                if (i > 0 && (tokens[i - 1].Value == "::" || tokens[i - 1].Value == "#")) continue; // detours, directives
                var close = i + 1; var nested = 0;
                for (; close < tokens.Count; close++)
                {
                    if (tokens[close].Value == "(") nested++;
                    if (tokens[close].Value == ")" && --nested == 0) break;
                }
                if (close + 1 >= tokens.Count || tokens[close + 1].Value != "{") continue;
                int first;
                if (seen.TryGetValue(tokens[i].Value, out first))
                    errors.Add(WhereAt(tokens[i].Start) + ": error: function '" + tokens[i].Value + "' is already defined at " + WhereAt(first));
                else seen[tokens[i].Value] = tokens[i].Start;
                i = close;
            }
            if (errors.Count > 0) throw new BuildError(string.Join("\n", errors));
        }
    }
}
