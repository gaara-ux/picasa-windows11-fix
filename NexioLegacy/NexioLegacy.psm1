# Nexio Legacy Compatibility : moteur générique de correctifs réversibles pour vieux logiciels.
# Principe : un profil (profils\*.psd1) décrit des réglages Windows documentés
# (registre, pare-feu, couches de compatibilité). Le moteur sauvegarde chaque ancienne
# valeur avant de la changer et sait tout remettre exactement comme avant.
# Il ne modifie jamais les fichiers du logiciel installé et ne touche pas aux photos.
# La version portable (facultative) est une copie à part ; l'apparence noire ne change que cette copie.

Set-StrictMode -Version 2.0
$script:Racine = $PSScriptRoot
$script:Textes = $null

function Get-NLTexte {
    param([string]$Cle, [object[]]$Arguments = @())
    if (-not $script:Textes) {
        $langue = if ($env:NEXIO_LANGUE) { $env:NEXIO_LANGUE } elseif ($PSUICulture -like 'fr*') { 'fr' } else { 'en' }
        $fichier = Join-Path $script:Racine "langues\$langue.psd1"
        if (-not (Test-Path $fichier)) { $fichier = Join-Path $script:Racine 'langues\en.psd1' }
        $script:Textes = Import-PowerShellDataFile $fichier
    }
    $modele = if ($script:Textes.ContainsKey($Cle)) { $script:Textes[$Cle] } else { $Cle }
    return ($modele -f $Arguments)
}

function Get-NLProfil {
    param([Parameter(Mandatory)][string]$Id)
    $fichier = Join-Path $script:Racine "profils\$Id.psd1"
    if (-not (Test-Path $fichier)) { throw (Get-NLTexte 'profil.introuvable' $Id) }
    $p = Import-PowerShellDataFile $fichier
    $p.Dossier = $null
    foreach ($d in $p.Dossiers) {
        $chemin = [Environment]::ExpandEnvironmentVariables($d)
        if (Test-Path (Join-Path $chemin $p.Principal)) { $p.Dossier = $chemin; break }
    }
    return $p
}

function Test-NLAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-NLDossierSauvegarde {
    param([string]$Id)
    $d = Join-Path $env:LOCALAPPDATA "Nexio\Legacy\$Id"
    New-Item -ItemType Directory -Force $d | Out-Null
    return $d
}

# --- Registre (vue 64 bits explicite ; les chemins 32 bits passent par WOW6432Node) ---
function Split-NLCle {
    param([string]$Cle)
    if ($Cle -match '^(HKCU|HKLM):\\(.+)$') {
        $base = if ($Matches[1] -eq 'HKCU') { [Microsoft.Win32.RegistryHive]::CurrentUser } else { [Microsoft.Win32.RegistryHive]::LocalMachine }
        return @{ Ruche = [Microsoft.Win32.RegistryKey]::OpenBaseKey($base, [Microsoft.Win32.RegistryView]::Registry64); Chemin = $Matches[2] }
    }
    throw "Cle invalide : $Cle"
}

function Get-NLValeur {
    param([hashtable]$Action)
    $c = Split-NLCle $Action.Cle
    $k = $c.Ruche.OpenSubKey($c.Chemin)
    $nom = if ($Action.Nom -eq '(default)') { '' } else { $Action.Nom }
    if (-not $k) { return @{ CleExiste = $false; Existe = $false } }
    $existe = $k.GetValueNames() -contains $nom
    $r = @{ CleExiste = $true; Existe = $existe }
    if ($existe) { $r.Valeur = $k.GetValue($nom, $null, 'DoNotExpandEnvironmentNames'); $r.Type = $k.GetValueKind($nom).ToString() }
    $k.Close()
    return $r
}

