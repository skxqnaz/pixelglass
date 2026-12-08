# ===========================================================================
#  PixelGlass — Assistant de dual-boot depuis Windows (version sans GitHub)
#  Prepare le PC Windows pour installer PixelGlass A COTE de Windows :
#   1) verifications (UEFI, Secure Boot, BitLocker, place disponible)
#   2) libere de l'espace en reduisant la partition Windows (sans perte)
#   3) desactive le demarrage rapide (indispensable pour un dual-boot propre)
#   4) telecharge l'ISO OFFICIELLE d'Arch Linux (archlinux.org) + Rufus, grave la cle
#   5) copie l'installateur PixelGlass sur une 2e cle/carte SD (etiquetee PIXELGLASS)
#  L'install reelle se fait en redemarrant sur la cle Arch : une seule commande
#  a taper, puis l'installateur fait le dual-boot tout seul.
#
#  Ne touche JAMAIS a tes fichiers. La reduction de partition est reversible.
#  A lancer via « Installer-PixelGlass-DualBoot.bat » (qui passe en admin).
#  Le dossier « pixelglass » doit etre A COTE de ce script.
# ===========================================================================

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

# ISO officielle Arch (miroir geographique officiel, lien "latest" stable)
$ArchIsoUrl = 'https://geo.mirror.pkgbuild.com/iso/latest/archlinux-x86_64.iso'
$PayloadSrc = Join-Path $PSScriptRoot 'pixelglass'   # dossier installateur fourni a cote

# ------------------------------------------------------------------ affichage
function Line($t,$c='Gray'){ Write-Host $t -ForegroundColor $c }
function Step($t){ Write-Host ''; Write-Host "  * $t" -ForegroundColor Cyan }
function Ok($t){ Write-Host "    [ok] $t" -ForegroundColor Green }
function Warn($t){ Write-Host "    [!] $t" -ForegroundColor Yellow }
function Err($t){ Write-Host "    [x] $t" -ForegroundColor Red }
function Ask($p,$d=''){ $a=Read-Host "  > $p"; if([string]::IsNullOrWhiteSpace($a)){return $d}; return $a }
function Pause-Exit($code=0){ Write-Host ''; Read-Host '  (Entree pour fermer)'; exit $code }

Clear-Host
Line ''
Line '      ####'                                            'DarkYellow'
Line '    ########       P I X E L G L A S S'                'DarkYellow'
Line '  ############     Assistant de dual-boot (Windows)'   'DarkYellow'
Line '    ########'                                          'DarkYellow'
Line '      ####'                                            'DarkYellow'
Line ''
Line '  Installe PixelGlass A COTE de Windows. Tes fichiers Windows ne sont pas touches.' 'White'
Line '  Il te faut : une cle USB (>=4 Go) pour Arch, + une 2e cle/carte SD (>=16 Mo)' 'White'
Line '  pour l''installateur. Pas de compte ni de depot GitHub.' 'White'

# ------------------------------------------------------------------ admin ?
$admin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()
          ).IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)
if(-not $admin){ Err "Lance l'assistant via le .bat (il demande les droits administrateur)."; Pause-Exit 1 }

# payload present ?
if(-not (Test-Path (Join-Path $PayloadSrc 'setup.sh'))){
    Err "Dossier 'pixelglass' introuvable a cote du script."
    Warn "Mets 'Installer-PixelGlass-DualBoot.bat', 'pixelglass-dualboot.ps1' ET le dossier"
    Warn "'pixelglass' dans le MEME dossier, puis relance."
    Pause-Exit 1
}

# ================================================================= 1) CHECKS
Step 'Verifications'
$uefi = $false
try { $uefi = ($env:firmware_type -eq 'UEFI') } catch {}
if(-not $uefi){ try { $null = Confirm-SecureBootUEFI; $uefi = $true } catch { if($_.Exception.Message -notmatch 'not supported'){ $uefi = $true } } }
if($uefi){ Ok 'Demarrage UEFI (bon, requis pour le dual-boot guide)' }
else { Err "Ce PC semble en ancien BIOS/Legacy. Le dual-boot guide n'est prevu que pour l'UEFI." }

try { if(Confirm-SecureBootUEFI){ Warn "Secure Boot ACTIVE : l'ISO ne demarrera pas tant qu'il l'est. A desactiver dans le BIOS (voir la fin)." } else { Ok 'Secure Boot desactive' } } catch {}

$blOn = $false
try { $bv = Get-BitLockerVolume -MountPoint 'C:' -ErrorAction Stop; if($bv.ProtectionStatus -eq 'On'){ $blOn = $true } }
catch { $s = (manage-bde -status C: 2>$null) -join ' '; if($s -match 'Protection\s*On|Protection activ'){ $blOn = $true } }
if($blOn){
    Warn 'BitLocker chiffre C:. Toucher aux partitions peut reclamer ta CLE DE RECUPERATION.'
    $sus = Ask 'Suspendre BitLocker maintenant (recommande) ? (O/n)' 'O'
    if($sus -match '^[OoYy]'){ try { Suspend-BitLocker -MountPoint 'C:' -RebootCount 2 | Out-Null; Ok 'BitLocker suspendu' } catch { Warn 'Suspension auto impossible : garde ta cle de recuperation sous la main.' } }
} else { Ok 'Pas de BitLocker actif sur C:' }

