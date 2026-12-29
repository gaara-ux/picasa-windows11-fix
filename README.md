# Picasa 3.9 fix for Windows 11

A small, reversible fix that makes **Google Picasa 3.9** comfortable to use on Windows 11.
It only changes Windows settings. **Picasa is not included, and none of its files are modified.** Your photos are not touched.

![The window](capture.png)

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

## Tested

On one Windows 11 laptop with Picasa 3.9.141.255: library, search, albums, tags, faces, effects and undo, slideshow, folder import, export, and opening a saved database.

**Not tested yet:** USB import, printing on paper, sending mail through a mail program, databases from older Picasa versions.

**Does not come back:** Google sign-in and online albums.

Keep the extracted folder if you want to undo later. Old settings are saved in `%LOCALAPPDATA%\Nexio\Legacy`.

---

# Correctif Picasa 3.9 pour Windows 11

Un petit correctif réversible pour bien utiliser **Google Picasa 3.9** sous Windows 11.
Il change seulement des réglages de Windows. **Picasa n'est pas fourni et ses fichiers ne sont pas modifiés.** Vos photos ne sont pas touchées.

1. Installez Picasa 3.9.
2. Téléchargez `Correctif-Picasa.zip` dans la [dernière version](../../releases/latest) et décompressez tout le dossier.
3. Double-cliquez sur **Correctif-Picasa.cmd**, cochez, puis **Appliquer les choix**. **Tout annuler** remet les anciens réglages.

Les scripts ne sont pas signés : Windows peut afficher un avertissement.

## License

GPL-3.0-or-later. Picasa and Google are trademarks of Google LLC. This project is not affiliated with Google.
