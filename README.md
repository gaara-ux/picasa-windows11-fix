# Picasa 3.9 fix for Windows 10 and 11

A small, reversible fix that makes **Google Picasa 3.9** comfortable to use on current Windows.
**Picasa is not included, and the installed Picasa is not modified.** Your photos are not touched.
New: an optional **portable copy**, with a **black look** if you want it.

![The window](capture.png)

![Portable copy with the black look](capture-noir.png)

## Download

Get `Correctif-Picasa.zip` from the [latest release](../../releases/latest).

1. Install Picasa 3.9 yourself.
2. Extract the whole folder, then double-click **Correctif-Picasa.cmd**.
3. Tick what you want, then **Apply choices**. **Undo everything** puts the old settings back.

The window is in French or English, following Windows (set `NEXIO_LANGUE=en` or `fr` to force it). The files are plain, readable scripts and are **not signed**, so Windows may show a warning.

## What it does

| Choice | Effect | Default |
|---|---|---|
| Help links | Open your real browser instead of the retired Internet Explorer | Yes |
| Offline | Blocks Picasa's outgoing connections to closed Google services (Windows Firewall, needs admin) | Yes |
| High-DPI | Sharper text on high-resolution screens | Yes |
| Right-click | Adds "Open in Picasa" to images; your default photo app stays the same | Yes |
| Printing | Avoids a crash when no default printer is set | No |
| MP4 | Shows and plays MP4 files; needs [LAV Filters](https://github.com/Nevcairiel/LAVFilters) 32-bit (needs admin) | No |
| HEIC / AVIF | Makes a JPEG copy next to each photo; needs the Windows HEIF/AV1 codecs | Button |

## Portable version and black look (optional)

**Make a portable version** copies *your* installed Picasa into a new folder, with its own database (your current library can be copied too).
The **black look** is applied to that copy only: it recolours the interface images and four text colours in the copied program.

- The copied program no longer carries Google's signature. Windows 11 **Smart App Control**, if it is on, may block it. Without the black look, the program files stay as they were.
- Some parts stay light: title bar, menus, text boxes, drop-down lists, the People and Properties lists.
- If your Picasa build is not recognised, the copy simply keeps its original look.
- Picasa's preferences stay in the Windows registry, and photos stay where they are. On another PC, set the preferences and folders again.
- The Offline choice covers the installed Picasa, not the portable copy.
- Afterwards you are asked whether to uninstall the original. **No** is the default; try the portable copy first.
- To remove it, close Picasa and delete the folder and its icon. Please do not share the copy: Picasa belongs to Google.

## Tested

On one Windows 11 laptop with Picasa 3.9.141.255: library, search, albums, tags, faces, effects and undo, slideshow, folder import, export, and opening a saved database. Portable copy: creation, library copy, black look in the main screens, recovery after a forced stop.

**Not tested yet:** Windows 10, other Picasa 3.9 builds, uninstalling the original from the fix window, USB import, printing on paper, sending mail through a mail program, databases from older Picasa versions.

**Does not come back:** Google sign-in and online albums.

Keep the extracted folder if you want to undo later. Old settings are saved in `%LOCALAPPDATA%\Nexio\Legacy`.

---

# Correctif Picasa 3.9 pour Windows 10 et 11

Un petit correctif réversible pour bien utiliser **Google Picasa 3.9** sur un Windows récent (essayé sur Windows 11, pas encore sur Windows 10).
**Picasa n'est pas fourni et le Picasa installé n'est pas modifié.** Vos photos ne sont pas touchées.

Nouveau, au choix : une **version portable**, copiée de votre Picasa dans un dossier à part, avec une **apparence noire** possible. La copie noire perd la signature de Google ; le « Contrôle intelligent des applications » de Windows 11 peut la bloquer.

1. Installez Picasa 3.9.
2. Téléchargez `Correctif-Picasa.zip` dans la [dernière version](../../releases/latest) et décompressez tout le dossier.
3. Double-cliquez sur **Correctif-Picasa.cmd**, cochez, puis **Appliquer les choix**. **Tout annuler** remet les anciens réglages.

Les scripts ne sont pas signés : Windows peut afficher un avertissement.

## License

GPL-3.0-or-later. Picasa and Google are trademarks of Google LLC. This project is not affiliated with Google.
