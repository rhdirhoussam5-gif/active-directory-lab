# Lab Active Directory (Windows Server)

Mise en place d'un contrôleur de domaine Active Directory dans une machine virtuelle, puis peuplement de l'annuaire avec une structure d'entreprise fictive (OU, groupes, utilisateurs, ordinateurs) et application de stratégies de groupe (GPO).

## Contenu du dépôt

| Dossier | Fichier | Rôle |
|---|---|---|
| `scripts/` | `autounattend.xml` | Fichier de réponse pour une installation automatique de Windows Server (disque, langue fr-FR, nom `DC01`, fuseau horaire). |
| `scripts/` | `Peupler-AD.ps1` | Script PowerShell qui crée les OU, groupes, utilisateurs et ordinateurs fictifs. |
| `iso/` | `DC-Setup.iso` | ISO contenant `autounattend.xml` et `Peupler-AD.ps1`, à monter dans la VM pendant l'installation. |
| `iso/` | `Peupler-AD.iso` | ISO contenant uniquement `Peupler-AD.ps1`. |
| `docs/` | `Guide-Commandes-AD.docx` | Guide des commandes utilisées pendant le projet. |
| `captures/` | `*.png` | Captures d'écran des résultats. |

## Structure créée par `Peupler-AD.ps1`

```
Entreprise
├── Utilisateurs
│   ├── Direction
│   ├── RH
│   ├── Comptabilite
│   ├── Informatique
│   └── Commercial
├── Ordinateurs   (mêmes sous-OU par service)
├── Groupes       (GG_<Service> + GG_TousLesEmployes)
└── Serveurs      (SRV-FICHIERS, SRV-IMPRESSION, SRV-WEB)
```

- 12 utilisateurs fictifs (login `p.nom`), répartis dans les 5 services, membres du groupe de leur service et de `GG_TousLesEmployes`.
- 2 postes par service (`PC-DIR-01`, `PC-IT-02`, ...) et 3 serveurs.
- Le mot de passe temporaire est demandé au lancement (rien n'est stocké dans le script) et doit être changé à la première connexion.

## Utilisation

1. Créer la VM Windows Server et monter l'ISO d'installation ainsi que `iso/DC-Setup.iso` : l'installation se fait sans intervention grâce à `autounattend.xml`.
2. Installer le rôle AD DS et promouvoir le serveur en contrôleur de domaine :
   ```powershell
   Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
   Install-ADDSForest -DomainName "entreprise.local"
   ```
3. Après le redémarrage, lancer en PowerShell administrateur :
   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   .\Peupler-AD.ps1
   ```

## Captures

| | |
|---|---|
| Résultat du script | ![](captures/resultat-peupler-ad.png) |
| Utilisateurs et ordinateurs AD (dossiers) | ![](captures/dsa-dossiers.png) |
| OU Informatique | ![](captures/dsa-informatique.png) |
| `Get-ADUser` | ![](captures/get-aduser.png) |
| `Get-ADComputer` avec IP | ![](captures/get-adcomputer-ip.png) |
| Gestionnaire DNS | ![](captures/dns-manager.png) |
| GPMC : domaine | ![](captures/gpmc-domaine.png) |
| GPMC : Default Domain Policy | ![](captures/gpmc-default-domain-policy.png) |
| GPO : blocage du stockage amovible | ![](captures/gpo-removable-storage.png) |
| GPO USB liée | ![](captures/gpmc-usb-liee.png) |
