# Audit de sécurité – WINSERV\_PROJET (projet.lan)

Serveur Windows Server 2025 Standard (contrôleur de domaine) – audit du 18/12/2026

## 1. Contexte et périmètre

Cet audit porte sur le serveur **WINSERV\_PROJET** (IP 192.168.10.10), seul contrôleur de domaine du domaine **projet.lan**. Il héberge les rôles Active Directory, DNS, DHCP et Services de fichiers, avec Windows Server Backup installé.

**Méthode :** analyse de l’inventaire de configuration exporté par PowerShell le 18/12/2026 (système, réseau, rôles, disques, AD, DNS, GPO, partages, droits NTFS de `C:\Profils`, sauvegarde, tâches planifiées). Il s’agit d’un audit de configuration : aucun test d’intrusion n’a été réalisé. Certains points (politique de mot de passe, SMBv1, pare-feu, RDP, etc.) restent à vérifier avec le script `Audit-Securite-WinServ.ps1` (voir section 6).

## 2. Résumé

| Gravité | Nombre | Points principaux |
| --- | --- | --- |
| Élevée | 3 | Partage Backup ouvert à tous, profils lisibles par tous les utilisateurs, AD non sauvegardé |
| Moyenne | 4 | Partage Partage ouvert, sauvegarde sous-dimensionnée, fonctionnalités inutiles, compte de service |
| Faible | 4 | Schema Admins, nom d’hôte, contrôleur unique, partition EFI |

## 3. Constats détaillés

| # | Gravité | Constat | Risque | Correction |
| --- | --- | --- | --- | --- |
| 1 | Élevée | Partage `Backup` (`C:\Backup`) : **Everyone en Change** | N’importe quel utilisateur peut lire, modifier ou supprimer des sauvegardes | Retirer Everyone, ne laisser que BUILTIN\\Administrators |
| 2 | Élevée | `C:\Profils` : `BUILTIN\Users` a la lecture, héritée de `C:\` | Chaque utilisateur peut lire les profils des autres (Bureau, documents) | Couper l’héritage et n’accorder que le nécessaire |
| 3 | Élevée | Sauvegarde planifiée : seulement `C:\Partage\*` (SystemState = False, BMR = False) | AD, DNS, GPO et profils non sauvegardés : une panne du serveur entraîne la perte du domaine | Sauvegarder l’état système et les dossiers (script de sauvegarde) |
| 4 | Moyenne | Partage `Partage` : Everyone en Change au niveau du partage | Acceptable uniquement si les droits NTFS (groupes GL) sont stricts | Vérifier les ACL NTFS, restreindre le partage aux groupes concernés |
| 5 | Moyenne | Disque de sauvegarde de 1,86 Go (1,64 Go libres), 1 seule version conservée | Trop petit pour l’état système ; pas d’historique | Ajouter un disque dédié d’au moins 40 Go (E:) |
| 6 | Moyenne | Fonctionnalités inutiles sur un DC : Wireless LAN Service, XPS Viewer, Windows Admin Center Setup | Surface d’attaque augmentée sans bénéfice | Désinstaller Wireless-Networking et XPS-Viewer ; vérifier l’usage de Windows Admin Center |
| 7 | Moyenne | Compte de service `svc-intranet` actif (membre de Domain Users) | Un compte de service mal protégé est une cible classique | Vérifier mot de passe fort, absence de SPN inutile, droits minimaux |
| 8 | Faible | `Administrator` est membre permanent de Schema Admins et Enterprise Admins | Privilèges excessifs en permanence | Retirer des groupes d’administration de la forêt hors besoin |
| 9 | Faible | Nom d’hôte avec underscore (`WINSERV_PROJET`) | Caractère déconseillé dans un nom DNS/NetBIOS, source possible de problèmes de jonction au domaine | À corriger lors d’une reconstruction (ne pas renommer un DC à la légère) |
| 10 | Faible | Un seul contrôleur de domaine | Aucune redondance : panne = domaine indisponible | Prévoir un 2e DC à terme ; en attendant, sauvegarde fiable |
| 11 | Faible | Partition EFI (FAT32, 196 Mo) en état *Warning / Full Repair Needed* | Risque pour le démarrage de la machine | Vérifier et réparer la partition |

**Point lié :** le partage `Profils` n’accorde que la lecture (Everyone et Domain Users = Read). Les profils itinérants ne peuvent donc pas s’y écrire ; le niveau Change est nécessaire sur le partage pour Domain Users (le NTFS fait ensuite le tri).

## 4. Points positifs

- Compte **Guest désactivé**.
- Le groupe **Domain Admins** ne contient que le compte Administrator.
- **Microsoft Defender** installé ; politique **App Control for Business** en mode Enforced.
- Une GPO d’audit (**GPO\_audit**) est en place.
- Zone DNS `projet.lan` **intégrée à l’Active Directory**.
- Structure AD claire : OU par service, groupes GG/GL selon le modèle AGDLP.
- Adresse IP **statique** et DNS pointant sur lui-même (cohérent pour un DC).

## 5. Plan d’action (par priorité)

1. **Sauvegarder d’abord** : ajouter un disque E: et lancer `Sauvegarde-WinServ.ps1 -Dest "E:\"`.
2. Corriger le partage `Backup` et les droits de `C:\Profils` (commandes ci-dessous).
3. Passer le partage `Profils` en Change pour Domain Users.
4. Vérifier les droits NTFS de `C:\Partage`.
5. Désinstaller les fonctionnalités inutiles.
6. Contrôler le compte `svc-intranet` et la politique de mot de passe.
7. Réparer la partition EFI.

