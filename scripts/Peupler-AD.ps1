# ============================================================
#  Peupler-AD.ps1 : OU, groupes, utilisateurs et ordinateurs fictifs
#  A lancer sur le controleur de domaine, en PowerShell administrateur.
#  Aucune GPO n'est creee.
# ============================================================
Import-Module ActiveDirectory

$Domaine   = Get-ADDomain
$DN        = $Domaine.DistinguishedName      # ex : DC=entreprise,DC=local
$Suffixe   = $Domaine.DNSRoot                # ex : entreprise.local
$Racine    = "Entreprise"
$MotDePasseTemp = Read-Host "Mot de passe temporaire des utilisateurs fictifs" -AsSecureString

function New-OUSiAbsente($Nom, $Chemin) {
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$Nom'" -SearchBase $Chemin -SearchScope OneLevel -ErrorAction SilentlyContinue)) {
        New-ADOrganizationalUnit -Name $Nom -Path $Chemin -ProtectedFromAccidentalDeletion $true
    }
    "OU=$Nom,$Chemin"
}

# 1. Arborescence des OU
$OURacine  = New-OUSiAbsente $Racine $DN
$OUUsers   = New-OUSiAbsente "Utilisateurs" $OURacine
$OUGroupes = New-OUSiAbsente "Groupes"      $OURacine
$OUPC      = New-OUSiAbsente "Ordinateurs"  $OURacine
$OUSrv     = New-OUSiAbsente "Serveurs"     $OURacine

$Services = "Direction","RH","Comptabilite","Informatique","Commercial"
foreach ($s in $Services) {
    New-OUSiAbsente $s $OUUsers | Out-Null
    New-OUSiAbsente $s $OUPC    | Out-Null
}

# 2. Groupes de securite (un par service + un groupe global)
foreach ($s in $Services) {
    if (-not (Get-ADGroup -Filter "Name -eq 'GG_$s'" -ErrorAction SilentlyContinue)) {
        New-ADGroup -Name "GG_$s" -GroupScope Global -GroupCategory Security -Path $OUGroupes -Description "Membres du service $s"
    }
}
if (-not (Get-ADGroup -Filter "Name -eq 'GG_TousLesEmployes'" -ErrorAction SilentlyContinue)) {
    New-ADGroup -Name "GG_TousLesEmployes" -GroupScope Global -GroupCategory Security -Path $OUGroupes -Description "Tous les employes"
}

# 3. Utilisateurs fictifs
$Utilisateurs = @(
  @{P="Sophie";  N="Martin";   S="Direction";    T="Directrice generale"},
  @{P="Karim";   N="Benali";   S="Direction";    T="Directeur adjoint"},
  @{P="Nadia";   N="Lefevre";  S="RH";           T="Responsable RH"},
  @{P="Julien";  N="Moreau";   S="RH";           T="Charge de recrutement"},
  @{P="Amina";   N="Haddad";   S="Comptabilite"; T="Chef comptable"},
  @{P="Thomas";  N="Garcia";   S="Comptabilite"; T="Comptable"},
  @{P="Yassine"; N="El Amrani";S="Informatique"; T="Administrateur systeme"},
  @{P="Lea";     N="Dubois";   S="Informatique"; T="Technicienne support"},
  @{P="Mehdi";   N="Rahmani";  S="Informatique"; T="Developpeur"},
  @{P="Camille"; N="Petit";    S="Commercial";   T="Responsable commerciale"},
  @{P="Omar";    N="Ziani";    S="Commercial";   T="Commercial"},
  @{P="Ines";    N="Roux";     S="Commercial";   T="Assistante commerciale"}
)
foreach ($u in $Utilisateurs) {
    $login = ($u.P.Substring(0,1) + "." + ($u.N -replace ' ','')).ToLower()
    if (-not (Get-ADUser -Filter "SamAccountName -eq '$login'" -ErrorAction SilentlyContinue)) {
        New-ADUser -Name "$($u.P) $($u.N)" -GivenName $u.P -Surname $u.N `
            -SamAccountName $login -UserPrincipalName "$login@$Suffixe" `
            -DisplayName "$($u.P) $($u.N)" -Title $u.T -Department $u.S `
            -Company "Entreprise" -EmailAddress "$login@$Suffixe" `
            -Path "OU=$($u.S),$OUUsers" -AccountPassword $MotDePasseTemp `
            -Enabled $true -ChangePasswordAtLogon $true
    }
    Add-ADGroupMember -Identity "GG_$($u.S)"         -Members $login
    Add-ADGroupMember -Identity "GG_TousLesEmployes" -Members $login
}

# 4. Ordinateurs fictifs (2 postes par service + serveurs)
$Prefixes = @{Direction="DIR";RH="RH";Comptabilite="CPT";Informatique="IT";Commercial="COM"}
foreach ($s in $Services) {
    1..2 | ForEach-Object {
        $nom = "PC-$($Prefixes[$s])-{0:D2}" -f $_
        if (-not (Get-ADComputer -Filter "Name -eq '$nom'" -ErrorAction SilentlyContinue)) {
            New-ADComputer -Name $nom -SamAccountName $nom -Path "OU=$s,$OUPC" `
                -Description "Poste de travail du service $s" -OperatingSystem "Windows 11 Professionnel" -Enabled $true
        }
    }
}
foreach ($srv in @(@{N="SRV-FICHIERS";D="Serveur de fichiers"}, @{N="SRV-IMPRESSION";D="Serveur d'impression"}, @{N="SRV-WEB";D="Serveur web intranet"})) {
    if (-not (Get-ADComputer -Filter "Name -eq '$($srv.N)'" -ErrorAction SilentlyContinue)) {
        New-ADComputer -Name $srv.N -SamAccountName $srv.N -Path $OUSrv -Description $srv.D -OperatingSystem "Windows Server 2025" -Enabled $true
    }
}

# 5. Recapitulatif
Write-Host "`n=== Resultat ===" -ForegroundColor Green
Get-ADOrganizationalUnit -Filter * -SearchBase $OURacine | Select-Object Name, DistinguishedName | Format-Table -AutoSize
Get-ADUser -Filter * -SearchBase $OUUsers -Properties Department, Title | Select-Object Name, SamAccountName, Department, Title | Format-Table -AutoSize
Get-ADGroup -Filter * -SearchBase $OUGroupes | Select-Object Name | Format-Table -AutoSize
Get-ADComputer -Filter * -SearchBase $OURacine -Properties Description | Select-Object Name, Description | Format-Table -AutoSize
