// Apparence noire de Picasa 3.9, appliquée à une COPIE des fichiers de l'utilisateur.
// Seules des couleurs changent ; aucune taille de fichier ne change. Aucun fichier de Google n'est fourni.
using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;

public static class NexioPicasaSombre
{
    static readonly Encoding L1 = Encoding.GetEncoding(28591);
    static int I32(byte[] d, int k) { return BitConverter.ToInt32(d, k); }
    static int F(int l) { return (int)Math.Round(238 - l * (238 - 14) / 255.0); }

    static void Px(byte[] b, int k)
    {
        int a = b[k + 3]; if (a == 0) return;
        int x = Math.Min(255, b[k] * 255 / a), y = Math.Min(255, b[k + 1] * 255 / a), z = Math.Min(255, b[k + 2] * 255 / a);
        if (Math.Max(x, Math.Max(y, z)) - Math.Min(x, Math.Min(y, z)) > 34) return;
        byte v = (byte)(F((x + y + z) / 3) * a / 255);
        b[k] = b[k + 1] = b[k + 2] = v;
    }
    static void Gris(byte[] b, int k, int v) { b[k] = b[k + 1] = b[k + 2] = (byte)v; }

    // Images et textes de l'interface (runtime\respack.yt).
    public static byte[] Images(byte[] d)
    {
        int o = I32(d, 0); if (o < 4 || o > d.Length - 4) throw new Exception("respack.yt");
        int nb = I32(d, o); if (nb < 1 || nb > 100000) throw new Exception("respack.yt");
        var noms = new List<string>(); var debuts = new List<int>(); int p = o + 4;
        for (int i = 0; i < nb; i++)
        {
            int f = Array.IndexOf(d, (byte)0, p); if (f < 0 || f + 5 > d.Length) throw new Exception("respack.yt");
            noms.Add(L1.GetString(d, p, f - p)); int a = I32(d, f + 1);
            if (a < 4 || a >= o) throw new Exception("respack.yt"); debuts.Add(a); p = f + 5;
        }
        var tri = new List<int>(new HashSet<int>(debuts)); tri.Add(o); tri.Sort();
        var textes = new Dictionary<string, int> {
            { "headerpanel/text(Description): album_description", 0xD0 }, { "headerpanel/text(sync): sync_label", 0xB4 },
            { "faceheaderpanel/text(sync): sync_label", 0xB4 }, { "headerpanel/static(Album Title): album_title", 0xF4 },
            { "faceheaderpanel/static(Album Title): album_title", 0xF4 }, { "unknownfaceheaderpanel/static(Album Title): album_title", 0xF4 } };
        var garde = new Regex(@"colou?r|wheel|logo|splash|dropper|/yt$", RegexOptions.IgnoreCase);
        var texte = new Regex(@"/#?(text|static)\b"); var ligne = new Regex(@"Property typecolor [^\n]*");
        byte[] b = (byte[])d.Clone(); var vus = new HashSet<int>();
        for (int i = 0; i < nb; i++)
        {
            string n = noms[i]; int a = debuts[i]; if (!vus.Add(a)) continue;
            int fin = tri[tri.BinarySearch(a) + 1];
            if (n.StartsWith("tre:"))
            {
                string t0 = L1.GetString(b, a, fin - a);
                string t1 = ligne.Replace(t0, m => m.Value.Replace("CC000000", "CCFFFFFF").Replace("FF000000", "FFF0F0F0").Replace("99000000", "99FFFFFF"));
                if (t1.Length != t0.Length) throw new Exception(n);
                Buffer.BlockCopy(L1.GetBytes(t1), 0, b, a, fin - a); continue;
            }
            if (garde.IsMatch(n)) continue;
            // Listes déroulantes : leur texte est noir dans le programme, la case reste blanche.
            if (n.Contains("/popuplist") && !n.Contains("addto")) continue;
            if (fin - a < 17) continue;
            int type = d[a + 12]; int k0, pas, k1;
            if (type == 2) { k0 = a + 13; pas = 5; k1 = a + 14; } else if (type == 1) { k0 = a + 14; pas = 5; k1 = fin; } else continue;
            if (type == 1 && (fin - a - 13) % 5 != 0) { k1 = fin - 3; }
            int amax = 0; long tot = 0, coul = 0;
            for (int k = k0; k < k1; k += pas)
            {
                amax = Math.Max(amax, d[k + 3]); if (d[k + 3] <= 128) continue;
                int m = type == 1 ? d[k - 1] : 1; tot += m;
                if (Math.Max(d[k], Math.Max(d[k + 1], d[k + 2])) - Math.Min(d[k], Math.Min(d[k + 1], d[k + 2])) > 34) coul += m;
            }
            if (coul / (double)Math.Max(1, tot) > .25) continue;   // icône en couleurs
            string c = n.StartsWith("layer:") ? n.Substring(6) : n; int gris;
            if (textes.TryGetValue(c, out gris)) { if (type != 2) throw new Exception(n); Gris(b, a + 13, gris); b[a + 16] = 255; continue; }
            if (c == "insetleft2/insetleft") { for (int k = k0; k < k1; k += pas) if (d[k + 3] == 255) Gris(b, k, d[k] == 0xe2 ? 0x12 : d[k] < 0xe2 ? 0x0c : 0x1c); continue; }
            if (c == "insetleft/insetleft") { for (int k = k0; k < k1; k += pas) if (d[k + 3] == 255) Gris(b, k, d[k] == 0x80 ? 0x0c : 0x22); continue; }
            if (type == 2 && texte.IsMatch(n) && d[a + 16] == 255 && Math.Min(d[a + 13], Math.Min(d[a + 14], d[a + 15])) >= 0x90) continue;
            if (amax < 200) continue;                              // ombre
            for (int k = k0; k < k1; k += pas) Px(b, k);
        }
        return b;
    }

