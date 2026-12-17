# Documentation du switch Alcatel-Lucent OS640-P48L

Projet interdisciplinaire BAC2 2026-2027, branche `switch`

## Objectif

Ce dossier documente la configuration et la sécurisation du switch Alcatel-Lucent (AOS 6) utilisé dans l'infrastructure du projet.

## Arborescence

```
Documentation_Switch_OS640-P48L/
├── README.md
├── Justification.md
├── 01_Infrastructure/
│   ├── Infrastructure.txt
│   ├── plan_adressage.md
│   └── Topologie.png
├── FichierBoot/
│   ├── boot.cfg
│   └── boot_sauvegarde.txt
├── 02_VLAN_Ports.txt
├── 03_Reseau.txt
├── 04_Security.txt
├── 05_Logs.txt
└── 06_Configuration.txt
```

## Contenu

| Fichier | Description |
|---|---|
| [Justification.md](Justification.md) | Justification des mesures de sécurité |
| [Infrastructure.txt](01_Infrastructure/Infrastructure.txt) | Description de l'infrastructure |
| [plan_adressage.md](01_Infrastructure/plan_adressage.md) | Plan d'adressage IP et VLAN |
| [Topologie.png](01_Infrastructure/Topologie.png) | Schéma de la topologie réseau |
| [boot.cfg](FichierBoot/boot.cfg) | Fichier de configuration chargé au démarrage |
| [boot_sauvegarde.txt](FichierBoot/boot_sauvegarde.txt) | Sauvegarde de la configuration |
| [02_VLAN_Ports.txt](02_VLAN_Ports.txt) | VLAN et affectation des ports |
| [03_Reseau.txt](03_Reseau.txt) | Configuration réseau |
| [04_Security.txt](04_Security.txt) | Mesures de sécurité |
| [05_Logs.txt](05_Logs.txt) | Journaux du switch |
| [06_Configuration.txt](06_Configuration.txt) | Export de la configuration |

## VLAN

| VLAN | Nom | Réseau |
|---|---|---|
| 10 | SERVEURS-WIN | 192.168.10.0/24 |
| 20 | SERVEURS-LINUX | 192.168.20.0/24 |
| 30 | POSTES-ATELIER | 192.168.30.0/24 |
| 40 | EQUIPEMENTS | 192.168.40.0/24 |
| 50 | VISITEURS | 192.168.50.0/24 |
| 99 | MGMT | 192.168.99.0/24 |

## Mesures de sécurité

- **VLAN de gestion dédié (99)** : sépare l'administration du switch du trafic des utilisateurs.
- **Accès en SSH** : les échanges d'administration sont chiffrés.
- **Telnet désactivé** : évite la circulation des identifiants en clair.
- **Ports 10 à 46 désactivés** : empêche le branchement d'un appareil non autorisé sur ces ports.

> Les mots de passe, hachages et clés ne doivent pas figurer dans ce dépôt.
