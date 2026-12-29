# Correctif Picasa 3.9 pour Windows 11 (Nexio). Fenêtre autonome autour du module NexioLegacy.
# Aucun fichier de Google n'est fourni ni modifié. Tout est réversible.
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
$f.Text = T 'Correctif Picasa pour Windows 11 - Nexio' 'Picasa fix for Windows 11 - Nexio'
$f.AutoScaleDimensions = New-Object Drawing.SizeF(96, 96); $f.AutoScaleMode = 'Dpi'
$f.ClientSize = New-Object Drawing.Size(720, 640); $f.StartPosition = 'CenterScreen'
$ico = Join-Path $ici 'nexio.ico'; if (Test-Path $ico) { $f.Icon = New-Object Drawing.Icon($ico) }
$f.FormBorderStyle = 'FixedSingle'; $f.MaximizeBox = $false
$f.BackColor = Coul '#0f1d33'; $f.ForeColor = Coul '#eaf1ff'; $f.Font = New-Object Drawing.Font('Segoe UI', 9.5)
function Etiq($texte, $x, $y, $l, $h, $coul, $taille = 9.5, $gras = $false) {
    $e = New-Object Windows.Forms.Label; $e.Text = $texte; $e.SetBounds($x, $y, $l, $h); $e.ForeColor = Coul $coul
    $e.Font = New-Object Drawing.Font('Segoe UI', [single]$taille, [Drawing.FontStyle]$(if ($gras) { 'Bold' } else { 'Regular' })); $e.UseMnemonic = $false
    $f.Controls.Add($e); $e
}
function Bouton($texte, $x, $l, $fond, $encre) {
    $b = New-Object Windows.Forms.Button; $b.Text = $texte; $b.SetBounds($x, 482, $l, 36); $b.FlatStyle = 'Flat'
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
$j = New-Object Windows.Forms.TextBox; $j.Multiline = $true; $j.ReadOnly = $true; $j.ScrollBars = 'Vertical'; $j.BorderStyle = 'FixedSingle'
$j.SetBounds(22, 530, 676, 94); $j.BackColor = Coul '#0a1424'; $j.ForeColor = Coul '#c3d3ef'; $f.Controls.Add($j)
function Note($t) { $j.AppendText("$t`r`n") }

function Rafraichir([switch]$Premier) {
    $l = @(Get-NLEtat $profil 3>$null 6>$null)
    if ($l.Count -eq 0) {
        $trouve.Text = T "Picasa 3.9 n'est pas installé sur ce PC. Installez-le d'abord." 'Picasa 3.9 is not installed on this PC. Install it first.'
        $trouve.ForeColor = Coul '#ffbc5c'; foreach ($b in $bA, $bR, $bH) { $b.Enabled = $false }; return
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
    $f.Cursor = 'WaitCursor'; foreach ($b in $bA, $bR, $bH) { $b.Enabled = $false }; $f.Refresh()
    try { & $quoi 3>&1 6>&1 | ForEach-Object { Note "$_" } } catch { Note $_.Exception.Message }
    foreach ($b in $bA, $bR, $bH) { $b.Enabled = $true }; $f.Cursor = 'Default'; Rafraichir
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
$bF.Add_Click({ $f.Close() })
Rafraichir -Premier
if (-not $admin) { Note (T "Ouvert sans droits d'administrateur : certains choix sont grisés." 'Opened without administrator rights: some choices are greyed out.') }
[void]$f.ShowDialog()
