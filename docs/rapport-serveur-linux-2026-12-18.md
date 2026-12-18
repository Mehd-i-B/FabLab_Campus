# Rapport : serveur Linux et base de données

Projet FabLab Campus, groupe 7, BAC2 2026-2027
Responsable : Mehdi Boitel
État au vendredi 18 décembre 2026

Réalisé avec l'aide de Claude pour les scripts, les corrections et la rédaction.

## 1. Résumé

Une machine virtuelle AlmaLinux héberge l'intranet, l'extranet, la base de données et les fichiers déposés par les équipes.

| Élément | État |
|---|---|
| Intranet `https://intranet.projet.lan` | En service, employés reconnus par l'Active Directory |
| Extranet `https://extranet.projet.lan` | En service depuis le 18 décembre |
| Base `fablab` | En service, 18 tables |
| Sauvegardes | 4 fois par jour, restauration de la base testée |
| Copie des sauvegardes hors du serveur | Pas encore faite |

## 2. Ce qui a changé le 18 décembre

- L'extranet remplace l'ancienne page de test.
- La racine web de l'extranet est passée de `/var/www/extranet` à `/var/www/extranet/public`. Le dossier `config/` n'est donc plus accessible par une adresse.
- La base contient deux tables de plus, `demande_compte` et `tentative_connexion`, et une colonne `compte.mot_de_passe`. Aucune donnée n'a été effacée.
- Le compte `extranet_app` a un nouveau mot de passe, créé au hasard sur le serveur, et des droits adaptés au code.
- L'intranet a une page « Comptes », la même présentation que l'extranet et un bouton vers l'extranet.
- L'installation se fait avec un seul script, qui sauvegarde avant de modifier et teste à la fin.

Résultat des tests du script sur le serveur :

| Test | Attendu | Obtenu |
|---|---|---|
| Page de connexion de l'extranet | 200 | 200 |
| Accueil de l'extranet sans connexion | 302 (renvoi vers la connexion) | 302 |
| `config.php` de l'extranet | 404 | 404 |
| Intranet sans identification | 401 | 401 |

## 3. Le serveur

| Élément | Valeur |
|---|---|
| Système | AlmaLinux 10, machine virtuelle Hyper-V |
| Adresse | `192.168.20.10/24`, passerelle `192.168.20.1` (VLAN 20) |
| Services | Apache, PHP 8.6 (PHP-FPM), MariaDB |
| Heure | Europe/Brussels, synchronisée sur le serveur Windows avec `chrony` |

Le serveur a deux profils réseau : `lan` pour le projet, `internet` seulement pour installer des paquets.

L'heure doit être exacte : Kerberos refuse une connexion si l'écart dépasse environ 5 minutes.

## 4. Les deux sites

| | Intranet | Extranet |
|---|---|---|
| Pour qui | Les employés | Les représentants des équipes |
| Réseaux acceptés | VLAN 20, VLAN 30, serveur Windows | Les mêmes, plus le VLAN 50 (visiteurs) |
| Connexion | Session Windows (Kerberos) | Identifiant et mot de passe du site |
| Racine web | `/var/www/intranet/public` | `/var/www/extranet/public` |

- Apache choisit le site selon le nom demandé, sur le même port 443.
- Le port 80 redirige vers HTTPS.
- Le certificat est auto-signé. Il contient les deux noms et l'adresse IP.
- Un visiteur qui ouvre l'intranet reçoit une erreur 403. Ce test a été fait depuis le VLAN 50.

Les deux sites utilisent la même base et le même dossier de fichiers. Un dépôt fait sur l'extranet est donc visible tout de suite sur l'intranet.

## 5. Sécurité

Le principe est la défense en profondeur : si une protection est contournée, la suivante tient encore.

| Protection | Mise en place | Contre quoi |
|---|---|---|
| Pare-feu | Une zone par VLAN, ports utiles seulement, refus enregistrés | Accès non autorisé |
| SSH | Connexion par clé, `root` interdit, ouvert au VLAN 20 seulement | Vol de mot de passe |
| fail2ban | Bannissement d'une heure après 3 échecs en 10 minutes | Essais en série |
| HTTPS | Tous les échanges sont chiffrés | Écoute du réseau |
| Kerberos | Apache vérifie la session Windows avec un keytab | Usurpation d'un employé |
| SELinux | Limite ce qu'Apache peut lire et écrire | Site compromis |
| MariaDB | Écoute sur `127.0.0.1`, un compte limité par site | Vol ou destruction des données |
| Fichiers déposés | Volume séparé en `noexec`, nom au hasard, hors de la racine web | Fichier malveillant |
| PHP | Version et erreurs cachées, cookies protégés | Fuite d'informations |

### Zones du pare-feu