$freeGB = [math]::Round((Get-PSDrive -Name C).Free/1GB,1)
Ok "Espace libre actuel sur C: ~ $freeGB Go"

# ================================================================= 2) ESPACE
Step 'Liberer de la place pour PixelGlass'
Line '    Je reduis la partition Windows pour creer un bloc d''espace LIBRE. Tes' 'Gray'
Line '    fichiers restent en place (operation reversible).' 'Gray'
Line ''
$wantGB = [int](Ask 'Combien de Go reserver a PixelGlass ? (defaut 60)' '60')
if($wantGB -lt 30){ Warn 'Minimum 30 Go.'; $wantGB = 30 }

$cPart = Get-Partition -DriveLetter C
$supported = Get-PartitionSupportedSize -DriveLetter C
$maxShrinkGB = [math]::Floor(($cPart.Size - $supported.SizeMin)/1GB)
Line ("    C: fait {0} Go, reductible d'au plus ~{1} Go." -f [math]::Round($cPart.Size/1GB,1),$maxShrinkGB) 'Gray'
if($maxShrinkGB -lt $wantGB){ Warn "Windows ne peut liberer que ~${maxShrinkGB} Go pour l'instant. Je tente d'ameliorer ca." }

Line ''
Warn "Je vais reduire C: pour liberer ~${wantGB} Go."
$go = Ask 'On y va ? (oui/non)' 'non'
if($go -notmatch '^(oui|o|yes|y)$'){ Err 'Annule. Rien modifie.'; Pause-Exit 0 }

Step 'Preparation (aide Windows a liberer la place)'
try { powercfg /h off 2>$null | Out-Null; Ok 'hibernation desactivee (supprime hiberfil.sys)' } catch {}
try { New-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -Name 'HiberbootEnabled' -Value 0 -PropertyType DWord -Force | Out-Null; Ok 'demarrage rapide (Fast Startup) desactive' } catch { Warn 'Fast Startup : desactivation auto impossible' }

Step 'Reduction de la partition Windows'
$supported = Get-PartitionSupportedSize -DriveLetter C
$targetSize = $cPart.Size - ([int64]$wantGB * 1GB)
if($targetSize -lt $supported.SizeMin){ $targetSize = $supported.SizeMin }
try {
    Resize-Partition -DriveLetter C -Size $targetSize -ErrorAction Stop
    Start-Sleep 2
    $freedGB = [math]::Round(($cPart.Size - (Get-Partition -DriveLetter C).Size)/1GB,1)
    if($freedGB -ge 25){ Ok "Espace libere : ~${freedGB} Go (non alloue)" }
    else { Warn "Seulement ~${freedGB} Go liberes. Desactive la 'Protection du systeme' sur C:, redemarre, relance ; ou reduis a la main (Gestion des disques)." }
} catch {
    Err "Reduction echouee : $($_.Exception.Message)"
    Warn "Souvent : fichiers systeme en fin de partition. Desactive 'Protection du systeme' sur C:, redemarre, relance ; ou 'Gestion des disques' > clic droit C: > Reduire."
    if((Ask 'Continuer vers la gravure quand meme ? (o/N)' 'N') -notmatch '^[OoYy]'){ Pause-Exit 1 }
}

# ================================================================= 3) ISO ARCH
Step "Telechargement de l'ISO officielle d'Arch Linux"
$dl = Join-Path $env:USERPROFILE 'Downloads'
$isoPath = Join-Path $dl 'archlinux.iso'
if(Test-Path $isoPath){
    if((Ask 'archlinux.iso existe deja dans Telechargements. La reutiliser ? (O/n)' 'O') -notmatch '^[OoYy]'){ Remove-Item $isoPath -Force }
}
if(-not (Test-Path $isoPath)){
    Line "    Source officielle : $ArchIsoUrl" 'Gray'
    Line '    Telechargement (~1 Go, ca peut prendre quelques minutes)...' 'Gray'
    try { $wc = New-Object System.Net.WebClient; $wc.Headers.Add('User-Agent','pixelglass'); $wc.DownloadFile($ArchIsoUrl,$isoPath); Ok "ISO Arch telechargee : $isoPath" }
    catch { Err "Echec du telechargement : $($_.Exception.Message)"; Warn "Recupere l'ISO a la main sur https://archlinux.org/download/ (nomme-la archlinux.iso dans Telechargements) puis relance."; Pause-Exit 1 }
} else { Ok "ISO Arch reutilisee : $isoPath" }

# ================================================================= 4) 2e CLE = PAYLOAD
Step "Copie de l'installateur PixelGlass sur une 2e cle / carte SD"
Line '    Branche maintenant une 2e cle USB OU une carte SD (meme petite, >=16 Mo).' 'White'
Line '    C''est elle qui portera l''installateur. ELLE NE SERA PAS EFFACEE (simple copie).' 'White'
Read-Host '  (branche-la, puis Entree)'

