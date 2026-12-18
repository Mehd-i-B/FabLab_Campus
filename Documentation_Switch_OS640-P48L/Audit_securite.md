# Audit de sécurité du switch

Switch Alcatel-Lucent (AOS 6), projet interdisciplinaire BAC2 2026-2027

## 1. Portée et méthode

Revue de la configuration `boot.cfg` capturée le 17/12/2026 à 12:10. Il s'agit d'une analyse de la configuration : les constats marqués « à tester » n'ont pas été vérifiés sur le switch.

## 2. Points conformes

| Mesure | État dans la configuration |
|---|---|
| Segmentation | VLAN 10, 20, 30, 40, 50, 99 |
| Administration chiffrée | SSH activé, authentification locale |
| Services en clair | Telnet, FTP et HTTP désactivés |
| Accès à 192.168.99.2 | limité au PC 192.168.99.10 |
| Isolation des visiteurs | bloquée vers les réseaux internes, sauf DNS et extranet (443) |
| Ports inutilisés | 1/21 à 1/46 désactivés |
| Réseau | DHCP snooping (VLAN 30 et 50), détection de boucle |
| Sessions et heure | expiration après 10 min, NTP |

## 3. Constats

| N° | Gravité | Constat | Recommandation |
|---|---|---|---|
| C1 | Élevée (à tester) | Les règles ne protègent que 192.168.99.2. SSH et HTTPS pourraient répondre sur les passerelles des autres VLAN, dont 192.168.50.1 pour les visiteurs | Bloquer SSH et HTTPS vers les passerelles |
| C2 | Élevée (à tester) | Le changement du mot de passe administrateur par défaut n'est pas vérifiable dans `boot.cfg` | Vérifier et changer si nécessaire |
| C3 | Faible | Aucun serveur de journaux distant visible | Envoyer les journaux vers un serveur |
| C4 | Faible | NTP sans authentification | Limite à documenter |
| C5 | Information | Pas de filtrage entre les VLAN 10, 20, 30 et 40 | Filtrer selon les besoins ou justifier |

## 4. Corrections proposées

Appliquer une correction à la fois, tester, puis sauvegarder.

### C1 : accès au switch par les passerelles

```
policy network group SWITCH_IPS 192.168.10.1 192.168.20.1 192.168.30.1 192.168.40.1 192.168.50.1
policy condition C_SW_SSH destination network group SWITCH_IPS destination tcp port 22
policy condition C_SW_HTTPS destination network group SWITCH_IPS destination tcp port 443
policy rule R_SW_SSH precedence 150 condition C_SW_SSH action A_DENY
policy rule R_SW_HTTPS precedence 150 condition C_SW_HTTPS action A_DENY
qos apply
```

À tester depuis un poste visiteur et un poste atelier : le filtrage du trafic destiné au switch doit être confirmé.

### Sauvegarde après validation

```
write memory
copy working certified
```

## 5. Tests à réaliser

| Test | Résultat attendu | Résultat obtenu |
|---|---|---|
| Visiteur vers https://extranet.projet.lan | accès | |
| Visiteur vers un poste atelier | refusé | |
| Visiteur : SSH vers 192.168.50.1 | refusé | |
| PC admin : SSH vers 192.168.99.2 | accès | |
| Autre poste : SSH vers 192.168.99.2 | refusé | |
| DHCP sur les VLAN 30, 40 et 50 | adresse reçue | |

## 6. Conclusion

La base est en place (segmentation, SSH, isolation des visiteurs, ports 1/21 à 1/46 fermés). Les priorités sont C1 et C2.
