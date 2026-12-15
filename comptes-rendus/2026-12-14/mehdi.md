# Compte rendu de Mehdi – lundi 14 décembre

## Ce que j'ai fait

- Création du dépôt GitHub, du README et des issues pour répartir les tâches.
- Préparation des questions, puis entretien avec le client avec Morad (10h10 à 10h35). J'ai ensuite rédigé le compte rendu avec Callixte.
- Connexion de ma VM AlmaLinux au switch avec un commutateur externe Hyper-V, et IP fixe `192.168.20.10`.
- Connexion en SSH depuis mon PC Windows et ping entre Windows et Linux.
- Installation d'Apache, PHP et MariaDB. La page de test s'affiche depuis un autre PC du réseau.
- Début de l'import des employés dans la base à partir d'un CSV.

## Problèmes rencontrés

- La VM perdait son adresse IP : il n'y avait pas de profil réseau enregistré, j'ai créé le profil `lan`.
- Pas de ping entre nos deux réseaux : nous étions dans des VLAN différents et il manquait la passerelle.
- SSH ne répondait plus : la VM était sur le Default Switch et pas sur `projet`.
- Le CSV arrivait dans une seule colonne : il fallait choisir `;` comme séparateur.