function Pick-Removable($prompt){
    $vols = Get-Volume | Where-Object { $_.DriveType -eq 'Removable' -and $_.DriveLetter } | Sort-Object DriveLetter
    if(-not $vols){ return $null }
    Line '    Lecteurs amovibles detectes :' 'Gray'
    $i=1; foreach($v in $vols){ Line ("      {0}) {1}:  {2}  (~{3} Go libres)" -f $i,$v.DriveLetter,$v.FileSystemLabel,[math]::Round($v.SizeRemaining/1GB,1)) 'Gray'; $i++ }
    $n=[int](Ask "$prompt (numero)" '1'); return $vols[$n-1]
}
$pv = Pick-Removable 'Quelle cle/SD pour l''installateur ?'
if(-not $pv){ Err 'Aucun lecteur amovible detecte. Rebranche la cle/SD et relance.'; Pause-Exit 1 }
$pL = "$($pv.DriveLetter):"
try {
    $dest = Join-Path $pL 'pixelglass'
    if(Test-Path $dest){ Remove-Item $dest -Recurse -Force }
    Copy-Item $PayloadSrc $pL -Recurse -Force
    try { Set-Volume -DriveLetter $pv.DriveLetter -NewFileSystemLabel 'PIXELGLASS' -ErrorAction Stop } catch { cmd /c "label $pL PIXELGLASS" 2>$null }
    Ok "Installateur copie sur $pL (etiquette PIXELGLASS)"
} catch { Err "Copie impossible : $($_.Exception.Message)"; Pause-Exit 1 }

# ================================================================= 5) RUFUS
Step "Gravure de la cle Arch (avec Rufus)"
Line '    Branche la cle USB qui recevra Arch (>=4 Go).' 'White'
Line '    ATTENTION : la gravure EFFACE toute cette cle. Ne te trompe pas de cle' 'Yellow'
Line '    (surtout pas celle avec l''installateur que tu viens de copier !).' 'Yellow'
Read-Host '  (branche la cle Arch, puis Entree)'

$rufus = Join-Path $dl 'rufus.exe'
if(-not (Test-Path $rufus)){
    try {
        $rr = Invoke-RestMethod -Uri 'https://api.github.com/repos/pbatard/rufus/releases/latest' -Headers @{ 'User-Agent'='pixelglass' } -ErrorAction Stop
        $ra = $rr.assets | Where-Object { $_.name -match '^rufus-.*\.exe$' } | Select-Object -First 1
        if($ra){ Line '    Telechargement de Rufus...' 'Gray'; $wc = New-Object System.Net.WebClient; $wc.Headers.Add('User-Agent','pixelglass'); $wc.DownloadFile($ra.browser_download_url,$rufus); Ok 'Rufus telecharge' }
    } catch { Warn "Telechargement de Rufus impossible (recupere-le sur https://rufus.ie)." }
}
try { Start-Process explorer.exe "/select,`"$isoPath`"" } catch {}
if(Test-Path $rufus){ try { Start-Process $rufus } catch { Warn 'Lance Rufus toi-meme.' } }

Line ''
Line '  ================  DANS RUFUS  ================' 'Cyan'
Line '   1. "Peripherique" : choisis la cle ARCH (PAS celle etiquetee PIXELGLASS).' 'White'
Line '   2. "Selection"    : SELECTION > archlinux.iso (dans Telechargements).' 'White'
Line '   3. Clique DEMARRER. Si on te demande ISO/DD : choisis  mode DD  (Recommande pour Arch).' 'White'
Line '   4. Attends "PRET", ferme Rufus.' 'White'
Line '  =============================================' 'Cyan'
Line ''
Line '  APRES la gravure — redemarre sur la cle ARCH :' 'White'
Line '   - Au logo de la marque, martele la touche du MENU DE BOOT (souvent F12,' 'Gray'
Line '     parfois F9 / F10 / Echap). Choisis "UEFI: <cle Arch>".' 'Gray'
Line '   - Sur l''invite noire Arch (archiso), laisse les DEUX cles branchees et tape' 'Gray'
Line '     EXACTEMENT cette commande, puis Entree :' 'Gray'
Line ''
Line '        loadkeys fr; mkdir -p /mnt2; mount -L PIXELGLASS /mnt2 && cd /mnt2/pixelglass && bash setup.sh' 'Green'
Line ''
Line '     (le clavier est en QWERTY a ce moment : le "-" est a cote du "0", la ":" ' 'DarkGray'
Line '      est fait avec Shift+".", le "/" est la touche a cote de "Shift" droit.)' 'DarkGray'
Line '   - Choisis l''option 2) Dual-boot. Il installe dans l''espace libere, Windows' 'Gray'
Line '     intact. Au demarrage, un menu te laissera choisir PixelGlass ou Windows.' 'Gray'
if($uefi){ Line ''; Line '  Si la cle ne boote pas : BIOS (F2 / Suppr au demarrage) > DESACTIVE Secure Boot.' 'Yellow' }
Line ''
Ok 'Preparation Windows terminee. Tout est pret sur les deux cles.'
Pause-Exit 0