```powershell
# 1. Backup : retirer Everyone
Remove-SmbShareAccess -Name Backup -AccountName Everyone -Force
Grant-SmbShareAccess -Name Backup -AccountName "BUILTIN\Administrators" -AccessRight Full -Force

# 2. Profils : couper l'héritage de C:\ et ne garder que le nécessaire
icacls C:\Profils /inheritance:r
icacls C:\Profils /grant "SYSTEM:(OI)(CI)F" "BUILTIN\Administrators:(OI)(CI)F" "CREATOR OWNER:(OI)(CI)(IO)F" "PROJET\Domain Users:(RD,AD)"

# 3. Partage Profils : écriture pour Domain Users
Grant-SmbShareAccess -Name Profils -AccountName "PROJET\Domain Users" -AccessRight Change -Force

# 4. Fonctionnalités inutiles (redémarrage possible)
Uninstall-WindowsFeature Wireless-Networking, XPS-Viewer
```

Après la modification des droits de `C:\Profils`, tester la connexion d’un utilisateur pour confirmer que son profil se crée correctement.

## 6. Vérifications complémentaires (script d’audit)

Le script `Audit-Securite-WinServ.ps1` (lecture seule) contrôle ce que l’inventaire ne montre pas. Chaque ligne ressort en **\[OK\]** ou **\[ATTENTION\]** dans `C:\Audit_Securite.txt` :

- politique de mot de passe du domaine (longueur, complexité, verrouillage, historique) ;
- comptes privilégiés, mots de passe qui n’expirent jamais, comptes inactifs, comptes avec SPN, délégation non contrainte, âge du mot de passe krbtgt ;
- SMBv1 et signature SMB, pare-feu, RDP et NLA, signature LDAP, NTLMv2, Secure Boot, ports en écoute ;
- partages et droits NTFS (Everyone / Users) ;
- DNS : mises à jour dynamiques et transferts de zone ;
- Defender, correctifs, politique d’audit, échecs de connexion sur 24 h.

## 7. Conclusion

La structure du domaine est propre et bien organisée, mais deux risques dominent : **des sauvegardes lisibles et modifiables par tous**, et **l’absence de sauvegarde de l’Active Directory**. Les corrections sont rapides à appliquer. Une fois le script d’audit exécuté, ses résultats permettront de compléter ce document et de confirmer les points encore non vérifiés.
