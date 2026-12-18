# Journal de bord – 16 décembre 2026

**Projet :** Projet interdisciplinaire BAC2 – 2026-2027  
**Périmètre personnel :** Réseau – switch Alcatel-Lucent, VLAN et topologie  
**Équipement réseau :** Switch Alcatel-Lucent OmniSwitch (AOS 6)

## 1. Objectif de la journée

La journée a été consacrée à la sécurisation du switch, à la sauvegarde de sa configuration et au début de la documentation technique.

## 2. Travail réalisé – Partie switch

### 2.1 Vérification de l'état du switch

- DHCP : fonctionnel. Les VLAN clients distribuent des adresses à partir de .2, avec la passerelle en .1 sur tous les VLAN.
- SSH : fonctionnel.
- Telnet : coupé.

Les serveurs n'utilisent pas le DHCP :

| Équipement | Adresse | Port |
|---|---|---|
| Serveur Windows (VLAN 10) | 192.168.10.10 | 1/1 |
| Serveur Linux (VLAN 20) | 192.168.20.10 | 1/2 |

Le serveur Linux héberge le service web et assure l'accès à Internet.

### 2.2 Mesures de sécurité appliquées

- Désactivation des ports inutilisés (1/10 à 1/46).
- Restriction des accès d'administration.
- Protection STP/BPDU.
- Arrêt des services inutiles.

### 2.3 Sauvegarde

La configuration du switch a été sauvegardée dans la capture `boot_sauvegarde.txt`, conservée comme sauvegarde de référence.

## 3. Travail réalisé – Documentation

- Vérification de la configuration, relevé des logs et export de la configuration en fichiers texte.
- Rédaction de la justification des mesures retenues pour le switch (`Justification.md`).
- Préparation du schéma de topologie sur Cisco (Packet Tracer).

## 4. Tests effectués

| Test | Résultat |
|---|---|
| Attribution DHCP sur les VLAN clients | OK |
| Connexion SSH | OK |
| Connexion Telnet | Impossible (désactivé) |
| Ports 1/10 à 1/46 | Désactivés |

## 5. Difficultés et points d'attention

- Il faut distinguer la configuration prévue de la configuration réellement appliquée et testée : seule cette dernière doit apparaître dans la documentation.
- La justification doit expliquer pourquoi chaque mesure a été retenue (réduction de la surface d'attaque, protection contre les boucles, etc.).

## 6. Suite du travail

1. Terminer le schéma de topologie avec adresses, ports et principaux flux.
2. Gérer l'accès du VLAN 50 (visiteurs).
3. Compléter l'arborescence de la documentation.
4. Déposer la documentation dans le dépôt Git du groupe.

## 7. Lien avec les consignes du projet

Le travail contribue au livrable du vendredi 18 décembre : un schéma détaillé du réseau avec plan d'adressage et principaux flux, ainsi que la documentation technique versionnée avec Git.

---

**Bilan de la journée :** le switch est sécurisé, sa configuration est sauvegardée et la documentation est en cours de rédaction. Le schéma de topologie reste à finaliser.
