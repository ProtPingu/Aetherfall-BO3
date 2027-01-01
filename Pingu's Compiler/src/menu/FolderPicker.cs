using System;
using System.Runtime.InteropServices;

namespace PinguCompiler
{
    /// <summary>The normal Explorer-style window, set to choose a folder.</summary>
    static class FolderPicker
    {
        /// <summary>The chosen folder, or null if the user cancelled.</summary>
        public static string Show(IntPtr owner, string title, string start)
        {
            var dialog = (IFileOpenDialog)new FileOpenDialog();
            try
            {
                uint options; dialog.GetOptions(out options);
                dialog.SetOptions(options | 0x20 | 0x40 | 0x800); // folders only, real files only, must exist
                dialog.SetTitle(title); dialog.SetOkButtonLabel("Choose this folder");
                IShellItem item; var id = typeof(IShellItem).GUID;
                if (start != null && SHCreateItemFromParsingName(start, IntPtr.Zero, ref id, out item) == 0) dialog.SetFolder(item);
                var result = dialog.Show(owner);
                if (result == unchecked((int)0x800704C7)) return null;
                Marshal.ThrowExceptionForHR(result);
                string path; dialog.GetResult(out item); item.GetDisplayName(0x80058000, out path);
                return path;
            }
            finally { Marshal.ReleaseComObject(dialog); }
        }

        [DllImport("shell32", CharSet = CharSet.Unicode)]
        static extern int SHCreateItemFromParsingName(string path, IntPtr context, ref Guid id, out IShellItem item);

        [ComImport, Guid("DC1C5A9C-E88A-4dde-A5A1-60F82A20AEF7")] class FileOpenDialog { }

        // The order of the methods is fixed by Windows.
        [ComImport, Guid("42f85136-db7e-439c-85f1-e4075d135fc8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        interface IFileOpenDialog
        {
            [PreserveSig] int Show(IntPtr owner);
            void SetFileTypes(uint count, IntPtr types);
            void SetFileTypeIndex(uint index);
            void GetFileTypeIndex(out uint index);
            void Advise(IntPtr events, out uint cookie);
            void Unadvise(uint cookie);
            void SetOptions(uint options);
            void GetOptions(out uint options);
            void SetDefaultFolder(IShellItem item);
            void SetFolder(IShellItem item);
            void GetFolder(out IShellItem item);
            void GetCurrentSelection(out IShellItem item);
            void SetFileName([MarshalAs(UnmanagedType.LPWStr)] string name);
            void GetFileName([MarshalAs(UnmanagedType.LPWStr)] out string name);
            void SetTitle([MarshalAs(UnmanagedType.LPWStr)] string title);
            void SetOkButtonLabel([MarshalAs(UnmanagedType.LPWStr)] string text);
            void SetFileNameLabel([MarshalAs(UnmanagedType.LPWStr)] string text);
            void GetResult(out IShellItem item);
        }

        [ComImport, Guid("43826D1E-E718-42EE-BC55-A1E261C37BFE"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        interface IShellItem
        {
            void BindToHandler(IntPtr context, ref Guid handler, ref Guid id, out IntPtr result);
            void GetParent(out IShellItem item);
            void GetDisplayName(uint form, [MarshalAs(UnmanagedType.LPWStr)] out string name);
        }
    }
}