| Zone | Source | Services |
|---|---|---|
| `admin` | VLAN 20 | ssh, http, https |
| `atelier` | VLAN 30 | http, https |
| `winserver` | `192.168.10.10` | https |
| `visiteurs` | VLAN 50 | https |
| `public` (par défaut) | Le reste | Aucun |

### Protections propres à l'extranet

- Les mots de passe sont enregistrés sous forme d'empreinte, jamais en clair.
- Un compte est bloqué 15 minutes après 5 mots de passe faux.
- La session se ferme après 30 minutes sans activité.
- Une demande de compte n'ouvre aucun accès tant que le responsable de l'Atelier ne l'a pas acceptée.

## 6. Base de données

| Compte technique | Droits |
|---|---|
| `intranet` | Lire, ajouter et modifier dans `fablab` |
| `extranet_app` | Lire les tables utiles, ajouter des dépôts et des demandes de compte, modifier quelques colonnes |

`extranet_app` ne peut pas :

- lire la table `employe` ni les notes internes ;
- valider ou refuser un dépôt ;
- créer un compte ;
- supprimer des données.

MariaDB limite les droits par table et par colonne, pas par ligne. C'est donc le code PHP qui garantit qu'une équipe ne voit que ses dépôts.

Les mots de passe de la base sont seulement dans les fichiers `config.php` du serveur, lisibles par `root` et Apache. Ils ne sont pas sur GitHub.

## 7. Fichiers déposés

- Dossier : `/var/www/uploads/depots`, sur un volume LVM séparé de 5 Go.
- Formats : STL, OBJ, 3MF, DWG et DXF, 30 Mo maximum.
- Un fichier se télécharge seulement par le site, qui vérifie les droits.

## 8. Sauvegardes

| Élément | Valeur |
|---|---|
| Contenu | Base, fichiers déposés, configurations |
| Heures | 2 h, 8 h, 12 h et 16 h |
| Emplacement | `/root/backups`, accessible à `root` seulement |
| Conservation | 7 jours |
| Test | Base restaurée dans `fablab_test` le 17 décembre : 35 employés retrouvés |

Une sauvegarde manquée est rattrapée au démarrage du serveur.

## 9. Problèmes rencontrés

| Problème | Cause | Solution |
|---|---|---|
| SSH coupé | Une zone du pare-feu n'autorisait pas `ssh` | Réparé depuis la console Hyper-V |
| Volume `uploads` non monté | Espaces dans les options de `fstab` | Ligne corrigée |
| Règle SELinux sans effet | Il manquait le `/` au début du chemin | Règle recréée |
| Sauvegarde incomplète | `tar` n'était pas installé | Paquet installé |
| Horloge en retard de 18 minutes | Pas de synchronisation | `chrony` relié au serveur Windows |
| Clé du keytab exposée | Elle a été copiée dans une conversation | Mot de passe changé et keytab régénéré |
| Connexion impossible sur l'extranet | La table `compte` était vide sur le serveur | Premier compte représentant créé |

## 10. Limites et suite

| À faire | Pourquoi |
|---|---|
| Copier les sauvegardes sur une autre machine | Si la VM est perdue, elles le sont aussi |
| Tester la restauration des fichiers et des configurations | Seule la base a été testée |
| Entrée des employés sur l'extranet sans mot de passe | Version préparée, installation à confirmer |
| Règles de mot de passe du client sur l'extranet | 20 caractères demandés, 12 aujourd'hui, pas de changement tous les 60 jours ni de réinitialisation |
| Bloquer les comptes de démonstration | Leur mot de passe est connu |
| Mises à jour automatiques | Elles ne sont pas configurées |
| Certificat d'une autorité interne | Le certificat auto-signé doit être installé sur chaque PC |

## 11. Contrôle du serveur

Commandes à lancer en `root` pour vérifier l'état actuel :

```bash
systemctl is-active httpd php86-php-fpm mariadb firewalld fail2ban chronyd
getenforce
firewall-cmd --get-active-zones
fail2ban-client status sshd
ss -tlnp | grep -E "httpd|mariadbd|sshd"
findmnt /var/www/uploads
systemctl list-timers backup-fablab.timer --no-pager
ls -lht /root/backups | head
mysql -N -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='fablab'"
mysql -e "SHOW GRANTS FOR 'intranet'@'localhost'; SHOW GRANTS FOR 'extranet_app'@'localhost'"
curl -skI --resolve extranet.projet.lan:443:192.168.20.10 https://extranet.projet.lan/config/config.php | head -1
```

Résultats attendus :

- tous les services répondent `active` et `getenforce` répond `Enforcing` ;
- MariaDB écoute sur `127.0.0.1` ;
- le volume `uploads` est monté avec `noexec` ;
- les droits du compte `intranet` ne contiennent pas `DELETE` ;
- la dernière commande répond `404`.
