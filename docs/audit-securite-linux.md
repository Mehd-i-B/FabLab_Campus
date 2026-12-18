# Audit de sécurité : serveur Linux et intranet FabLab Campus

Groupe 7, projet interdisciplinaire BAC2 2026-2027.
Périmètre : VM AlmaLinux `192.168.20.10` (Apache, PHP, MariaDB, SSH, pare-feu, sauvegardes, authentification Kerberos) et le code PHP de l'intranet (version 2).
Auteur : Mehdi Boitel (serveur Linux et base de données). Version du 18 décembre 2026.

**Lecture des statuts**
- **Vérifié** : constaté par une commande, un journal ou un test pendant le projet (date indiquée).
- **Revu dans le code** : constaté en lisant le code source, pas encore démontré par un test sur le site.
- **À vérifier** : à contrôler avant le rendu du 4 janvier (commande indiquée en section 6).
- **Proposé** : mesure non appliquée.

## 1. Résumé

| Domaine | État |
|---|---|
| Accès d'administration (SSH, pare-feu, fail2ban) | en place, SSH et pare-feu vérifiés |
| Séparation des réseaux (VLAN 50 / personnel) | vérifiée par test réel |
| Identification des employés (Kerberos / AD) | en place et vérifiée dans les journaux |
| Base de données | fermée au réseau, droits minimaux vérifiés |
| Protections de l'application (CSRF, XSS, SQL, sessions, fichiers) | présentes dans le code, à démontrer par des tests |
| Sauvegardes | en place, restauration de la base testée |
| Points ouverts principaux | GPO des postes, copie des sauvegardes hors VM, extranet non codé, accès Internet des visiteurs |

## 2. Mesures en place et résultats des contrôles

### 2.1 Système et réseau

| # | Mesure | Contrôle effectué | Statut |
|---|---|---|---|
| 1 | SSH par clé uniquement, `root` interdit | connexion `root` et mot de passe refusés | Vérifié 16/12 |
| 2 | fail2ban sur `sshd` (3 essais, 1 h, nftables), poste d'administration exclu | service actif, `jail.local` en place | En place (état du jail à relever) |
| 3 | Pare-feu par VLAN, zone `public` vide, aucun port 8443 | `firewall-cmd --list-all-zones` : admin (ssh, http, https), atelier (http, https), winserver (https), visiteurs (https) | Vérifié 17/12 |
| 4 | Séparation intranet / extranet pour le VLAN 50 | test depuis un PC du VLAN 50 : extranet affiché, intranet refusé (403) | Vérifié 17/12 |
| 5 | HTTPS partout, HTTP redirigé, certificat avec SAN (2 noms + IP) | redirection `http://` vérifiée avec `curl -I` | Vérifié 17/12 |
| 6 | Sites par défaut d'AlmaLinux supprimés (`welcome.conf`, hôte SSL par défaut) | `httpd -S` : seuls intranet et extranet | Vérifié 17/12 |
| 7 | Heure synchronisée sur le serveur Windows (NTP) | `chronyc sources` : `192.168.10.10` en `^*` ; l'horloge avait 18 min de retard et a été corrigée | Vérifié 17/12 |
| 8 | Services actifs | `systemctl is-active httpd php86-php-fpm mariadb` : trois fois `active` | Vérifié 17/12 |
| 9 | Volume des dépôts `uploads` : `nodev,nosuid,noexec`, dossier 750 `apache:apache`, contexte SELinux `httpd_sys_rw_content_t` | `ls -dZ`, `ls -ld` | Vérifié 17/12 |
| 10 | SELinux : PHP autorisé à joindre la base | `getsebool httpd_can_network_connect_db` : `on` | Vérifié 17/12 |
| 11 | SELinux en mode contraignant (`Enforcing`) | `getenforce` non relevé | À vérifier |

### 2.2 Base de données

