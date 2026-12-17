# Compte rendu de Mehdi – mercredi 16 décembre

## Ce que j'ai fait

- Création de deux sites HTTPS sur le serveur Linux : l'intranet et l'extranet.
- Accès limité par VLAN, avec le pare-feu (une zone par réseau) et Apache.
- Sécurisation de SSH : connexion par clé, `root` interdit et fail2ban contre les tentatives répétées.
- Création d'un volume séparé de 5 Go (LVM, XFS) pour les fichiers déposés.
- Installation de PHP 8.6.
- Import de la nouvelle version de la base et création de deux utilisateurs avec des droits limités.
- Passage aux noms `intranet.projet.lan` et `extranet.projet.lan`, avec un nouveau certificat.
- Début des sauvegardes automatiques.
- Aide sur Windows Server : DNS avec l'AD et permissions des dossiers partagés.
- Ajout de la documentation Linux sur GitHub, avec l'aide de Claude.

## Problèmes rencontrés

- SSH s'est coupé pendant la configuration du pare-feu : la zone n'autorisait pas encore `ssh`.
- Le volume `uploads` ne se montait pas : il y avait des espaces dans les options de `fstab`.
- La nouvelle base ne s'importait pas par-dessus l'ancienne : il a fallu la recréer.
- Les visiteurs (VLAN 50) n'atteignent pas l'extranet : le blocage semble venir du switch, à voir avec Morad.
- La sauvegarde était incomplète : `tar` n'était pas installé. Je l'ai corrigé le 17 au matin.
