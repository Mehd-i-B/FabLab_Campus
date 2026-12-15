# Compte rendu de Mehdi – mardi 15 décembre

## Ce que j'ai fait

- Rangement des comptes rendus du groupe sur GitHub.
- Aide sur le serveur Windows : recherche du problème de connexion d'un client au domaine (DNS, DHCP).
- Correction du script de création des tables de la base `fablab`.
- Passage du site en HTTPS avec un certificat auto-signé.
- Envoi des fichiers du site sur le serveur Linux avec `scp`.
- Rédaction de la documentation Linux et base de données, puis réorganisation du dépôt avec l'aide de Claude.

## Problèmes rencontrés

- Erreur 150 à la création des tables : les clés étrangères ne correspondaient pas aux tables existantes.
- `openssl` n'était pas installé sur la VM.
- Le navigateur affiche « Not secure », car le certificat est auto-signé.
- L'ancienne page de test s'affichait à la place du site : `index.php` passait avant `index.html`.
