# Profil Nexio Legacy Compatibility : Google Picasa 3.9 (testé avec 3.9.141.255).
# Ce fichier ne contient que des réglages. Aucun fichier de Google n'est fourni ni modifié.
# Chaque correctif est optionnel, réversible et décrit par une clé de texte (voir langues\*.psd1).
@{
    Id          = 'picasa-3.9'
    Nom         = 'Google Picasa 3.9'
    # Emplacements possibles de l'installation (le premier trouvé est utilisé).
    Dossiers    = @('%ProgramFiles(x86)%\Google\Picasa3', '%ProgramFiles%\Google\Picasa3')
    Executables = @('Picasa3.exe', 'PicasaPhotoViewer.exe', 'MovieThumb.exe')
    Principal   = 'Picasa3.exe'

    Correctifs  = @(
        @{
            Id        = 'navigateur'
            Texte     = 'picasa.navigateur'
            Admin     = $false
            ParDefaut = $true
            # Picasa lit l'ancien réglage « navigateur par défaut » de Windows XP
            # (StartMenuInternet). Il vaut IEXPLORE.EXE sur Windows 11, donc Picasa
            # lance Internet Explorer, qui est retiré. On le fait pointer vers explorer.exe,
            # qui ouvre le lien dans le vrai navigateur par défaut.
            Registre  = @(
                @{ Cle = 'HKCU:\SOFTWARE\Clients\StartMenuInternet\NexioLegacyWeb\shell\open\command'; Nom = '(default)'; Type = 'String'; Valeur = '%WINDIR%\explorer.exe' }
                @{ Cle = 'HKCU:\SOFTWARE\Clients\StartMenuInternet'; Nom = '(default)'; Type = 'String'; Valeur = 'NexioLegacyWeb' }
            )
        }
        @{
            Id        = 'hors-ligne'
            Texte     = 'picasa.horsligne'
            Admin     = $true
            ParDefaut = $true
            # Bloque les connexions sortantes des trois programmes de Picasa
            # (mises à jour, fil d'actualité, connexion Google morte). Rien n'est supprimé.
            ParefeuSortant = $true
        }
        @{
            Id        = 'dpi'
            Texte     = 'picasa.dpi'
            Admin     = $false
            ParDefaut = $true
            # Mise à l'échelle « Système (amélioré) » : textes nets à 125 % / 150 %.
            CoucheCompat = '~ GDIDPISCALING DPIUNAWARE'
        }
        @{
            Id        = 'menu-photos'
            Texte     = 'picasa.menuphotos'
            Admin     = $false
            ParDefaut = $true
            # Ajoute « Ouvrir dans Picasa » au clic droit des images.
            # Ne PAS déclarer Picasa dans OpenWithProgids : Windows oublie alors le
            # logiciel de photos par défaut et le redemande (vu le 28 déc. 2026).
            Registre  = @(
                @{ Cle = 'HKCU:\SOFTWARE\Classes\SystemFileAssociations\image\shell\NexioLegacyPicasa'; Nom = '(default)'; Type = 'String'; Valeur = '{texte:picasa.menu}' }
                @{ Cle = 'HKCU:\SOFTWARE\Classes\SystemFileAssociations\image\shell\NexioLegacyPicasa'; Nom = 'Icon'; Type = 'String'; Valeur = '"{dossier}\Picasa3.exe",0' }
                @{ Cle = 'HKCU:\SOFTWARE\Classes\SystemFileAssociations\image\shell\NexioLegacyPicasa'; Nom = 'MultiSelectModel'; Type = 'String'; Valeur = 'Single' }
                @{ Cle = 'HKCU:\SOFTWARE\Classes\SystemFileAssociations\image\shell\NexioLegacyPicasa\command'; Nom = '(default)'; Type = 'String'; Valeur = '"{dossier}\Picasa3.exe" "%1"' }
            )
        }
        @{
            Id        = 'imprimante'
            Texte     = 'picasa.imprimante'
            Admin     = $false
            ParDefaut = $false
            # Picasa plante (lecture à l'adresse 0) si une imprimante existe
            # mais qu'aucune n'est « par défaut ». On propose d'en choisir une.
            ImprimanteParDefaut = $true
        }
        @{
            Id        = 'mp4'
            Texte     = 'picasa.mp4'
            Admin     = $true
            ParDefaut = $false
            # Picasa n'accepte les .mp4 que si un « filtre source » DirectShow est
            # déclaré pour .mp4 dans la partie MACHINE du registre 32 bits.
            # Exige un séparateur DirectShow 32 bits installé par l'utilisateur
            # (exemple : LAV Filters, logiciel libre). CLSID de « LAV Splitter Source » :
            Prerequis = @{ Clsid32 = '{B98D13E7-55DB-4385-A33D-09FD1BA26338}' }
            Registre  = @(
                @{ Cle = 'HKLM:\SOFTWARE\WOW6432Node\Classes\Media Type\Extensions\.mp4'; Nom = 'Source Filter'; Type = 'String'; Valeur = '{B98D13E7-55DB-4385-A33D-09FD1BA26338}' }
            )
        }
    )

    # Formats que Picasa ne lit pas : on crée une copie JPEG à côté (l'original reste intact).
    Conversion = @{ Extensions = @('.heic', '.heif', '.avif'); Qualite = 92 }
}
