using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;
using TreyarchCompiler;
using TreyarchCompiler.Enums;
using TreyarchCompiler.Utilities;

namespace PinguCompiler
{
    static class Program
    {
        const string Help =
@"Pingu's Compiler - Black Ops III GSC compiler

  pingu build  [folder]     compile the project to compiled.gscc
  pingu inject [folder]     compile, then load it into the running game
  pingu check  [folder]     look for the game and the script to replace; changes nothing
  pingu new    <folder>     make a starter project with VS Code tasks (add --mp for multiplayer)
  pingu verify <file>       check a compiled menu against the .sha256 file next to it

  -o <name>     output name, without extension
  -D<symbol>    define a symbol for #ifdef
  --force       inject even if the game is in the wrong mode, or another script is already in it

The folder defaults to the current one. Settings are read from its gsc.conf.
T7 Compiler's own options --build (inject) and --compile (build) also work.";

        static int Main(string[] args)
        {
            try { if (Console.IsOutputRedirected) Console.OutputEncoding = new UTF8Encoding(false); } // The window reads this
            catch (IOException) { }
            try
            {
                Guard.CheckEngine(AppDomain.CurrentDomain.BaseDirectory); // before Run, which is what loads the engine
                return Run(args);
            }
            catch (BuildError e) { Say(ConsoleColor.Red, e.Message); return 1; }
            catch (IOException e) { Say(ConsoleColor.Red, e.Message); return 1; }
            catch (UnauthorizedAccessException e) { Say(ConsoleColor.Red, e.Message); return 1; }
        }

        static void Say(ConsoleColor color, string text)
        {
            Console.ForegroundColor = color; Console.WriteLine(text); Console.ResetColor();
        }

        static int Run(string[] args)
        {
            string command = null, folder = null, output = null; bool force = false, mp = false; var symbols = new List<string>();
            for (var i = 0; i < args.Length; i++)
            {
                var a = args[i];
                if (a == "--build") command = "inject";
                else if (a == "--compile") command = "build";
                else if (a == "--force") force = true;
                else if (a == "--mp") mp = true;
                else if (a == "-o" && i + 1 < args.Length) output = args[++i];
                else if (a.StartsWith("-D") && a.Length > 2) symbols.Add(a.Substring(2));
                else if (a == "-h" || a == "--help" || a == "/?") command = "help";
                else if (a.StartsWith("-")) throw new BuildError("Unknown option " + a + "\n\n" + Help);
                else if (command == null) command = a.ToLowerInvariant();
                else if (folder == null) folder = a;
                else throw new BuildError("Too many folders: " + a + " (put quotes around a path with spaces)");
            }
            if (command == null || command == "help") { Console.WriteLine(Help); return 0; }
            if (command == "new") return New(folder, mp);
            if (command == "verify") return Verify(folder);
            if (command != "build" && command != "inject" && command != "check") throw new BuildError("Unknown command " + command + "\n\n" + Help);

            var project = Project.Load(folder ?? "."); var target = project.Target;
            foreach (var w in project.Warnings) Say(ConsoleColor.Yellow, w);
            if (command == "check")
            {
                using (var game = Game.Open(false)) { game.Find(target); Ready(game, target); }
                return 0;
            }

            var clock = Stopwatch.StartNew();
            var source = Source.Load(project.Scripts);
            source.Conditionals(project.Symbols.Concat(symbols));
            source.ModToolsSyntax();
            source.CheckDuplicates();
            foreach (var w in source.Warnings) Say(ConsoleColor.Yellow, w);
            var result = Compile(source);

            var path = Path.Combine(project.Folder, (output ?? project.Output) + (result.RequiresGSI ? ".gsic" : ".gscc"));
            Guard.Save(path, result.CompiledScript);
            Say(ConsoleColor.Green, string.Format("Compiled {0} ({1:N0} bytes, {2:0.0}s)", path, result.CompiledScript.Length, clock.Elapsed.TotalSeconds));
            var account = Guard.AccountCalls(result.CompiledScript);
            if (account.Count > 0) Say(ConsoleColor.Yellow, "Careful: this menu can change stats or rewards on your account (" + string.Join(", ", account) + ").");
            if (command == "build") return 0;
            if (result.RequiresGSI)
                throw new BuildError("This script uses detours. Those need T7 Compiler's in-game runtime, which was made for the old\n" +
                                     "game version, so it was compiled but not injected.");
            CompiledScript.CheckPaths(result.CompiledScript);
            return InjectAndWait(target, result.CompiledScript, force, Mode.Of(result.CompiledScript, project.Symbols.Concat(symbols)));
        }

        static int Verify(string file)
        {
            if (file == null || !File.Exists(file)) throw new BuildError("Give the compiled file to check: pingu verify \"compiled.gscc\"");
            var wanted = Guard.Recorded(file);
            if (wanted == null) throw new BuildError("There is no checksum for it. Expected " + file + ".sha256");
            if (Guard.Hash(File.ReadAllBytes(file)) != wanted) throw new BuildError("CHANGED: " + file + " is not the file that was compiled.");
            Say(ConsoleColor.Green, "Unchanged since it was compiled."); return 0;
        }

        static void Ready(Game game, string target)
        {
            if (game.AlreadyReplaced) Say(ConsoleColor.Yellow, "Another script is already injected there.");
            Say(ConsoleColor.Green, "Game found, and " + target + " is loaded.");
            if (game.Mode == "") Say(ConsoleColor.Yellow, "It is not in a zombies or multiplayer lobby yet."); else Say(ConsoleColor.Green, "It is in " + Mode.Name(game.Mode) + ".");
        }

