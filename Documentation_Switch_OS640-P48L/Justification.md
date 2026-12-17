# Justification des mesures de sécurité du switch

Switch Alcatel-Lucent (AOS 6), projet interdisciplinaire BAC2 2026-2027

## 1. Segmentation en VLAN

- **Risque :** sur un réseau unique, un poste compromis ou un visiteur peut atteindre tous les équipements.
- **Mesure :** création des VLAN 10, 20, 30, 40, 50 et 99.
- **Justification :** chaque usage est isolé, ce qui limite la propagation d'un incident. Les échanges entre VLAN passent par un routeur, où ils peuvent être filtrés.
- **Vérification :** `show vlan`

## 2. VLAN de gestion dédié (99)

- **Risque :** un utilisateur ordinaire pourrait tenter de se connecter à l'interface d'administration.
- **Mesure :** l'adresse de gestion du switch est placée dans le VLAN 99.
- **Justification :** l'administration est séparée du trafic des utilisateurs.
- **Vérification :** `show ip interface`

## 3. Administration par SSH

- **Risque :** une connexion non chiffrée permet d'intercepter les identifiants.
- **Mesure :** activation de SSH.
- **Justification :** la session, identifiants compris, est chiffrée.
- **Vérification :** `show ip service`

## 4. Désactivation de Telnet

- **Risque :** Telnet transmet les identifiants et les commandes en clair.
- **Mesure :** désactivation du service Telnet.
- **Justification :** il ne reste pas d'accès non chiffré par Telnet, et SSH le remplace.
- **Vérification :** `show ip service`

## 5. Désactivation des ports 10 à 46

- **Risque :** une personne ayant accès au switch peut brancher un appareil sur un port libre.
- **Mesure :** les ports 10 à 46 sont désactivés.
- **Justification :** la surface d'attaque physique est réduite. Un port n'est activé qu'en cas de besoin.
- **Vérification :** `show interfaces status`

## 6. Sauvegarde de la configuration

- **Risque :** une panne ou une erreur de manipulation peut faire perdre la configuration.
- **Mesure :** conservation d'une sauvegarde (`boot.cfg`).
- **Justification :** la configuration peut être reconstruite plus rapidement.
- **Vérification :** comparer la sauvegarde avec `show configuration snapshot`
