using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;

namespace PinguCompiler
{
    /// <summary>A script project folder, or one compiled script file.</summary>
    class SavedMenu
    {
        public string Name, Path, Hash; // Hash: a compiled file as it was when last trusted
        public bool Exists { get { return Directory.Exists(Path) || File.Exists(Path); } }
        public bool IsFolder { get { return Directory.Exists(Path); } }
    }

    /// <summary>The list, kept in "saved menus.txt" next to the program: one "name, tab, path" per line, with a checksum after the path of a compiled file.</summary>
    class SavedMenus
    {
        readonly string file;
        public readonly List<SavedMenu> Items = new List<SavedMenu>();

        public SavedMenus(string file)
        {
            this.file = file;
            if (!File.Exists(file)) return;
            foreach (var line in File.ReadAllLines(file))
            {
                var parts = line.Split('\t');
                if (parts.Length >= 2 && parts[1].Trim() != "") Items.Add(new SavedMenu { Name = parts[0], Path = parts[1].Trim(), Hash = parts.Length > 2 && parts[2].Trim() != "" ? parts[2].Trim() : null });
            }
        }

        public void Save()
        {
            var temp = file + ".new"; // so that a crash halfway cannot lose the list
            File.WriteAllLines(temp, Items.Select(m => m.Name + "\t" + m.Path + (m.Hash == null ? "" : "\t" + m.Hash)), new UTF8Encoding(false));
            if (File.Exists(file)) File.Replace(temp, file, null); else File.Move(temp, file);
        }

        /// <summary>Checks that there is something to inject, then adds it. A menu already in the list is returned as it is.</summary>
        public SavedMenu Add(string path)
        {
            path = Path.GetFullPath(path);
            if (path.Length > 3) path = path.TrimEnd('\\');
            if (Directory.Exists(path))
            {
                // someone who picked the scripts folder inside a project means the project
                var parent = Path.GetDirectoryName(path);
                if (parent != null && !File.Exists(Path.Combine(path, "gsc.conf")) && File.Exists(Path.Combine(parent, "gsc.conf")) &&
                    Path.GetFileName(path).Equals("scripts", StringComparison.OrdinalIgnoreCase)) path = parent;
                if (!HasScripts(Project.Load(path).Scripts))
                    throw new BuildError("There are no .gsc scripts in " + path);
            }
            else if (!File.Exists(path)) throw new BuildError("Not found: " + path);
            else if (!CompiledScript.Is(path))
                throw new BuildError(Path.GetFileName(path) + " is a source script, not a compiled one. Add the folder it is in instead.");

            var same = Items.FirstOrDefault(m => m.Path.Equals(path, StringComparison.OrdinalIgnoreCase));
            if (same != null) return same;
            var name = Directory.Exists(path) ? Path.GetFileName(path) : Path.GetFileNameWithoutExtension(path);
            var item = new SavedMenu { Name = name == "" ? path : name, Path = path };
            if (!item.IsFolder)
            {
                var hash = Guard.Hash(File.ReadAllBytes(path)); var recorded = Guard.Recorded(path);
                if (recorded == null || recorded == hash) item.Hash = hash; // otherwise Inject asks about it
            }
            Items.Add(item); Save();
            return item;
        }

        static bool HasScripts(string folder)
        {
            try { return Directory.EnumerateFiles(folder, "*.gsc", SearchOption.AllDirectories).Any(f => f.EndsWith(".gsc", StringComparison.OrdinalIgnoreCase)); }
            catch (UnauthorizedAccessException) { throw new BuildError("Windows does not allow reading everything in " + folder + ". Pick the menu's own folder."); }
        }

        public void Rename(SavedMenu item, string name)
        {
            name = (name ?? "").Replace('\t', ' ').Trim();
            if (name == "") return;
            item.Name = name; Save();
        }

        public void Remove(SavedMenu item) { Items.Remove(item); Save(); }
    }
}