function Set-NLValeur {
    param([hashtable]$Action, [string]$Valeur, [string]$Type = 'String')
    $c = Split-NLCle $Action.Cle
    # Premier ancêtre absent : c'est lui qu'on supprimera à la restauration.
    $parties = $c.Chemin -split '\\'; $creee = $null
    for ($i = 1; $i -le $parties.Count; $i++) {
        $sous = ($parties[0..($i - 1)] -join '\')
        $t = $c.Ruche.OpenSubKey($sous)
        if (-not $t) { $creee = $sous; break } else { $t.Close() }
    }
    $k = $c.Ruche.CreateSubKey($c.Chemin)
    $nom = if ($Action.Nom -eq '(default)') { '' } else { $Action.Nom }
    $k.SetValue($nom, $Valeur, [Microsoft.Win32.RegistryValueKind]$Type); $k.Close()
    return $creee
}

function Restore-NLValeur {
    param([hashtable]$Trace)
    $c = Split-NLCle $Trace.Cle
    $nom = if ($Trace.Nom -eq '(default)') { '' } else { $Trace.Nom }
    if ($Trace.Avant.Existe) {
        $k = $c.Ruche.CreateSubKey($c.Chemin)
        $k.SetValue($nom, $Trace.Avant.Valeur, [Microsoft.Win32.RegistryValueKind]$Trace.Avant.Type); $k.Close()
    } else {
        $k = $c.Ruche.OpenSubKey($c.Chemin, $true)
        if ($k) { $k.DeleteValue($nom, $false); $k.Close() }
    }
    # On remonte en supprimant seulement les clés vides : un autre logiciel a pu y écrire depuis.
    if ($Trace.CleCreee) {
        $chemin = $c.Chemin
        while ($chemin.Length -ge $Trace.CleCreee.Length) {
            $k = $c.Ruche.OpenSubKey($chemin)
            if ($k) {
                $vide = ($k.ValueCount -eq 0 -and $k.SubKeyCount -eq 0); $k.Close()
                if (-not $vide) { break }
                $c.Ruche.DeleteSubKey($chemin, $false)
            }
            $i = $chemin.LastIndexOf('\'); if ($i -lt 0) { break }
            $chemin = $chemin.Substring(0, $i)
        }
    }
}

# --- Actions d'un correctif, traduites en opérations élémentaires ---
function Get-NLActions {
    param([hashtable]$Profil, [hashtable]$Correctif)
    $actions = @()
    if ($Correctif.ContainsKey('Registre')) {
        foreach ($a in $Correctif.Registre) { $actions += @{ Sorte = 'registre'; Cle = $a.Cle; Nom = $a.Nom; Type = $a.Type; Valeur = $a.Valeur.Replace('{dossier}', $Profil.Dossier).Replace('{texte:picasa.menu}', (Get-NLTexte 'picasa.menu')) } }
    }
    if ($Correctif.ContainsKey('CoucheCompat')) {
        foreach ($e in $Profil.Executables) {
            $actions += @{ Sorte = 'registre'; Cle = 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
                           Nom = (Join-Path $Profil.Dossier $e); Type = 'String'; Valeur = $Correctif.CoucheCompat }
        }
    }
    if ($Correctif.ContainsKey('ParefeuSortant')) { $actions += @{ Sorte = 'parefeu' } }
    if ($Correctif.ContainsKey('ImprimanteParDefaut')) { $actions += @{ Sorte = 'imprimante' } }
    return $actions
}

function Get-NLEtat {
    <# Montre chaque correctif du profil : actif ou non, droits requis, description. #>
    param([Parameter(Mandatory)][string]$Profil)
    $p = Get-NLProfil $Profil
    if (-not $p.Dossier) { Write-Warning (Get-NLTexte 'appli.introuvable' $p.Nom); return }
    Write-Host (Get-NLTexte 'appli.trouvee' $p.Nom, $p.Dossier)
    $sauv = Read-NLSauvegarde $p.Id
    foreach ($c in $p.Correctifs) {
        $actif = $sauv.ContainsKey($c.Id)
        [pscustomobject]@{
            Correctif = $c.Id
            Actif     = $actif
            Pret      = if ($c.ContainsKey('Prerequis') -and $c.Prerequis.ContainsKey('Clsid32')) {
                $k = [Microsoft.Win32.RegistryKey]::OpenBaseKey('ClassesRoot', 'Registry32').OpenSubKey("CLSID\$($c.Prerequis.Clsid32)\InprocServer32")
                if ($k) { $k.Close(); $true } else { $false }
            } else { $true }
            Etat      = if ($actif) { Get-NLTexte 'etat.actif' } else { Get-NLTexte 'etat.inactif' }
            Admin     = $c.Admin
            ParDefaut = $c.ParDefaut
            Description = Get-NLTexte $c.Texte
            Avertissement = Get-NLTexte ('avert.' + ($c.Texte -replace '^[^.]+\.', ''))
        }
    }
}

function Read-NLSauvegarde {
    param([string]$Id)
    $f = Join-Path (Get-NLDossierSauvegarde $Id) 'sauvegarde.json'
    $h = @{}
    if (Test-Path $f) {
        $o = Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($prop in $o.PSObject.Properties) { $h[$prop.Name] = @($prop.Value) }
    }
    return $h
}

function Write-NLSauvegarde {
    param([string]$Id, [hashtable]$Donnees, [switch]$Silencieux)
    $f = Join-Path (Get-NLDossierSauvegarde $Id) 'sauvegarde.json'
    if ($Donnees.Count -eq 0) { Remove-Item $f -ErrorAction SilentlyContinue; return }
    $Donnees | ConvertTo-Json -Depth 8 | Set-Content $f -Encoding UTF8
    if (-not $Silencieux) { Write-Host (Get-NLTexte 'sauvegarde.ecrite' $f) }
}

function Install-NLCorrectif {
    <# Applique les correctifs choisis (par défaut : ceux marqués ParDefaut). Réversible. #>
    param([Parameter(Mandatory)][string]$Profil, [string[]]$Correctif, [string]$Imprimante)
    $p = Get-NLProfil $Profil
    if (-not $p.Dossier) { throw (Get-NLTexte 'appli.introuvable' $p.Nom) }
    $choix = if ($Correctif) { $Correctif } else { @($p.Correctifs | Where-Object { $_.ParDefaut } | ForEach-Object { $_.Id }) }
    $sauv = Read-NLSauvegarde $p.Id
    foreach ($id in $choix) {
        $c = $p.Correctifs | Where-Object { $_.Id -eq $id } | Select-Object -First 1
        if (-not $c) { Write-Warning (Get-NLTexte 'correctif.inconnu' $id); continue }
        if ($sauv.ContainsKey($id)) { Write-Host (Get-NLTexte 'correctif.deja' $id); continue }
        if ($c.Admin -and -not (Test-NLAdmin)) { Write-Warning (Get-NLTexte 'admin.requis' $id); continue }
        if ($c.ContainsKey('Prerequis') -and $c.Prerequis.ContainsKey('Clsid32')) {
            $k = [Microsoft.Win32.RegistryKey]::OpenBaseKey('ClassesRoot', 'Registry32').OpenSubKey("CLSID\$($c.Prerequis.Clsid32)\InprocServer32")
            if (-not $k) { Write-Warning (Get-NLTexte 'prerequis.manquant' $id, $c.Prerequis.Clsid32); continue }
            $k.Close()
        }
        $traces = @()
        try {
        foreach ($a in (Get-NLActions $p $c)) {
            switch ($a.Sorte) {
                'registre' {
                    $avant = Get-NLValeur $a
                    $creee = Set-NLValeur $a ([Environment]::ExpandEnvironmentVariables($a.Valeur)) $a.Type
                    $traces += @{ Sorte = 'registre'; Cle = $a.Cle; Nom = $a.Nom; Avant = $avant; CleCreee = $creee }
                }
                'parefeu' {
                    $groupe = "Nexio Legacy $($p.Id)"
                    foreach ($e in $p.Executables) {
                        New-NetFirewallRule -DisplayName "Nexio Legacy - $($p.Nom) - $e" -Group $groupe -Direction Outbound `
                            -Action Block -Program (Join-Path $p.Dossier $e) | Out-Null
                    }
                    $traces += @{ Sorte = 'parefeu'; Groupe = $groupe }
                }
                'imprimante' {
                    $cleDev = @{ Cle = 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Windows'; Nom = 'Device' }
                    $avant = Get-NLValeur $cleDev
                    $imprimantes = @(Get-CimInstance Win32_Printer -ErrorAction SilentlyContinue)
                    if ($imprimantes.Count -eq 0) { Write-Host (Get-NLTexte 'imprimante.aucune'); continue }
                    $defaut = $imprimantes | Where-Object { $_.Default } | Select-Object -First 1
                    if ($defaut -and $avant.Existe -and $avant.Valeur) { Write-Host (Get-NLTexte 'imprimante.ok' $defaut.Name); continue }
                    $cible = if ($Imprimante) { $imprimantes | Where-Object { $_.Name -eq $Imprimante } } else { $imprimantes | Select-Object -First 1 }
                    if (-not $cible) { throw (Get-NLTexte 'imprimante.introuvable' $Imprimante) }
                    # WScript.Network : marche aussi là où WMI répond « Non pris en charge ».
                    (New-Object -ComObject WScript.Network).SetDefaultPrinter($cible.Name)
                    Write-Host (Get-NLTexte 'imprimante.choisie' $cible.Name)
                    $traces += @{ Sorte = 'registre'; Cle = $cleDev.Cle; Nom = $cleDev.Nom; Avant = $avant; CleCreee = $null }
                }
            }
            # Noté après chaque changement : une coupure ne fait pas perdre l'annulation.
            if ($traces.Count -gt 0) { $sauv[$id] = $traces; Write-NLSauvegarde $p.Id $sauv -Silencieux }
        }
        } catch {
            # Échec en cours de route : ce qui a déjà changé reste noté, donc annulable.
            if ($traces.Count -gt 0) { $sauv[$id] = $traces; Write-NLSauvegarde $p.Id $sauv }
            Write-Warning (Get-NLTexte 'correctif.echec' $id, $_.Exception.Message)
            continue
        }
        if ($traces.Count -gt 0) { $sauv[$id] = $traces; Write-Host (Get-NLTexte 'correctif.applique' (Get-NLTexte $c.Texte)) }
    }
    Write-NLSauvegarde $p.Id $sauv
}

function Test-NLTrace {
    param([hashtable]$Profil, $Correctif, [hashtable]$Trace)
    if (-not $Correctif) { return $false }
    if ($Correctif.ContainsKey('ImprimanteParDefaut')) {
        return ($Trace.Cle -eq 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Windows' -and $Trace.Nom -eq 'Device' -and -not $Trace.CleCreee)
    }
    # Le logiciel a pu être désinstallé entre-temps : la couche de compatibilité se reconnaît à sa clé.
    if ($Correctif.ContainsKey('CoucheCompat')) {
        return ($Trace.Cle -eq 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers')
    }
    foreach ($a in @($Correctif.Registre)) {
        if ($a.Cle -eq $Trace.Cle -and $a.Nom -eq $Trace.Nom) {
            return (-not $Trace.CleCreee -or ($a.Cle -replace '^HK(CU|LM):\\', '').StartsWith($Trace.CleCreee, 'OrdinalIgnoreCase'))
        }
    }
    return $false
}

function Restore-NLCorrectif {
    <# Remet exactement les anciennes valeurs (tous les correctifs, ou ceux nommés). #>
    param([Parameter(Mandatory)][string]$Profil, [string[]]$Correctif)
    $p = Get-NLProfil $Profil
    $sauv = Read-NLSauvegarde $p.Id
    if ($sauv.Count -eq 0) { Write-Host (Get-NLTexte 'rien.a.restaurer' $p.Nom); return }
    $ids = if ($Correctif) { $Correctif } else { @($sauv.Keys) }
    foreach ($id in $ids) {
        if (-not $sauv.ContainsKey($id)) { continue }
        $c = $p.Correctifs | Where-Object { $_.Id -eq $id } | Select-Object -First 1
        if ($c -and $c.Admin -and -not (Test-NLAdmin)) { Write-Warning (Get-NLTexte 'admin.requis' $id); continue }
        $traces = @($sauv[$id]); [array]::Reverse($traces)   # ordre inverse de l'application
        foreach ($t in $traces) {
            $h = @{}; foreach ($pr in $t.PSObject.Properties) { $h[$pr.Name] = $pr.Value }
            if ($h.ContainsKey('Avant')) { $av = @{}; foreach ($pr in $h.Avant.PSObject.Properties) { $av[$pr.Name] = $pr.Value }; $h.Avant = $av }
            # La sauvegarde est modifiable par l'utilisateur : on ne remet que des valeurs du profil.
            if ($h.Sorte -eq 'registre' -and -not (Test-NLTrace $p $c $h)) { Write-Warning (Get-NLTexte 'sauvegarde.refusee' $id); continue }
            switch ($h.Sorte) {
                'registre' { Restore-NLValeur $h }
                'parefeu'  { Remove-NetFirewallRule -Group "Nexio Legacy $($p.Id)" -ErrorAction SilentlyContinue }
            }
        }
        $sauv.Remove($id)
        Write-Host (Get-NLTexte 'correctif.restaure' $id)
    }
    Write-NLSauvegarde $p.Id $sauv
}

function Convert-NLImages {
    <# Crée une copie JPEG lisible par le vieux logiciel à côté de chaque HEIC/AVIF.
       L'original n'est jamais modifié. Utilise les décodeurs WIC de Windows
       (extensions HEIF/AV1 du Microsoft Store). #>
    param([Parameter(Mandatory)][string]$Profil, [Parameter(Mandatory)][string]$Dossier)
    $p = Get-NLProfil $Profil
    Add-Type -AssemblyName PresentationCore
    $fichiers = Get-ChildItem -LiteralPath $Dossier -File -Recurse | Where-Object { $p.Conversion.Extensions -contains $_.Extension.ToLower() }
    foreach ($f in $fichiers) {
        $sortie = Join-Path $f.DirectoryName ("{0}.{1}.jpg" -f $f.BaseName, $f.Extension.TrimStart('.').ToLower())
        if ((Test-Path $sortie) -and (Get-Item $sortie).LastWriteTime -ge $f.LastWriteTime) { Write-Host (Get-NLTexte 'conversion.deja' $f.Name); continue }
        $flux = $null; $out = $null
        try {
            $flux = [IO.File]::OpenRead($f.FullName)
            $dec = [Windows.Media.Imaging.BitmapDecoder]::Create($flux, 'PreservePixelFormat', 'OnLoad')
            $img = $dec.Frames[0]
            $enc = New-Object Windows.Media.Imaging.JpegBitmapEncoder
            $enc.QualityLevel = $p.Conversion.Qualite
            $meta = $null
            try { $meta = $img.Metadata.Clone() } catch { }   # EXIF gardé si le décodeur le fournit
            $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($img, $null, $meta, $null))
            $out = [IO.File]::Create($sortie); $enc.Save($out)
            Write-Host (Get-NLTexte 'conversion.ok' $f.Name, (Split-Path $sortie -Leaf))
        } catch {
            Write-Warning (Get-NLTexte 'conversion.echec' $f.Name, $_.Exception.Message)
            Write-Warning (Get-NLTexte 'conversion.codec')
            if ($out) { $out.Close(); $out = $null; Remove-Item $sortie -ErrorAction SilentlyContinue }
        } finally {
            if ($flux) { $flux.Close() }; if ($out) { $out.Close() }
        }
    }
}

function New-NLPortable {
    <# Copie le logiciel installé dans un nouveau dossier, avec sa propre base de photos.
       -Sombre : apparence noire, dans la copie seulement. -Bibliotheque : recopie la base actuelle. #>
    param([Parameter(Mandatory)][string]$Profil, [Parameter(Mandatory)][string]$Dossier, [switch]$Sombre, [switch]$Bibliotheque, [string]$Icone)
    $ErrorActionPreference = 'Stop'
    $p = Get-NLProfil $Profil
    if (-not $p.Dossier) { throw (Get-NLTexte 'appli.introuvable' $p.Nom) }
    $cible = [IO.Path]::GetFullPath((Join-Path $Dossier 'Picasa portable'))
    if (Test-Path -LiteralPath $cible) { throw (Get-NLTexte 'portable.existe' $cible) }
    $racine = $p.Dossier.TrimEnd('\') + '\'
    if (($cible + '\').StartsWith($racine, 'OrdinalIgnoreCase')) { throw (Get-NLTexte 'portable.dedans') }
    $base = $env:LOCALAPPDATA
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Google\Picasa\Picasa2\Preferences')
    if ($k) { $v = $k.GetValue('AppLocalDataPath'); $k.Close(); if ($v) { $base = $v } }
    $bases = @(); if ($Bibliotheque) { $bases = @('Picasa2', 'Picasa2Albums' | ForEach-Object { Join-Path $base "Google\$_" } | Where-Object { Test-Path -LiteralPath $_ }) }
    $octets = 0L; foreach ($d in @($p.Dossier) + $bases) { $m = Get-ChildItem -LiteralPath $d -Recurse -File -Force | Measure-Object Length -Sum; if ($m.Count) { $octets += [long]$m.Sum } }
    $libre = ([IO.DriveInfo][IO.Path]::GetPathRoot($cible)).AvailableFreeSpace
    if ($libre -lt $octets + 200MB) { throw (Get-NLTexte 'portable.place' ([math]::Ceiling(($octets + 200MB) / 1MB))) }
    [void](New-Item -ItemType Directory -Path $cible)
    try {
        Write-Host (Get-NLTexte 'portable.copie' ([math]::Ceiling($octets / 1MB)))
        $prog = Join-Path $cible 'Picasa3'; $donnees = Join-Path $cible 'Donnees\Google'
        Copy-Item -LiteralPath $p.Dossier -Destination $prog -Recurse -Force
        [void](New-Item -ItemType Directory -Path $donnees -Force)
        foreach ($d in $bases) { Copy-Item -LiteralPath $d -Destination $donnees -Recurse -Force }
        if ($Sombre) {
            # Tout est calculé avant d'écrire : une version inconnue de Picasa garde son apparence d'origine.
            try {
                if (-not ('NexioPicasaSombre' -as [type])) { Add-Type -Path (Join-Path $script:Racine 'portable\Sombre.cs') }
                $f = @{ Programme = 'Picasa3.exe'; Images = 'runtime\respack.yt'; Constantes = 'runtime\constants.ui' }
                $neuf = @{}
                foreach ($n in $f.Keys) { $neuf[$n] = [NexioPicasaSombre]::$n([IO.File]::ReadAllBytes((Join-Path $prog $f[$n]))) }
                foreach ($n in $f.Keys) { [IO.File]::WriteAllBytes((Join-Path $prog $f[$n]), $neuf[$n]) }
                Write-Host (Get-NLTexte 'portable.sombre')
            } catch { Write-Warning (Get-NLTexte 'portable.sombre.non' $_.Exception.Message) }
        }
        $o = New-Object CodeDom.Compiler.CompilerParameters
        $o.GenerateExecutable = $true; $o.OutputAssembly = Join-Path $cible 'Picasa portable.exe'
        $o.CompilerOptions = '/target:winexe /optimize' + $(if ($Icone) { " /win32icon:`"$Icone`"" })
        [void]$o.ReferencedAssemblies.AddRange([string[]]('System.dll', 'System.Windows.Forms.dll'))
        $r = (New-Object Microsoft.CSharp.CSharpCodeProvider).CompileAssemblyFromFile($o, [string[]](Join-Path $script:Racine 'portable\Lanceur.cs'))
        if ($r.Errors.HasErrors) { throw "$($r.Errors[0])" }
        [IO.File]::WriteAllText((Join-Path $cible 'LISEZ-MOI.txt'), (Get-NLTexte 'portable.note'), [Text.Encoding]::UTF8)
        Write-Host (Get-NLTexte 'portable.pret' $cible)
        return $cible
    } catch {
        # Seulement le dossier que cette commande vient de créer.
        Remove-Item -LiteralPath $cible -Recurse -Force -ErrorAction SilentlyContinue
        throw
    }
}

Export-ModuleMember -Function New-NLPortable, Get-NLEtat, Install-NLCorrectif, Restore-NLCorrectif, Convert-NLImages
