# FabLab Campus

Projet interdisciplinaire BAC2 2026-2027, groupe 7 (HEH).

On met en place l'informatique d'un atelier d'impression 3D : un site web avec sa base de données, un serveur Linux, un serveur Windows et le réseau.

## Le groupe

| Membre | S'occupe de |
|---|---|
| Mehdi BOITEL | Serveur Linux, base de données |
| Callixte RUELLE | MCD, MLD, base de données |
| Antoine BÉÂTRE | Site web en PHP |
| Morad BENHASSAINE | Switch, VLAN, schéma réseau |
| Noam DESCAMBS | Serveur Windows |

## Où trouver quoi

- `docs/` : la documentation technique
  - [Serveur Linux](docs/serveur-linux.md)
  - [Serveur Linux : mise à jour du 16 décembre](docs/serveur-linux-maj-2026-12-16.md)
  - [Base de données](docs/base-de-donnees.md)
  - [Réseau](docs/reseau.md)
- `diagrammes/` : [MCD](diagrammes/MCD.pdf), [MLD](diagrammes/MLD.pdf), [séquence](diagrammes/sequence.pdf), [réseau](diagrammes/reseau.png)
- `client/` : les questions et le compte rendu de l'entretien
- `comptes-rendus/` : un dossier par jour, un fichier par personne

La doc du serveur Windows et le code du site ne sont pas encore dans le dépôt.

## Comment on travaille

1. On travaille sur la branche de son sujet (`Linux`, `Switch`, `Windows-serveur`...).
2. Quand c'est prêt, on fait une pull request vers `main`.
3. Un autre membre relit avant de fusionner.

Ne jamais mettre sur GitHub : mots de passe, clés privées (`.key`), fichiers `.csv` avec des données personnelles.

## Utilisation de l'IA

Nous nous sommes aidés d'une IA (Claude) pour ranger le dépôt, rédiger une partie de la documentation et résoudre certains problèmes techniques.
