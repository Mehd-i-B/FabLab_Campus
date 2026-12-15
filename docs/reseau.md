# Réseau

![Schéma du réseau](../diagrammes/reseau.png)

Le switch Alcatel-Lucent relie les VLAN. La sortie Internet passe par le serveur Linux, qui fait aussi pare-feu.

| VLAN | Nom | Réseau | Passerelle | Utilisation |
|---|---|---|---|---|
| 10 | SERVEURS-WIN | 192.168.10.0/24 | 192.168.10.1 | Active Directory, DNS, DHCP, fichiers |
| 20 | SERVEURS-LINUX | 192.168.20.0/24 | 192.168.20.1 | Site web et base de données |
| 30 | POSTES-ATELIER | 192.168.30.0/24 | 192.168.30.1 | Postes de l'atelier |
| 40 | EQUIPEMENTS | 192.168.40.0/24 | 192.168.40.1 | Imprimantes 3D |
| 50 | VISITEURS | 192.168.50.0/24 | 192.168.50.1 | Visiteurs, séparés du reste |
| 99 | MGMT | 192.168.99.0/24 | 192.168.99.1 | Administration du switch |

Le détail (flux, tests prévus, points à vérifier) est dans le [journal du switch](../comptes-rendus/2026-12-14/morad-switch.md).

## À faire

- [ ] Noter le modèle exact du switch et sa version AOS
- [ ] Ajouter la configuration réelle du switch dans le dépôt
- [ ] Tester le routage, le DHCP et l'isolation des visiteurs
