# Plan d'adressage

Projet interdisciplinaire BAC2 2026-2027

## Réseaux par VLAN

| VLAN | Nom | Réseau | Masque | Plage d'hôtes | Broadcast |
|---|---|---|---|---|---|
| 10 | SERVEURS-WIN | 192.168.10.0/24 | 255.255.255.0 | Sans objet (adressage statique) | 192.168.10.255 |
| 20 | SERVEURS-LINUX | 192.168.20.0/24 | 255.255.255.0 | Sans objet (adressage statique) | 192.168.20.255 |
| 30 | POSTES-ATELIER | 192.168.30.0/24 | 255.255.255.0 | 192.168.30.1 - 192.168.30.254 | 192.168.30.255 |
| 40 | EQUIPEMENTS | 192.168.40.0/24 | 255.255.255.0 | 192.168.40.1 - 192.168.40.254 | 192.168.40.255 |
| 50 | VISITEURS | 192.168.50.0/24 | 255.255.255.0 | 192.168.50.1 - 192.168.50.254 | 192.168.50.255 |
| 99 | MGMT | 192.168.99.0/24 | 255.255.255.0 | Sans objet (adressage statique) | 192.168.99.255 |

## Adresses attribuées

| Équipement | VLAN | Adresse IP | Port du switch |
|---|---|---|---|
| PC d'administration | 99 | 192.168.99.10/24 (statique) | 1/47 |
| Serveur Windows | 10 | 192.168.10.10/24 (statique) | 1/1 |
| Serveur Linux (service web) | 20 | 192.168.20.10/24 (statique) | 1/2 |

## Passerelles et DHCP

| VLAN | Passerelle par défaut | Mode d'attribution des adresses |
|---|---|---|
| 10 | 192.168.10.1 | Adressage statique (sans DHCP) |
| 20 | 192.168.20.1 | Adressage statique (sans DHCP) |
| 30 | 192.168.30.1 | Adressage dynamique (DHCP), attribution à partir de 192.168.30.2 |
| 40 | 192.168.40.1 | Adressage dynamique (DHCP), attribution à partir de 192.168.40.2 |
| 50 | 192.168.50.1 | Adressage dynamique (DHCP), attribution à partir de 192.168.50.2 |
| 99 | 192.168.99.1 | Adressage statique (sans DHCP) |

## Ports désactivés

Les ports 10 à 46 sont désactivés.
