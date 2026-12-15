# Base de données

## Création sur le serveur

```sql
CREATE DATABASE fablab CHARACTER SET utf8mb4;
CREATE USER 'fablab_app'@'localhost' IDENTIFIED BY 'MotDePasseAChanger';
GRANT SELECT, INSERT, UPDATE, DELETE ON fablab.* TO 'fablab_app'@'localhost';
```

Le site se connecte avec cet utilisateur limité, jamais avec `root` :

```php
$pdo = new PDO("mysql:host=localhost;dbname=fablab;charset=utf8mb4", "fablab_app", "MotDePasseAChanger");
```

## Structure

La base `fablab` a été construite sous MySQL (XAMPP et phpMyAdmin). Les tables de référence (filament, imprimante, matériel, personnel) sont remplies à partir de fichiers CSV. Le script de création contient notamment les tables `DEMANDE`, `TRAVAIL`, `COMPATIBLE` et `MATIERE` (PLA, PETG, TPU). Il s'exécute correctement après correction des clés étrangères.

Schémas : [MCD](../diagrammes/MCD.pdf) et [MLD](../diagrammes/MLD.pdf).

## Import et mise à jour depuis un CSV

Le CSV utilise le séparateur `;`. Chaque ligne a un identifiant unique (clé primaire) : une ligne existante est mise à jour, une nouvelle est ajoutée.

```sql
CREATE TEMPORARY TABLE import_tmp LIKE employes;

LOAD DATA LOCAL INFILE 'employes.csv' INTO TABLE import_tmp
  CHARACTER SET utf8mb4
  FIELDS TERMINATED BY ';' LINES TERMINATED BY '\r\n' IGNORE 1 LINES;

INSERT INTO employes SELECT * FROM import_tmp
  ON DUPLICATE KEY UPDATE prenom = VALUES(prenom), nom = VALUES(nom),
    code_departement = VALUES(code_departement), departement = VALUES(departement),
    fonction = VALUES(fonction), identifiant_suggere = VALUES(identifiant_suggere);
```

```bash
sudo mysql --local-infile=1 fablab < import.sql
```

Une ligne supprimée du CSV n'est pas supprimée de la base. Faire une sauvegarde avant : `mysqldump fablab > sauvegarde.sql`.

## Problèmes rencontrés

| Symptôme | Cause | Solution |
|---|---|---|
| CSV entier dans une seule colonne | Mauvais séparateur | Choisir `;` à l'import |
| Erreur à la création des tables | Clés étrangères vers des tables pas encore créées | Créer les tables dans le bon ordre, corriger les clés |

## À faire

- [ ] Relier le site PHP à la base de données
- [ ] Sauvegarde régulière (`mysqldump`) et test de restauration
- [ ] Ajouter le script de création des tables dans le dépôt