    // Quatre couleurs de texte écrites dans le programme. Chaque endroit doit être trouvé une seule fois.
    public static byte[] Programme(byte[] d)
    {
        byte[] b = (byte[])d.Clone(); const string G = "C784248C0000004D4D4DFF", C = "C784248C000000D8D8D8FF";
        Un(d, b, G + "0F86", C + "0F86"); Un(d, b, G + "7505C644", C + "7505C644"); Un(d, b, G + "807C24", C + "807C24");
        Un(d, b, "0BD18950040BF10BF989700833DB89780C53", "0BD18950040BF10BF989700833DB89780C51");
        return b;
    }
    static byte[] Hex(string h) { var r = new byte[h.Length / 2]; for (int i = 0; i < r.Length; i++) r[i] = Convert.ToByte(h.Substring(2 * i, 2), 16); return r; }
    static void Un(byte[] d, byte[] b, string avant, string apres)
    {
        byte[] x = Hex(avant), y = Hex(apres); int trouve = -1;
        for (int k = Array.IndexOf(d, x[0]); k >= 0 && k <= d.Length - x.Length; k = Array.IndexOf(d, x[0], k + 1))
        {
            int j = 1; while (j < x.Length && d[k + j] == x[j]) j++;
            if (j == x.Length) { if (trouve >= 0) throw new Exception("Picasa3.exe"); trouve = k; }
        }
        if (trouve < 0) throw new Exception("Picasa3.exe"); Buffer.BlockCopy(y, 0, b, trouve, y.Length);
    }

    public static byte[] Constantes(byte[] d)
    {
        string t = L1.GetString(d);
        foreach (var v in "alist_bgcolor=0xFF121212 alist_hicolor_win=0xFF2F4E63 alist_hicolor2_win=0xFF242424 alist_catcolor=0xFF1E1E1E alist_stickycolor=0xFF1A1A1A alist_dotcolor=0xFF555555 alabel_hicol=#1c1c1c alabel_fldrcol=#121212 alabel_fldrhicol=#1c1c1c alabel_albumcol=#121212 alabel_albumhicol=#1c1c1c alabel_darktext=#F0F0F0 alayout_titleColor=#FFFFFF".Split(' '))
        {
            var r = new Regex("^" + v.Split('=')[0] + @"=[^\r\n]*", RegexOptions.Multiline);
            if (r.Matches(t).Count != 1) throw new Exception("constants.ui"); t = r.Replace(t, v);
        }
        return L1.GetBytes(t);
    }
}
