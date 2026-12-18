# Journal de bord – 15 décembre 2026

**Projet :** Projet interdisciplinaire BAC2 – 2026-2027  
**Périmètre personnel :** Réseau – switch Alcatel-Lucent, VLAN et topologie  
**Équipement réseau :** Switch Alcatel-Lucent OmniSwitch (AOS 6)

## 1. Objectif de la journée

La journée a été consacrée à la prise en main du switch et à la mise en place de son administration à distance sécurisée : VLAN de management, compte administrateur, accès SSH et suppression de Telnet.

## 2. Travail réalisé – Partie switch

### 2.1 État des lieux

- Relevé de la version du système : AOS 6.
- Contrôle de la configuration de départ et des ports disponibles.
- Définition du port d'administration : le PC d'administration est branché sur le port 1/47.

### 2.2 VLAN 99 de management

| Élément | Valeur |
|---|---|
| VLAN | 99 (MGMT) |
| Réseau | 192.168.99.0/24 |
| IP du switch | 192.168.99.2 |
| IP du PC d'administration | 192.168.99.10 |
| Port du PC d'administration | 1/47 (VLAN 99) |

Le PC d'administration n'a aucun lien vers le serveur Linux : l'administration du switch reste isolée du reste de l'infrastructure.

### 2.3 Compte administrateur et accès distants

- Création d'un compte administrateur dédié.
- Activation de SSH pour l'administration à distance.
- Désactivation de Telnet, protocole non chiffré.

## 3. Tests effectués

| Test | Résultat |
|---|---|
| Connexion SSH avec PuTTY depuis le PC d'administration | OK |
| Connexion SSH avec PowerShell / OpenSSH | Échec |
| Connexion Telnet | Désactivé |

## 4. Difficultés et points d'attention

- Avec PowerShell / OpenSSH, la connexion SSH échoue : d'abord à cause de la clé d'hôte du switch (`ssh-dss`, algorithme ancien non accepté par défaut par OpenSSH récent), puis avec une erreur sur l'algorithme MAC.
- Solution retenue : utiliser PuTTY, qui accepte ces algorithmes et se connecte correctement.
- Point à signaler dans la justification : le switch AOS 6 impose des algorithmes anciens, ce qui limite le choix des clients SSH.

## 5. Suite du travail

1. Vérifier que le DHCP fonctionne sur les VLAN.
2. Désactiver les ports inutilisés.
3. Mettre en place la protection STP/BPDU et couper les services inutiles.
4. Sauvegarder la configuration.
5. Commencer la documentation du switch.

## 6. Lien avec les consignes du projet

Le travail contribue à la sécurisation de l'infrastructure et à la documentation technique demandées pour le dossier du projet. Chaque configuration réalisée avec l'aide d'une IA doit être comprise, vérifiée et pouvoir être expliquée lors des évaluations.

---

**Bilan de la journée :** le switch est administrable en SSH depuis le VLAN 99 et Telnet est désactivé. La difficulté liée à OpenSSH est identifiée et contournée avec PuTTY.
