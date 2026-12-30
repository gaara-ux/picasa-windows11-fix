// Lance la copie portable de Picasa avec sa propre base de photos (dossier Donnees).
// Le réglage AppLocalDataPath est remis comme avant dès que Picasa se ferme.
using System;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

static class LanceurPicasa
{
    const string Cle = @"Software\Google\Picasa\Picasa2\Preferences", Nom = "AppLocalDataPath";
    static string T(string f, string e) { return CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "fr" ? f : e; }
    static void Dire(string t) { MessageBox.Show(t, "Picasa portable", MessageBoxButtons.OK, MessageBoxIcon.Information); }
    static bool Ouvert() { var l = Process.GetProcessesByName("Picasa3"); foreach (var p in l) p.Dispose(); return l.Length > 0; }

    [STAThread]
    static int Main(string[] args)
    {
        string ici = AppDomain.CurrentDomain.BaseDirectory, exe = Path.Combine(ici, @"Picasa3\Picasa3.exe");
        string donnees = Path.Combine(ici, "Donnees") + @"\", note = Path.Combine(donnees, "reglage-avant.txt");
        try
        {
            bool seul; using (new Mutex(true, "NexioPicasaPortable", out seul))
            {
                if (!seul || Ouvert()) { Dire(T("Picasa est déjà ouvert. Fermez-le, puis recommencez.", "Picasa is already open. Close it, then try again.")); return 1; }
                Directory.CreateDirectory(donnees);
                using (RegistryKey k = Registry.CurrentUser.CreateSubKey(Cle))
                {
                    // La note existe encore : la dernière fermeture a été coupée. Elle contient le vrai ancien réglage.
                    if (!File.Exists(note)) File.WriteAllText(note, (k.GetValue(Nom) as string) ?? "");
                    string avant = File.ReadAllText(note);
                    k.SetValue(Nom, donnees);
                    try
                    {
                        var i = new ProcessStartInfo(exe) { UseShellExecute = false, WorkingDirectory = Path.GetDirectoryName(exe) };
                        i.EnvironmentVariables["__COMPAT_LAYER"] = "GDIDPISCALING DPIUNAWARE";
                        if (args.Length > 0) i.Arguments = "\"" + args[0].Replace("\"", "") + "\"";
                        using (Process p = Process.Start(i)) p.WaitForExit();
                        Thread.Sleep(1500); while (Ouvert()) Thread.Sleep(1000);   // Picasa peut se relancer lui-même
                    }
                    finally
                    {
                        if (avant.Length > 0) k.SetValue(Nom, avant); else k.DeleteValue(Nom, false);
                        File.Delete(note);
                    }
                }
            }
            return 0;
        }
        catch (Exception e) { Dire(e.Message); return 1; }
    }
}