| # | Mesure | Contrôle effectué | Statut |
|---|---|---|---|
| 12 | MariaDB écoute sur `127.0.0.1` uniquement | `ss -tlnp` : `127.0.0.1:3306` | Vérifié 17/12 |
| 13 | Compte `intranet` : `SELECT, INSERT, UPDATE` seulement, pas de `DELETE` | `SHOW GRANTS FOR 'intranet'@'localhost'` | Vérifié 17/12 |
| 14 | Mot de passe du compte `intranet` renouvelé (choisi à l'exécution du script, écrit seulement dans `config.php`) | script de déploiement exécuté | Vérifié 17/12 |
| 15 | Compte `extranet_app` limité par table et par colonne | connexion et `SHOW TABLES` réussis | Partiel : le refus d'accès aux tables interdites n'a pas été testé ; le mot de passe de ce compte n'a pas été renouvelé à ma connaissance |
| 16 | L'application écrit en base avec le compte limité | création d'une équipe (`POST` → 302) sous `lbertrand` | Vérifié 17/12 |

### 2.3 Identification (Kerberos / Active Directory)

| # | Mesure | Contrôle effectué | Statut |
|---|---|---|---|
| 17 | SSO Kerberos : compte de service `svc-intranet`, nom `HTTP/intranet.projet.lan`, keytab (640 `root:apache`) | `kinit` avec le keytab accepté par l'AD (« OK ») | Vérifié 17/12 |
| 18 | Identité transmise à l'application | journal d'accès : défi `401`, puis `200` avec `lbertrand@PROJET.LAN` sur chaque page | Vérifié 17/12 |
| 19 | Rotation de la clé du keytab après son exposition | `KVNO` 2 → 4, ancien fichier remplacé | Vérifié 17/12 |
| 20 | Contrôle côté serveur du rôle « Responsable de l'Atelier » pour valider ou refuser | fonction `exigerDecideur()` appelée avant chaque décision | Revu dans le code |
| 21 | `debug = false`, `identifiant_test = null`, `config.php` en 640 `root:apache`, compte `intranet` (pas `root`) | lecture de `config.php` après la mise à jour du 17/12 | Vérifié 17/12 |

### 2.4 Protections de l'application (revue du code, version 2)

| # | Risque | Protection constatée dans le code | Statut |
|---|---|---|---|
| 22 | CSRF | Jeton de 32 octets aléatoires par session, champ caché dans chaque formulaire, vérification `hash_equals` avant tout traitement POST (création, modification, décision) | Revu dans le code |
| 23 | XSS | Affichage échappé par `htmlspecialchars` (ENT_QUOTES, UTF-8) via une fonction commune ; en-têtes `Content-Security-Policy: default-src 'self'; frame-ancestors 'none'` et `X-Content-Type-Options: nosniff` | Revu dans le code (variables `$message` et `$titre` du gabarit à reconfirmer) |
| 24 | Injection SQL | Requêtes préparées PDO (`EMULATE_PREPARES` désactivé) ; les `query()` restants sont des requêtes fixes sans donnée utilisateur | Revu dans le code |
| 25 | Vol et fixation de session | Mode strict, cookie seulement, `HttpOnly`, `Secure` en HTTPS, `SameSite=Strict`, cookie de session limité à la fermeture du navigateur | Revu dans le code |
| 26 | Clickjacking | `X-Frame-Options: DENY` | Revu dans le code |
| 27 | Dépôt de fichiers | Formats en liste blanche (STL, OBJ, 3MF, DWG, DXF), 30 Mo maximum, contrôle de signature (3MF, DWG), `is_uploaded_file`, nom aléatoire, stockage hors de la racine web, droits 640 | Revu dans le code |
| 28 | Téléchargement | Identifiant numérique contrôlé, nom vérifié par expression régulière, envoi en pièce jointe, pas de cache | Revu dans le code |
| 29 | Fuite d'informations | Détail des erreurs dans le journal, message neutre à l'écran | Revu dans le code |

### 2.5 Sauvegardes et journalisation

| # | Mesure | Contrôle effectué | Statut |
|---|---|---|---|
| 30 | Sauvegarde de la base, des documents et des configurations, 4 fois par jour (timer systemd), archives 600 dans un dossier 700, conservation 7 jours | timer actif, sauvegarde manuelle produite | Vérifié 17/12 |
| 31 | Restauration de la base dans `fablab_test` | 35 employés retrouvés | Vérifié 17/12 |
| 32 | Sauvegarde du site avant chaque mise à jour du code | `site_avant_maj_*.tar.gz` créé le 17/12 à 14 h 49 | Vérifié 17/12 |
| 33 | Journaux : Apache par site (avec l'identifiant), pare-feu (`unicast`), SSH, fail2ban, sauvegardes, journal système persistant | consultation du journal d'accès le 17/12 | Vérifié 17/12 (pare-feu repassé à `unicast` le 17/12) |

## 3. Incidents de sécurité rencontrés

| Date | Incident | Gravité | Traitement | Statut |
|---|---|---|---|---|
| 17/12 | **La clé du keytab** (clé secrète du service Kerberos) a été affichée par `ktpass` et collée dans une conversation de travail | Élevée | Réinitialisation du mot de passe de `svc-intranet`, régénération du keytab (`KVNO` 2 → 4), contrôle par `kinit`. L'ancienne clé n'est plus acceptée. | Clos |
| 16–17/12 | Premiers mots de passe de test de la base saisis dans une conversation | Moyenne | Mot de passe de `intranet` renouvelé le 17/12. Celui de `extranet_app` reste à renouveler. | Partiellement clos |
| 17/12 | Compte `svc-intranet` créé **désactivé** (mot de passe refusé par la politique du domaine), ce qui bloquait l'authentification | Faible | Compte activé, mot de passe conforme | Clos |
| 17/12 | Horloge de la VM en retard de 18 minutes (pas de serveur de temps sur le réseau du projet) : risque pour Kerberos et pour les horodatages des journaux | Moyenne | Source de temps `192.168.10.10` ajoutée à `chrony` | Clos |
| 16/12 | Pare-feu : zones sans service, accès SSH perdu | Faible | Réparé depuis la console Hyper-V | Clos |
| 17/12 | Archive de test fournie avec un `config.php` utilisant le compte `root` sans mot de passe | Élevée si déployée | Non utilisée : le script de déploiement génère son propre `config.php` avec le compte limité | Clos |

## 4. Risques restants

| # | Risque | Gravité | Description | Mesure proposée |
|---|---|---|---|---|
| R1 | GPO des postes non appliquée | Moyenne | La GPO de l'intranet (zone Intranet local, ouverture automatique) n'est pas liée : sur les postes, le navigateur peut demander un mot de passe | Lier la GPO au domaine ou à l'OU des utilisateurs, `gpupdate /force`, contrôle par `gpresult /r /scope user` |
| R2 | Solution de secours par mot de passe (`GssapiBasicAuth On`) | Faible | Sans ticket, le mot de passe Windows est saisi dans le navigateur et transmis en HTTPS à Apache | Désactiver la solution de secours une fois la GPO déployée sur tous les postes |
| R3 | Fichier `/etc/httpd/.htpasswd` laissé sur la VM | Moyenne | Il contient des empreintes de mots de passe provisoires, désormais inutilisées | `rm /etc/httpd/.htpasswd` |
| R4 | Fichiers de travail dans `/tmp` | Faible | `intranet.zip` et `maj.zip` contiennent l'ancien `config.php` (compte `root` sans mot de passe) | Supprimer ces archives : `rm -f /tmp/*.zip /tmp/*.sh` |
| R5 | Archives de sauvegarde sensibles | Moyenne | `config_*.tar.gz` contient la clé privée du certificat ; `site_avant_maj_*.tar.gz` contient `config.php` avec le mot de passe de la base | Droits 600 dans un dossier 700 (en place) ; chiffrement `gpg` avant toute copie hors de la VM |
| R6 | Sauvegardes uniquement sur la VM | Moyenne | La perte de la VM entraîne la perte des sauvegardes | Copie planifiée vers le poste d'administration ou le Windows Server |
| R7 | Filtrage par équipe de l'extranet | Élevée si absent | MariaDB filtre par table et colonne, pas par ligne : un client pourrait voir les demandes d'une autre équipe si le filtre manque dans le code | Filtre `WHERE id_equipe = ?` avec l'équipe lue en session, téléchargements par script ; l'extranet n'est pas encore codé |
| R8 | Certificat auto-signé | Moyenne | Chaque poste doit l'approuver (GPO) ; la régénération casse la confiance | Garder le certificat, le déployer par GPO séparée ; à terme, une autorité interne (AD CS) |
| R9 | Authentification sans session côté serveur | Faible | Chaque requête est défiée (`401`) puis acceptée ; un envoi de gros fichier peut être renvoyé deux fois | Activer les sessions de `mod_auth_gssapi` si un envoi échoue |
| R10 | Pas de limitation du nombre de requêtes, pas de HSTS, pas de journal d'audit des actions en base, pas de double authentification | Faible | Mesures de défense supplémentaires non réalisées | Proposées dans une version suivante |
| R11 | Mises à jour de sécurité manuelles | Moyenne | La VM n'a Internet que sur le Default Switch | `dnf-automatic` ou mise à jour hebdomadaire planifiée |
| R12 | Visiteurs (VLAN 50) sans accès Internet et routage du commutateur non réalisé | Moyenne | Dépend du réseau (Morad) | Côté Linux : seul le 443 est ouvert aux visiteurs et l'intranet leur est refusé |
| R13 | Mot de passe de `extranet_app` | Moyenne | Mot de passe de test d'origine, renouvellement non confirmé | `ALTER USER 'extranet_app'@'localhost' IDENTIFIED BY '…'` avec une valeur générée par `openssl rand -base64 18` |
| R14 | Données de test dans la base | Faible | Une équipe de test créée le 17/12 | Réimporter `donnees_demo.sql` avant la démonstration |

## 5. Récapitulatif par principe de sécurité

| Principe | Application |
|---|---|
| Moindre privilège | Comptes de base limités, pas de `DELETE` pour l'intranet, extranet limité par colonne, `root` interdit en SSH |
| Défense en profondeur | Pare-feu, `Require ip`, authentification, rôle vérifié côté serveur, SELinux, `noexec` |
| Réduction de la surface | Zone `public` vide, base en local, sites par défaut supprimés, seul `public/` servi |
| Secrets protégés | Mots de passe hors dépôt, clés en 600/640, rotation du keytab, `.gitignore` |
| Traçabilité | Identifiant de l'utilisateur dans les journaux, heure synchronisée |
| Reprise après incident | Sauvegardes 4 fois par jour, restauration testée, paquet de déploiement reproductible |

## 6. Contrôles restant à faire avant le 4 janvier

| Contrôle | Commande ou méthode | Résultat attendu |
|---|---|---|
| SELinux actif | `getenforce` | `Enforcing` |
| Réglages SSH effectifs | `sshd -T \| grep -Ei "permitrootlogin\|passwordauthentication"` | `no` et `no` |
| fail2ban | `fail2ban-client status sshd` | jail actif |
| Extranet limité | connexion `extranet_app` puis `SELECT * FROM employe;` | `ERROR 1142` (refusé) |
| Mot de passe de l'extranet renouvelé | `ALTER USER`, puis connexion | nouveau mot de passe seul accepté |
| Fichier de config hors du web | `curl -k https://intranet.projet.lan/config/config.php` | 404 ou 403, jamais le contenu |
| Pas de fuite de version | `curl -skI https://intranet.projet.lan \| grep -i "server\|x-powered"` | pas de version précise de PHP |
| CSRF | envoi d'un formulaire sans jeton (`curl -X POST`) | 403 |
| XSS | saisie de `<script>alert(1)</script>` dans un nom d'équipe | texte affiché tel quel, rien exécuté |
| Fichier refusé | dépôt d'un `.php` renommé en `.stl` ou d'un faux 3MF | message de refus |
| Droits de décision | connexion en `jdumont` (membre) puis tentative de décision | 403 |
| Ports ouverts | `ss -tlnp` | 22, 80, 443 ; 3306 sur `127.0.0.1` |
| Restauration des documents | décompresser `uploads_*.tar.gz` dans un dossier de test | fichiers lisibles |
| Nettoyage | `ls /etc/httpd/.htpasswd /tmp/*.zip` | absents |
| Journal du pare-feu | `firewall-cmd --get-log-denied` | `unicast` |
| GPO | `gpresult /r /scope user` sur un PC client | GPO de l'intranet dans la liste |

## 7. Conclusion

Le socle du serveur est solide et la plupart des mesures ont été **observées** : accès d'administration, séparation des VLAN, base fermée au réseau, droits minimaux, identification des employés par l'AD, sauvegardes restaurables. L'incident de la clé du keytab a été traité par une rotation contrôlée. Les protections de l'application (CSRF, XSS, SQL, sessions, fichiers) sont présentes dans le code, mais n'ont pas encore été démontrées par des tests : la section 6 les prévoit. Les risques principaux qui restent sont organisationnels (GPO des postes, copie des sauvegardes hors VM, extranet non codé, accès des visiteurs à Internet) et seront suivis jusqu'au rapport du 4 janvier.
