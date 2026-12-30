# Correctif Picasa 3.9 pour Windows 10 et 11 (Nexio). Fenêtre autonome autour du module NexioLegacy.
# Aucun fichier de Google n'est fourni, et le Picasa installé n'est pas modifié. Tout est réversible.
#   -SansDroits : n'essaie pas d'obtenir les droits d'administrateur.
#   -Appliquer : applique les correctifs conseillés sans fenêtre ; -Annuler : remet tout.
param([switch]$Appliquer, [switch]$Annuler, [switch]$SansDroits, [string]$Demandeur)
$ErrorActionPreference = 'Stop'
$ici = Split-Path -Parent $MyInvocation.MyCommand.Path
Import-Module (Join-Path $ici 'NexioLegacy\NexioLegacy.psm1') -Force
$profil = 'picasa-3.9'
if ($Appliquer) { Install-NLCorrectif $profil; return }
if ($Annuler) { Restore-NLCorrectif $profil; return }

# Même choix que le module : NEXIO_LANGUE (fr ou en), sinon la langue de Windows.
$fr = if ($env:NEXIO_LANGUE) { $env:NEXIO_LANGUE -eq 'fr' } else { $PSUICulture -like 'fr*' }
function T($f, $e) { if ($fr) { $f } else { $e } }
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$moi = [Security.Principal.WindowsIdentity]::GetCurrent()
$admin = ([Security.Principal.WindowsPrincipal]$moi).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
# Demande les droits. Refus : la fenêtre s'ouvre quand même, avec les choix permis.
if (-not $admin -and -not $SansDroits -and -not $Demandeur) {
    try {
        # Pas de « Start-Process -WindowStyle Hidden » : la fenêtre resterait cachée aussi.
        Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$($MyInvocation.MyCommand.Path)`" -Demandeur $($moi.User.Value)"
        return
    } catch { }
}
# Élevé avec le compte de quelqu'un d'autre : les réglages iraient dans le mauvais compte.
if ($Demandeur -and $Demandeur -ne $moi.User.Value) {
    [void][Windows.Forms.MessageBox]::Show((T "Le compte administrateur utilisé n'est pas le vôtre. Les réglages iraient dans l'autre compte. Rien n'a été changé." "The administrator account used is not yours. Settings would go to the other account. Nothing was changed."), 'Nexio', 'OK', 'Warning')
    return
}
function Coul($h) { [Drawing.ColorTranslator]::FromHtml($h) }
$f = New-Object Windows.Forms.Form
$f.Text = T 'Correctif Picasa pour Windows 10 et 11 - Nexio' 'Picasa fix for Windows 10 and 11 - Nexio'
$f.AutoScaleDimensions = New-Object Drawing.SizeF(96, 96); $f.AutoScaleMode = 'Dpi'
$f.ClientSize = New-Object Drawing.Size(720, 684); $f.StartPosition = 'CenterScreen'
$ico = Join-Path $ici 'nexio.ico'; if (Test-Path $ico) { $f.Icon = New-Object Drawing.Icon($ico) }
$f.FormBorderStyle = 'FixedSingle'; $f.MaximizeBox = $false
$f.BackColor = Coul '#0f1d33'; $f.ForeColor = Coul '#eaf1ff'; $f.Font = New-Object Drawing.Font('Segoe UI', 9.5)
function Etiq($texte, $x, $y, $l, $h, $coul, $taille = 9.5, $gras = $false) {
    $e = New-Object Windows.Forms.Label; $e.Text = $texte; $e.SetBounds($x, $y, $l, $h); $e.ForeColor = Coul $coul
    $e.Font = New-Object Drawing.Font('Segoe UI', [single]$taille, [Drawing.FontStyle]$(if ($gras) { 'Bold' } else { 'Regular' })); $e.UseMnemonic = $false
    $f.Controls.Add($e); $e
}
function Bouton($texte, $x, $l, $fond, $encre, $y = 482) {
    $b = New-Object Windows.Forms.Button; $b.Text = $texte; $b.SetBounds($x, $y, $l, 36); $b.FlatStyle = 'Flat'
    $b.BackColor = Coul $fond; $b.ForeColor = Coul $encre; $b.FlatAppearance.BorderColor = Coul '#2fb8ff'; $f.Controls.Add($b); $b
}
[void](Etiq 'Picasa 3.9' 22 14 400 32 '#eaf1ff' 16 $true)
$trouve = Etiq '' 24 48 670 20 '#9fb6d8' 9
$cases = @{}; $etats = @{}; $tips = New-Object Windows.Forms.ToolTip
$liste = @(Get-NLEtat $profil 3>$null 6>$null)
$y = 80
foreach ($c in $liste) {
    $k = New-Object Windows.Forms.CheckBox; $k.SetBounds(24, $y, 590, 24); $k.Text = $c.Description; $k.UseMnemonic = $false
    $k.ForeColor = Coul '#eaf1ff'; $f.Controls.Add($k); $cases[$c.Correctif] = $k
    [void](Etiq $c.Avertissement 42 ($y + 25) 570 34 '#9fb6d8' 8.5)
    $etats[$c.Correctif] = Etiq '' 616 ($y + 3) 90 20 '#4fd18b' 9
    $y += 65
}
$bA = Bouton (T 'Appliquer les choix' 'Apply choices') 22 190 '#00caff' '#06121f'
$bR = Bouton (T 'Tout annuler' 'Undo everything') 222 150 '#12233c' '#bcdcff'
$bH = Bouton (T 'Photos HEIC et AVIF...' 'HEIC and AVIF photos...') 382 180 '#12233c' '#bcdcff'
$bF = Bouton (T 'Fermer' 'Close') 588 110 '#12233c' '#bcdcff'
$bP = Bouton (T 'Créer une version portable (apparence noire possible)...' 'Make a portable version (black look available)...') 22 540 '#12233c' '#bcdcff' 526
$j = New-Object Windows.Forms.TextBox; $j.Multiline = $true; $j.ReadOnly = $true; $j.ScrollBars = 'Vertical'; $j.BorderStyle = 'FixedSingle'
$j.SetBounds(22, 574, 676, 94); $j.BackColor = Coul '#0a1424'; $j.ForeColor = Coul '#c3d3ef'; $f.Controls.Add($j)
function Note($t) { $j.AppendText("$t`r`n") }

function Rafraichir([switch]$Premier) {
    $l = @(Get-NLEtat $profil 3>$null 6>$null)
    if ($l.Count -eq 0) {
        $trouve.Text = T "Picasa 3.9 n'est pas installé sur ce PC. Installez-le d'abord." 'Picasa 3.9 is not installed on this PC. Install it first.'
        $trouve.ForeColor = Coul '#ffbc5c'; foreach ($b in $bA, $bH, $bP) { $b.Enabled = $false }; return
    }
    $trouve.Text = T "Trouvé sur ce PC. Vos photos et le programme d'origine ne sont pas modifiés." 'Found on this PC. Your photos and the original program are not modified.'
    foreach ($c in $l) {
        $k = $cases[$c.Correctif]; $e = $etats[$c.Correctif]
        $k.Checked = $c.Actif -or ($Premier -and $c.ParDefaut -and $c.Pret -and ($admin -or -not $c.Admin))
        $k.Enabled = $c.Actif -or ($c.Pret -and ($admin -or -not $c.Admin))
        if ($c.Admin -and -not $admin) { $k.Enabled = $false }
        $e.Text = if ($c.Actif) { T 'Actif' 'Active' } elseif (-not $c.Pret) { T 'À installer' 'Not installed' } elseif ($c.Admin -and -not $admin) { T 'Admin requis' 'Needs admin' } else { '' }
        $e.ForeColor = Coul $(if ($c.Actif) { '#4fd18b' } else { '#ffbc5c' })
        $tips.SetToolTip($k, $c.Description)
    }
}
function Faire([scriptblock]$quoi) {
    if (Get-Process Picasa3 -ErrorAction SilentlyContinue) { Note (T 'Fermez Picasa, puis recommencez.' 'Close Picasa, then try again.'); return }
    $f.Cursor = 'WaitCursor'; foreach ($b in $bA, $bR, $bH, $bP) { $b.Enabled = $false }; $f.Refresh()
    try { & $quoi 3>&1 6>&1 | ForEach-Object { Note "$_"; $j.Refresh() } } catch { Note $_.Exception.Message }
    foreach ($b in $bA, $bR, $bH, $bP) { $b.Enabled = $true }; $f.Cursor = 'Default'; Rafraichir
}
$bA.Add_Click({ Faire {
    $l = @(Get-NLEtat $profil 3>$null 6>$null)
    $plus = @($l | Where-Object { $cases[$_.Correctif].Enabled -and $cases[$_.Correctif].Checked -and -not $_.Actif } | ForEach-Object Correctif)
    $moins = @($l | Where-Object { $cases[$_.Correctif].Enabled -and -not $cases[$_.Correctif].Checked -and $_.Actif } | ForEach-Object Correctif)
    if ($moins.Count) { Restore-NLCorrectif $profil -Correctif $moins }
    if ($plus.Count) { Install-NLCorrectif $profil -Correctif $plus }
    if (-not ($plus.Count + $moins.Count)) { T 'Rien à changer.' 'Nothing to change.' }
} })
$bR.Add_Click({ Faire { Restore-NLCorrectif $profil } })
$bH.Add_Click({
    $d = New-Object Windows.Forms.FolderBrowserDialog
    $d.Description = T "Une copie JPEG sera créée à côté de chaque photo. L'original reste intact." 'A JPEG copy is created next to each photo. The original stays intact.'
    if ($d.ShowDialog($f) -eq 'OK') { $dossier = $d.SelectedPath; Faire { Convert-NLImages $profil -Dossier $dossier } }
})
$bP.Add_Click({
    $q = New-Object Windows.Forms.Form; $q.Text = T 'Version portable' 'Portable version'; $q.AutoScaleDimensions = New-Object Drawing.SizeF(96, 96); $q.AutoScaleMode = 'Dpi'
    $q.ClientSize = New-Object Drawing.Size(560, 330); $q.StartPosition = 'CenterParent'; $q.FormBorderStyle = 'FixedDialog'; $q.MaximizeBox = $false; $q.MinimizeBox = $false
    $q.BackColor = $f.BackColor; $q.ForeColor = $f.ForeColor; $q.Font = $f.Font; if ($f.Icon) { $q.Icon = $f.Icon }
    $e = New-Object Windows.Forms.Label; $e.SetBounds(20, 14, 520, 62)
    $e.Text = T "Une copie de votre Picasa est faite dans un dossier à part, avec sa propre base. Le Picasa installé et vos photos ne changent pas." 'A copy of your Picasa is made in a separate folder, with its own database. The installed Picasa and your photos do not change.'
    $l = New-Object Windows.Forms.Label; $l.SetBounds(20, 80, 520, 20); $l.Text = T 'Créer « Picasa portable » dans :' 'Create "Picasa portable" in:'
    $c = New-Object Windows.Forms.TextBox; $c.SetBounds(20, 102, 400, 26); $c.Text = $env:USERPROFILE; $c.BackColor = Coul '#0a1424'; $c.ForeColor = Coul '#eaf1ff'; $c.BorderStyle = 'FixedSingle'
    $o = New-Object Windows.Forms.Button; $o.SetBounds(430, 100, 110, 28); $o.FlatStyle = 'Flat'; $o.Text = T 'Choisir...' 'Browse...'
    $o.Add_Click({ $d = New-Object Windows.Forms.FolderBrowserDialog; $d.SelectedPath = $c.Text; if ($d.ShowDialog($q) -eq 'OK') { $c.Text = $d.SelectedPath } })
    $n = New-Object Windows.Forms.CheckBox; $n.SetBounds(20, 142, 520, 24); $n.Text = T 'Apparence noire (dans la copie seulement)' 'Black look (in the copy only)'; $n.Checked = $true
    $m = New-Object Windows.Forms.Label; $m.SetBounds(40, 168, 500, 52); $m.ForeColor = Coul '#9fb6d8'; $m.Font = New-Object Drawing.Font('Segoe UI', 8.5)
    $m.Text = T "Change des couleurs dans votre copie du programme : elle perd la signature de Google. Le « Contrôle intelligent des applications » de Windows 11, s'il est actif, peut la bloquer." "Changes colours in your copy of the program, so it loses Google's signature. Windows 11 Smart App Control, if it is on, may block it."
    $g = New-Object Windows.Forms.CheckBox; $g.SetBounds(20, 224, 520, 24); $g.Text = T 'Recopier ma bibliothèque (albums, visages, retouches)' 'Copy my library (albums, faces, edits)'; $g.Checked = $true
    $ok = New-Object Windows.Forms.Button; $ok.SetBounds(300, 276, 120, 36); $ok.FlatStyle = 'Flat'; $ok.Text = T 'Créer' 'Create'; $ok.BackColor = Coul '#00caff'; $ok.ForeColor = Coul '#06121f'; $ok.DialogResult = 'OK'
    $non = New-Object Windows.Forms.Button; $non.SetBounds(430, 276, 110, 36); $non.FlatStyle = 'Flat'; $non.Text = T 'Annuler' 'Cancel'; $non.DialogResult = 'Cancel'
    $q.Controls.AddRange(@($e, $l, $c, $o, $n, $m, $g, $ok, $non)); $q.AcceptButton = $ok; $q.CancelButton = $non
    if ($q.ShowDialog($f) -ne 'OK') { return }
    $ou = $c.Text.Trim(); $noir = $n.Checked; $bib = $g.Checked; $script:fait = $null
    Faire {
        if (-not $ou -or -not (Test-Path -LiteralPath $ou -PathType Container)) { throw (T 'Dossier introuvable.' 'Folder not found.') }
        $i = if (Test-Path $ico) { $ico } else { '' }
        New-NLPortable $profil -Dossier $ou -Sombre:$noir -Bibliotheque:$bib -Icone $i | ForEach-Object { $script:fait = $_ }
        $w = New-Object -ComObject WScript.Shell; $s = $w.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Picasa portable.lnk'))
        $s.TargetPath = Join-Path $script:fait 'Picasa portable.exe'; $s.WorkingDirectory = $script:fait; $s.IconLocation = (Join-Path $script:fait 'Picasa3\Picasa3.exe') + ',0'; $s.Save()
        T 'Une icône « Picasa portable » est sur le bureau.' 'A "Picasa portable" icon is on the desktop.'
    }
    if (-not $script:fait) { return }
    # Facultatif, et seulement sur un « Oui » : le programme de désinstallation de Picasa pose ensuite ses propres questions.
    $u = Join-Path (Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Picasa 3' -ErrorAction SilentlyContinue | ForEach-Object { Split-Path $_.UninstallString.Trim('"') }) 'Uninstall.exe' -ErrorAction SilentlyContinue
    if (-not $u -or -not (Test-Path -LiteralPath $u)) { return }
    $t = T "La version portable est prête.`n`nDésinstaller maintenant le Picasa d'origine ? Essayez d'abord la version portable : c'est plus prudent.`n`nSi Picasa propose d'effacer sa base de données, répondez Non pour garder vos albums." "The portable version is ready.`n`nUninstall the original Picasa now? Trying the portable version first is safer.`n`nIf Picasa offers to delete its database, answer No to keep your albums."
    if ([Windows.Forms.MessageBox]::Show($f, $t, 'Nexio', 'YesNo', 'Question', 'Button2') -ne 'Yes') { return }
    Faire { Restore-NLCorrectif $profil -Correctif 'hors-ligne', 'dpi', 'menu-photos' }
    Start-Process -FilePath $u
})
$bF.Add_Click({ $f.Close() })
Rafraichir -Premier
if (-not $admin) { Note (T "Ouvert sans droits d'administrateur : certains choix sont grisés." 'Opened without administrator rights: some choices are greyed out.') }
[void]$f.ShowDialog()
