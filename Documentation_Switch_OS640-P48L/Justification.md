# Justification des mesures de sécurité du switch

Switch Alcatel-Lucent (AOS 6), projet interdisciplinaire BAC2 2026-2027

## 1. Segmentation en VLAN

- **Risque :** sur un réseau unique, un poste compromis ou un visiteur peut atteindre tous les équipements.
- **Mesure :** création des VLAN 10, 20, 30, 40, 50 et 99.
- **Justification :** chaque usage est séparé. Le trafic entre VLAN est routé par le switch, où il peut être filtré.
- **Vérification :** `show vlan`

## 2. VLAN de gestion et restriction d'accès

- **Risque :** un utilisateur ordinaire pourrait tenter d'administrer le switch.
- **Mesure :** adresse de gestion 192.168.99.2 dans le VLAN 99. Seul le PC 192.168.99.10 est autorisé vers cette adresse (règles `R_ADMIN_OK` et `R_ADMIN_DENY`).
- **Justification :** l'administration est séparée du trafic des utilisateurs.
- **Vérification :** `show ip interface`, `show policy rule`

## 3. Administration par SSH

- **Risque :** une connexion non chiffrée permet d'intercepter les identifiants.
- **Mesure :** SSH activé avec authentification locale, taille minimale du mot de passe de 6 caractères, déconnexion de la console après 10 minutes d'inactivité.
- **Justification :** la session est chiffrée et une session oubliée ne reste pas ouverte.
- **Vérification :** `show ip service`, `show aaa authentication`

## 4. Désactivation des services non chiffrés

- **Risque :** Telnet, FTP et HTTP transmettent les données en clair.
- **Mesure :** désactivation de Telnet, FTP et HTTP.
- **Justification :** la surface d'attaque est réduite.
- **Vérification :** `show ip service`

## 5. Isolation des visiteurs

- **Risque :** un appareil inconnu pourrait accéder aux ressources internes.
- **Mesure :** la règle `ISOLER_VISITEURS` bloque le VLAN 50 vers les VLAN 10, 20, 30, 40 et 99. Deux exceptions : DNS (192.168.10.10, UDP 53) et extranet (192.168.20.10, TCP 443).
- **Justification :** les visiteurs n'obtiennent vers ces réseaux que les accès nécessaires.
- **Vérification :** `show policy rule`, puis test depuis un poste visiteur

## 6. Ports visiteurs et ports inutilisés

- **Risque :** une personne ayant accès au switch peut brancher un appareil sur un port libre.
- **Mesure :** les ports 1/9 à 1/20 sont réservés aux visiteurs (VLAN 50). Les ports 1/21 à 1/46 sont désactivés.
- **Justification :** les besoins des visiteurs sont couverts, et un appareil branché sur ces ports reste soumis à l'isolation. Les autres ports restent fermés.
- **Vérification :** `show vlan 50 port`, `show interfaces status`

## 7. Sécurité des ports

- **Risque :** un équipement peut être remplacé par un appareil non autorisé.
- **Mesure :** port security activée sur les ports 1/7 et 1/8 (équipements).
- **Justification :** le switch contrôle les adresses MAC admises sur ces ports.
- **Vérification :** `show port-security`

## 8. Protections du réseau

- **Risque :** un faux serveur DHCP ou une boucle de câblage peut perturber le réseau.
- **Mesure :** DHCP snooping sur les VLAN 30 et 50, détection de boucle activée.
- **Justification :** les réponses DHCP sont contrôlées et les boucles sont détectées.
- **Vérification :** `show ip helper`, `show loopback-detection`

## 9. Horodatage

- **Risque :** sans heure fiable, les journaux sont difficiles à exploiter.
- **Mesure :** synchronisation NTP sur 192.168.10.10.
- **Justification :** les événements peuvent être replacés dans l'ordre.
- **Vérification :** `show ntp client`

## 10. Sauvegarde de la configuration

- **Risque :** une panne ou une erreur de manipulation peut faire perdre la configuration.
- **Mesure :** conservation d'une copie de `boot.cfg`.
- **Justification :** la configuration peut être reconstruite plus rapidement.
- **Vérification :** comparer la copie avec `more /flash/working/boot.cfg`