        static int InjectAndWait(string target, byte[] script, bool force, string mode)
        {
            using (var game = Game.Open(true))
            {
                game.Find(target);
                if (game.AlreadyReplaced && !force)
                    throw new BuildError("Not injected: another script is already in the game there. Restore it where you injected it, or restart the game.\n" +
                                         "To replace it anyway, add --force. Restoring will then bring back that script, not the game's own.");
                var problem = Mode.Problem(mode, game.Mode);
                if (problem != null && !force) throw new BuildError("Not injected. " + problem + "\nTo inject it anyway, add --force.");
                game.Inject(target, script);
                Ready(game, target);
                if (game.Mode == Mode.Multiplayer) Say(ConsoleColor.Yellow, "Private and custom matches only. In public ones it is unfair to the others and gets accounts banned.");
                Say(ConsoleColor.Green, "Injected. Start the map now.");
                if (Console.IsInputRedirected) return 0;
                Console.WriteLine("\nBack in the lobby and finished? Press any key here to put the original script back.");
                Console.ReadKey(true);
                Console.WriteLine(game.Restore() ? "Original script restored." : "Nothing to restore: the game has closed or reloaded its scripts.");
                return 0;
            }
        }

        static CompiledCode Compile(Source source)
        {
            CompiledCode code; var real = Console.Out;
            Console.SetOut(TextWriter.Null); // the engine prints timings
            try { code = Compiler.Compile(Platforms.PC, Games.T7, Modes.MP, false, source.Text); }
            finally { Console.SetOut(real); }
            if (code == null) throw new BuildError("The compiler engine returned nothing.");
            if (string.IsNullOrEmpty(code.Error)) return code;
            throw new BuildError(code.Error.Contains("[line=") ? SyntaxError(source) : "error: " + code.Error);
        }

        /// <summary>The engine only gives a line, so ask its parser for the exact place.</summary>
        static string SyntaxError(Source source)
        {
            var parser = typeof(Compiler).Assembly.GetType("TreyarchCompiler.Games.BO3.BO3Syntax", true)
                .GetMethod("ParseCode", BindingFlags.Static | BindingFlags.NonPublic);
            dynamic tree = parser.Invoke(null, new object[] { source.Text });
            var message = tree.ParserMessages[0];
            int line = message.Location.Line, column = message.Location.Column;
            var lines = source.Text.Split('\n');
            var text = line < lines.Length ? lines[line] : "";
            var near = column < text.Length ? text.Substring(column).Trim() : "";
            if (near.Length > 40) near = near.Substring(0, 40) + "...";
            return source.Where(line, column) + ": error: syntax error " + (near == "" ? "at the end of this line" : "near '" + near + "'") +
                   "\n    " + text.Trim() + "\n    (a missing ; or bracket just before this is the usual cause)";
        }

        static int New(string folder, bool mp)
        {
            if (folder == null) throw new BuildError("Give the new project a folder: pingu new \"My Menu\"");
            folder = Path.GetFullPath(folder);
            if (Directory.Exists(folder) && Directory.EnumerateFileSystemEntries(folder).Any()) throw new BuildError(folder + " already has files in it.");
            var exe = Assembly.GetEntryAssembly().Location.Replace("\\", "\\\\");
            Directory.CreateDirectory(Path.Combine(folder, "scripts")); Directory.CreateDirectory(Path.Combine(folder, ".vscode"));
            File.WriteAllText(Path.Combine(folder, "gsc.conf"), "# Symbols for #ifdef. zm or mp also says which mode this is for\nsymbols=" + (mp ? "mp" : "zm") + "\n\ngame=t7\n\n# The game script to replace\nscript=scripts/shared/duplicaterender_mgr.gsc\n");
            File.WriteAllText(Path.Combine(folder, "scripts", "main.gsc"),
@"#include scripts\codescripts\struct;
#include scripts\shared\callbacks_shared;
#include scripts\shared\system_shared;

#namespace my_menu;

autoexec __init__system__()
{
    system::register(""my_menu"", ::__init__, undefined, undefined);
}

__init__()
{
    callback::on_spawned(::on_player_spawned);
}

on_player_spawned()
{
" + (mp ? @"    if(!menu_allowed())
        return;

" : "") + @"    self iprintlnbold(""Hello from Pingu's Compiler"");
}
" + (mp ? @"
// False in a public match with other people in it. Check this before anything your menu does.
menu_allowed()
{
    if(!gamemodeismode(0))
        return true;

    humans = 0;
    foreach(player in getplayers())
    {
        if(!player istestclient())
            humans++;
    }
    return humans <= 1;
}
" : ""));
            const string task = @"    {{ ""label"": ""{0}"", ""type"": ""process"", ""command"": ""{1}"", ""args"": [""{2}"", ""${{workspaceFolder}}""],
      ""group"": {{ ""kind"": ""{3}"", ""isDefault"": true }}, ""presentation"": {{ ""focus"": true, ""clear"": true }},
      ""problemMatcher"": {{ ""owner"": ""gsc"", ""fileLocation"": ""absolute"",
        ""pattern"": {{ ""regexp"": ""^(.*)\\((\\d+),(\\d+)\\): (error|warning): (.*)$"", ""file"": 1, ""line"": 2, ""column"": 3, ""severity"": 4, ""message"": 5 }} }} }}";
            File.WriteAllText(Path.Combine(folder, ".vscode", "tasks.json"), "{\n  \"version\": \"2.0.0\",\n  \"tasks\": [\n" +
                string.Format(task, "GSC: build", exe, "build", "build") + ",\n" + string.Format(task, "GSC: inject", exe, "inject", "test") + "\n  ]\n}\n");
            Say(ConsoleColor.Green, "Made " + folder + "\nIn VS Code, Ctrl+Shift+B builds it.");
            return 0;
        }
    }
}
