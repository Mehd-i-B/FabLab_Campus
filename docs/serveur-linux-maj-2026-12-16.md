# Journal de bord : serveur Linux et base de données

Projet interdisciplinaire BAC2 2026-2027, **FabLab Campus** (groupe 7).
Responsable de cette partie : Mehdi Boitel (serveur Linux et base de données).

_Environnement : AlmaLinux 10.2 en VM Hyper-V_
_Stack : Apache 2.4 (`httpd`), PHP 8.6 (Remi, PHP-FPM), MariaDB, firewalld, SELinux, fail2ban, LVM/XFS_

> **Ne jamais déposer sur GitHub** : mots de passe, clés privées (`.key`, `id_ed25519`), exports de la base avec des données réelles, fichiers `.csv` de personnel, `config.php`.
> Dans ce document, les mots de passe sont remplacés par `MOT_DE_PASSE_...`.

## Table des matières

1. [Vue d'ensemble](#1-vue-densemble)
2. [Réseau de la VM](#2-réseau-de-la-vm)
3. [Installation d'Apache et de MariaDB](#3-installation-dapache-et-de-mariadb)
4. [HTTPS (certificat auto-signé)](#4-https-certificat-auto-signé)
5. [Deux sites : intranet et extranet](#5-deux-sites--intranet-et-extranet)
6. [Accès par VLAN](#6-accès-par-vlan)
7. [Pare-feu (firewalld)](#7-pare-feu-firewalld)
8. [SSH sécurisé](#8-ssh-sécurisé)
9. [Fail2ban](#9-fail2ban)
10. [Stockage : LVM et XFS](#10-stockage--lvm-et-xfs)
11. [PHP 8.6 (dépôt Remi)](#11-php-86-dépôt-remi)
12. [Base de données](#12-base-de-données)
13. [Problèmes rencontrés](#13-problèmes-rencontrés)
14. [État et reste à faire](#14-état-et-reste-à-faire)

---

## 1. Vue d'ensemble

| Élément | Détail |
|---|---|
| Système | AlmaLinux 10.2, VM Hyper-V |
| VLAN du serveur | 20 `SERVEURS-LINUX`, `192.168.20.0/24` |
| IP de la VM | `192.168.20.10/24`, passerelle `192.168.20.1` (le switch) |
| Intranet | `https://192.168.20.10` (`/var/www/intranet`) |
| Extranet | `https://192.168.20.10:8443` (`/var/www/extranet`) |
| Fichiers déposés | volume LVM monté sur `/var/www/uploads` |
| Administration | SSH par clé, utilisateur `admin1`, `root` interdit |

Plan d'adressage du projet (switch Alcatel OS6450) :

| VLAN | Nom | Réseau | Rôle |
|---|---|---|---|
| 10 | SERVEURS-WIN | 192.168.10.0/24 | Windows Server |
| 20 | SERVEURS-LINUX | 192.168.20.0/24 | cette VM |
| 30 | POSTES-ATELIER | 192.168.30.0/24 | personnel (intranet) |
| 40 | EQUIPEMENTS | 192.168.40.0/24 | imprimantes, équipements |
| 50 | VISITEURS | 192.168.50.0/24 | clients (extranet) |
| 99 | MGMT | 192.168.99.0/24 | administration |

---

## 2. Réseau de la VM

### 2.1 Commutateur Hyper-V

La VM est reliée au réseau du projet par un commutateur virtuel **externe** nommé `projet`, associé à l'adaptateur USB Ethernet (ASIX). Le **Default Switch** sert temporairement pour accéder à Internet (installations avec `dnf`).

### 2.2 IP fixe (profil `lan`)

Sans DHCP sur ce réseau, la VM n'obtient aucune IPv4. On crée un profil `nmcli` enregistré :

```bash
nmcli con add type ethernet ifname eth0 con-name lan \
  ipv4.method manual ipv4.addresses 192.168.20.10/24 \
  ipv4.gateway 192.168.20.1 connection.autoconnect-priority 10
nmcli con up lan
ip a show eth0
ip route
```

Résultat attendu : `inet 192.168.20.10/24` et `default via 192.168.20.1`.

### 2.3 Internet pour les installations (profil `internet`)

```bash
nmcli con add type ethernet ifname eth0 con-name internet ipv4.method auto
nmcli con up internet     # VM sur le Default Switch
nmcli con up lan          # retour sur le réseau du projet
```

| Commutateur Hyper-V | Profil | Usage |
|---|---|---|
| `projet` | `lan` | réseau du projet, SSH, sites |
| Default Switch | `internet` | installation et mises à jour |

### 2.4 Poste d'administration Windows

La carte `vEthernet (projet)` reçoit `192.168.20.51/24`, sans passerelle.

---

## 3. Installation d'Apache et de MariaDB

```bash
sudo dnf install -y httpd mod_ssl openssl mariadb-server policycoreutils-python-utils
sudo systemctl enable --now httpd mariadb
sudo mariadb-secure-installation
```

PHP est installé plus loin, depuis le dépôt Remi (section 11).

---

## 4. HTTPS (certificat auto-signé)

Réseau privé : Let's Encrypt est impossible (il faut un nom de domaine public). Le certificat auto-signé contient l'adresse IP :

```bash
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/pki/tls/private/fablab.key \
  -out /etc/pki/tls/certs/fablab.crt \
  -subj "/CN=fablab.local" \
  -addext "subjectAltName=IP:192.168.20.10,DNS:fablab.local"
sudo chmod 600 /etc/pki/tls/private/fablab.key
sudo restorecon -Rv /etc/pki/tls
```

Le navigateur affiche « Not secure » : la connexion est chiffrée, mais aucune autorité reconnue n'a signé le certificat. Pour supprimer l'avertissement sur un poste, importer `fablab.crt` dans ses autorités approuvées.

---

## 5. Deux sites : intranet et extranet

Un seul Apache sert deux sites, distingués par le **port** (aucun DNS nécessaire).

```bash
sudo mkdir -p /var/www/intranet /var/www/extranet
sudo chown -R apache:apache /var/www/intranet /var/www/extranet
sudo restorecon -Rv /var/www
```

`/etc/httpd/conf.d/00-intranet.conf` :

```apache
<VirtualHost *:80>
    Redirect permanent / https://192.168.20.10/
</VirtualHost>

<VirtualHost *:443>
    DocumentRoot /var/www/intranet
    SSLEngine on
    SSLCertificateFile /etc/pki/tls/certs/fablab.crt
    SSLCertificateKeyFile /etc/pki/tls/private/fablab.key
    <Directory /var/www/intranet>
        AllowOverride None
        # Voir section 6 : accès limité par VLAN
        Require ip 192.168.20.0/24 192.168.30.0/24 192.168.10.10
    </Directory>
    ErrorLog /var/log/httpd/intranet_error.log
    CustomLog /var/log/httpd/intranet_access.log combined
</VirtualHost>
```

`/etc/httpd/conf.d/01-extranet.conf` :

```apache
Listen 8443 https

<VirtualHost *:8443>
    DocumentRoot /var/www/extranet
    SSLEngine on
    SSLCertificateFile /etc/pki/tls/certs/fablab.crt
    SSLCertificateKeyFile /etc/pki/tls/private/fablab.key
    <Directory /var/www/extranet>
        AllowOverride None
        # Voir section 6 : le VLAN 50 (visiteurs) est autorisé ici
        Require ip 192.168.20.0/24 192.168.30.0/24 192.168.50.0/24 192.168.10.10
    </Directory>
    ErrorLog /var/log/httpd/extranet_error.log
    CustomLog /var/log/httpd/extranet_access.log combined
</VirtualHost>
```

Le port 8443 doit être déclaré dans **SELinux** :

```bash
sudo semanage port -a -t http_port_t -p tcp 8443
```

Vérification :

```bash
sudo httpd -t                      # Syntax OK
sudo systemctl restart httpd
sudo httpd -S                      # liste les VirtualHost (apachectl -S n'est pas supporté)
curl -kI https://192.168.20.10
curl -kI https://192.168.20.10:8443
```

> L'extranet répond en **HTTPS** : `http://…:8443` donne l'erreur « plain HTTP request sent to an SSL-enabled server port ».
> Sur AlmaLinux, `index.php` passe avant `index.html` : un ancien `index.php` masque le vrai site.

---

## 6. Accès par VLAN

| Qui | VLAN | Intranet (443) | Extranet (8443) |
|---|---|---|---|
| Personnel de l'atelier | 30 | oui | oui |
| Serveurs Linux et poste d'admin | 20 | oui | oui |
| Windows Server | 10 (`192.168.10.10`) | oui | oui |
| Visiteurs / clients | 50 | **non** | oui |

Le contrôle est fait à **deux niveaux** :
1. **Apache** : `Require ip` (section 5) refuse toute autre adresse avec une erreur 403.
2. **firewalld** : une zone par VLAN, avec uniquement les ports utiles (section 7).

Un visiteur qui ouvre `https://192.168.20.10` est donc bloqué par le pare-feu avant même d'atteindre Apache.

---

## 7. Pare-feu (firewalld)

Principe : la zone `public` (l'interface `eth0`) est **vide**. Chaque réseau autorisé a sa propre zone, associée à son **adresse source**. Une zone source est prioritaire sur la zone de l'interface.

> `firewall-cmd` refuse `--add-service` et `--add-port` dans une **même** commande : toujours les séparer.
> Une zone avec une source mais sans service coupe l'accès (c'est ainsi que SSH a été bloqué une fois). Toujours **garder une deuxième session SSH ouverte** pendant les modifications.

Création des zones :

```bash
sudo firewall-cmd --permanent --new-zone=admin
sudo firewall-cmd --permanent --new-zone=atelier
sudo firewall-cmd --permanent --new-zone=winserver
sudo firewall-cmd --permanent --new-zone=visiteurs

# Sources
sudo firewall-cmd --permanent --zone=admin     --add-source=192.168.20.0/24
sudo firewall-cmd --permanent --zone=atelier   --add-source=192.168.30.0/24
sudo firewall-cmd --permanent --zone=winserver --add-source=192.168.10.10
sudo firewall-cmd --permanent --zone=visiteurs --add-source=192.168.50.0/24

# Services (une commande par service)
sudo firewall-cmd --permanent --zone=admin --add-service=ssh
sudo firewall-cmd --permanent --zone=admin --add-service=http
sudo firewall-cmd --permanent --zone=admin --add-service=https
sudo firewall-cmd --permanent --zone=atelier --add-service=http
sudo firewall-cmd --permanent --zone=atelier --add-service=https
sudo firewall-cmd --permanent --zone=winserver --add-service=https

# Port de l'extranet (une commande par zone)
sudo firewall-cmd --permanent --zone=admin     --add-port=8443/tcp
sudo firewall-cmd --permanent --zone=atelier   --add-port=8443/tcp
sudo firewall-cmd --permanent --zone=winserver --add-port=8443/tcp
sudo firewall-cmd --permanent --zone=visiteurs --add-port=8443/tcp
sudo firewall-cmd --reload
```

Nettoyage de la zone `public` (la zone par défaut doit rester vide) :

```bash
sudo firewall-cmd --permanent --zone=public --remove-service=ssh --remove-service=http --remove-service=https
sudo firewall-cmd --permanent --zone=public --remove-service=cockpit
sudo firewall-cmd --permanent --zone=public --remove-port=8443/tcp
sudo firewall-cmd --reload
```

Vérification :

```bash
sudo firewall-cmd --get-active-zones
sudo firewall-cmd --list-all-zones | grep -E "^[a-z]|services|ports|sources"
```

Résultat attendu :

| Zone | Source | Services | Ports |
|---|---|---|---|
| admin | 192.168.20.0/24 | ssh, http, https | 8443/tcp |
| atelier | 192.168.30.0/24 | http, https | 8443/tcp |
| winserver | 192.168.10.10 | https | 8443/tcp |
| visiteurs | 192.168.50.0/24 | (aucun) | 8443/tcp |
| public | (aucune) | (aucun) | (aucun) |

Journaliser les paquets refusés (diagnostic temporaire) :

```bash
sudo firewall-cmd --set-log-denied=all
sudo journalctl -k -f | grep -i "SRC=192.168.50"
sudo firewall-cmd --set-log-denied=off     # à remettre à la fin
```

---

## 8. SSH sécurisé

Objectif : connexion **par clé uniquement**, sans mot de passe, `root` interdit.

### 8.1 Clé sur le poste Windows (PowerShell)

```powershell
ssh-keygen -t ed25519
```

### 8.2 Installer la clé publique sur la VM

```powershell
scp $env:USERPROFILE\.ssh\id_ed25519.pub admin1@192.168.20.10:/tmp/
```

```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh
tr -d '\r' < /tmp/id_ed25519.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
restorecon -Rv ~/.ssh
rm /tmp/id_ed25519.pub
```

Test **avant** de désactiver le mot de passe, depuis une autre fenêtre : `ssh admin1@192.168.20.10` doit s'ouvrir sans mot de passe.

### 8.3 Durcissement

`/etc/ssh/sshd_config.d/00-hardening.conf` :

```
PasswordAuthentication no
PermitRootLogin no
```

```bash
sudo grep -ri "PermitRootLogin\|PasswordAuthentication" /etc/ssh/sshd_config /etc/ssh/sshd_config.d/
sudo sshd -t
sudo systemctl restart sshd
sudo sshd -T | grep -Ei "permitrootlogin|passwordauthentication|pubkeyauthentication"
```

> `sshd` garde la **première** valeur lue. Un fichier `01-…conf` avec `PermitRootLogin yes` doit être corrigé. Seuls les fichiers qui se terminent par `.conf` sont lus.

---

## 9. Fail2ban

Bannit automatiquement les adresses qui échouent plusieurs fois à se connecter en SSH.

```bash
sudo dnf install -y epel-release
sudo dnf install -y fail2ban
```

`/etc/fail2ban/jail.local` (à créer avec `sudo -i` ou `sudo tee`) :

```ini
[DEFAULT]
bantime  = 1h
findtime = 10m
maxretry = 3
ignoreip = 127.0.0.1/8 192.168.20.51
banaction = nftables
backend  = systemd

[sshd]
enabled = true
port    = ssh
```

```bash
sudo systemctl enable --now fail2ban
sudo fail2ban-client status sshd
```

Démonstration (bannir puis débannir une adresse de test) :

```bash
sudo fail2ban-client set sshd banip 192.168.20.99
sudo fail2ban-client status sshd
sudo fail2ban-client set sshd unbanip 192.168.20.99
```

---

## 10. Stockage : LVM et XFS

AlmaLinux utilise **LVM** et **XFS** par défaut. Un volume séparé pour les fichiers déposés évite qu'un dépôt volumineux remplisse `/` ou `/var`, et permet d'appliquer des options de sécurité propres.

```bash
lsblk
sudo vgs ; sudo lvs
```

Ajout d'une partition au groupe de volumes, agrandissement de `/var` et création du volume `uploads` :

```bash
sudo pvcreate /dev/sda4
sudo vgextend almalinux /dev/sda4
sudo lvextend -r -L +3G /dev/almalinux/var       # -r agrandit aussi le système de fichiers
sudo lvcreate -L 5G -n uploads almalinux
sudo mkfs.xfs /dev/almalinux/uploads
```

Montage permanent, **sans espace** dans les options :

```bash
sudo mkdir -p /var/www/uploads
echo '/dev/almalinux/uploads /var/www/uploads xfs defaults,nodev,nosuid,noexec,nofail 0 0' | sudo tee -a /etc/fstab
sudo systemctl daemon-reload
sudo mount -a
df -h /var/www/uploads
```

| Option | Effet |
|---|---|
| `nodev` | pas de fichiers de périphériques |
| `nosuid` | pas de bit setuid |
| `noexec` | aucun fichier déposé ne peut être exécuté |
| `nofail` | la VM démarre même si le volume est absent |

Droits et SELinux (Apache doit pouvoir écrire) :

```bash
sudo chown apache:apache /var/www/uploads
sudo semanage fcontext -a -t httpd_sys_rw_content_t '/var/www/uploads(/.*)?'
sudo restorecon -Rv /var/www/uploads
ls -dZ /var/www/uploads        # doit afficher httpd_sys_rw_content_t
```

> Le chemin de la règle `semanage` doit commencer par `/`. Une règle `var/www/uploads` (sans `/`) est inactive : la supprimer avec `semanage fcontext -d`.
> XFS peut être agrandi mais **pas réduit**.

---

## 11. PHP 8.6 (dépôt Remi)

Les dépôts AlmaLinux ne fournissent pas la dernière version de PHP. On utilise le dépôt **Remi**, qui installe PHP dans `/opt/remi/php86` avec le paquet `syspaths` pour que `php` fonctionne normalement.

```bash
sudo dnf install -y epel-release
sudo dnf install -y https://rpms.remirepo.net/enterprise/remi-release-10.rpm
dnf list available 'php8*-php-fpm'            # versions proposées
sudo dnf remove -y 'php*'                     # retire l'ancienne version
sudo dnf install -y php86 php86-php-fpm php86-php-mysqlnd php86-php-ldap \
  php86-php-mbstring php86-php-xml php86-syspaths
sudo systemctl enable --now php86-php-fpm
php -v
sudo systemctl restart httpd
```

> L'URL contient `enterprise` (pas `entreprise`) : une faute donne une erreur 404.
> `php86-php-ldap` permet la connexion des utilisateurs par l'annuaire Windows.

Durcissement : `/etc/opt/remi/php86/php.d/99-security.ini`

```ini
expose_php = Off
display_errors = Off
log_errors = On
session.cookie_httponly = 1
session.cookie_secure = 1
session.use_strict_mode = 1
```

Le paquet crée `/etc/httpd/conf.d/php86-php.conf`, qui relie Apache à PHP-FPM par le socket `/var/opt/remi/php86/run/php-fpm/www.sock`.

Test :

```bash
echo '<?php phpinfo();' | sudo tee /var/www/intranet/info.php
curl -k https://192.168.20.10/info.php | grep -i "PHP Version"
sudo rm /var/www/intranet/info.php          # à supprimer immédiatement
```

---

## 12. Base de données

### 12.1 Export depuis phpMyAdmin et import

La base `fablab` a été conçue sous MySQL (XAMPP et phpMyAdmin) : onglet *Exporter*, format SQL. Envoi vers la VM depuis PowerShell :

```powershell
scp fablab.sql admin1@192.168.20.10:/tmp/
```

Sur la VM :

```bash
sudo mv /tmp/fablab.sql /root/fablab.sql      # jamais dans un dossier servi par Apache
sudo mysql -e "CREATE DATABASE IF NOT EXISTS fablab CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
sudo mysql fablab < /root/fablab.sql
sudo mysql fablab -e "SHOW TABLES;"
```

### 12.2 Mise à jour avec une nouvelle version de la base

L'export phpMyAdmin ne contient pas `DROP TABLE` : une réimportation directe échoue (« table existe déjà »). On sauvegarde puis on recrée la base :

```bash
sudo mysqldump fablab > /root/fablab_ancien.sql          # sauvegarde
sudo mysql -e "DROP DATABASE fablab; CREATE DATABASE fablab CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
sudo mysql fablab < /root/fablab.sql
sudo mysql fablab -e "SHOW TABLES; SELECT COUNT(*) FROM employe;"
```

Résultat attendu : **16 tables** et **35 employés**. Les droits des utilisateurs sont conservés : ils sont enregistrés dans la base `mysql`, pas dans `fablab`.

Les 16 tables : `ajustement`, `compatible`, `compte`, `decision`, `demande`, `departement`, `employe`, `equipe`, `filament`, `imprimante`, `materiel`, `matiere`, `representant`, `represente`, `travail`, `version_fichier`.

> Sous Linux, les noms de tables **distinguent majuscules et minuscules**. Le code PHP doit les écrire comme dans `SHOW TABLES` (ici tout en minuscules).

### 12.3 Utilisateurs de la base de données

Ce sont des comptes **techniques**, utilisés par le code PHP (à ne pas confondre avec les personnes de la table `employe`). Un compte par site, avec le **minimum de droits** (jamais `root` dans le code) :

```sql
CREATE USER 'intranet'@'localhost'     IDENTIFIED BY 'MOT_DE_PASSE_INTRANET';
CREATE USER 'extranet_app'@'localhost' IDENTIFIED BY 'MOT_DE_PASSE_EXTRANET';

-- Intranet : lecture et écriture sur toute la base
GRANT SELECT, INSERT, UPDATE, DELETE ON fablab.* TO 'intranet'@'localhost';

-- Extranet : uniquement le dépôt de demandes
GRANT SELECT ON fablab.matiere TO 'extranet_app'@'localhost';
GRANT SELECT ON fablab.equipe TO 'extranet_app'@'localhost';
GRANT SELECT, INSERT ON fablab.demande TO 'extranet_app'@'localhost';
GRANT SELECT, INSERT ON fablab.version_fichier TO 'extranet_app'@'localhost';
FLUSH PRIVILEGES;
```

Vérification :

```sql
SHOW GRANTS FOR 'extranet_app'@'localhost';
SELECT User, Host FROM mysql.user;
```

```bash
mysql -u extranet_app -p fablab -e "SHOW TABLES;"
```

- Mots de passe générés avec `openssl rand -base64 18`, jamais écrits dans le dépôt.
- `@'localhost'` : ces comptes ne fonctionnent que depuis la VM.
- L'extranet, le site le plus exposé, n'a **aucun accès** à `employe`, `compte` ou `travail`.

Contrôler que MariaDB n'écoute qu'en local :

```bash
sudo ss -tlnp | grep 3306        # doit afficher 127.0.0.1:3306, pas 0.0.0.0:3306
```

Connexion PHP (le mot de passe vient d'un `config.php` hors dépôt, droits `root:apache` en `640`) :

```php
$pdo = new PDO("mysql:host=localhost;dbname=fablab;charset=utf8mb4", "extranet_app", $mdp);
```

### 12.4 Mise à jour des données depuis un CSV

Le CSV utilise le séparateur `;`. Une ligne existante est mise à jour, une nouvelle est ajoutée :

```sql
CREATE TEMPORARY TABLE import_tmp LIKE employe;
LOAD DATA LOCAL INFILE 'employes.csv' INTO TABLE import_tmp
  CHARACTER SET utf8mb4 FIELDS TERMINATED BY ';' LINES TERMINATED BY '\r\n' IGNORE 1 LINES
  (id_employe, prenom, nom, code_departement, @dept, fonction, identifiant_suggere);
INSERT INTO employe (id_employe, prenom, nom, fonction, identifiant_suggere, code_departement)
  SELECT id_employe, prenom, nom, fonction, identifiant_suggere, code_departement FROM import_tmp
  ON DUPLICATE KEY UPDATE prenom = VALUES(prenom), nom = VALUES(nom),
    fonction = VALUES(fonction), identifiant_suggere = VALUES(identifiant_suggere),
    code_departement = VALUES(code_departement);
```

(La colonne `@dept`, le nom du département, est ignorée : elle existe déjà dans la table `departement`.)

---

## 13. Problèmes rencontrés

| Symptôme | Cause | Solution |
|---|---|---|
| Aucune IPv4 sur `eth0` | Pas de DHCP sur le réseau | Profil `nmcli` avec IP fixe |
| `Network is unreachable` | Pas d'IP ou de passerelle | Recréer le profil `lan` ; `ip route` doit afficher la route par défaut |
| L'adresse disparaît | Aucun profil enregistré | `nmcli con add …` puis `nmcli con up lan` |
| Échec de création du commutateur externe | L'adaptateur ASIX est déjà utilisé par le commutateur `projet` | Réutiliser `projet` |
| SSH : `Connection timed out` | VM sur le Default Switch, ou IP Windows en `169.254.x.x` | VM sur `projet`, IP fixe sur la carte vEthernet |
| `openssl: command not found` | OpenSSL non installé | `dnf install openssl mod_ssl` (Internet requis) |
| « Not secure » malgré HTTPS | Certificat auto-signé non approuvé | Importer le `.crt` sur le poste |
| Le site affiche le message de test | `index.php` prioritaire sur `index.html` | Supprimer `index.php` |
| `scp` copie tout le profil Windows | `-r` ou `*` sur le mauvais dossier | Copier un seul fichier, sans `-r` ni `*` |
| `rm -rf` sans effet | Mauvaise casse (`Appdata` au lieu de `AppData`) | Linux distingue les majuscules |
| `nano: command not found` | Éditeur non installé | `cat > fichier <<'EOF'` ou `vi` |
| `apachectl -S` non supporté | Limité sur AlmaLinux | `httpd -S` |
| Extranet : « plain HTTP request sent to an SSL-enabled server port » | URL en `http://` | `https://192.168.20.10:8443` |
| `sudo cat > fichier` : permission refusée | La redirection est faite par le shell de l'utilisateur | `sudo -i` ou `sudo tee` |
| `firewall-cmd` : option refusée | `--add-service` et `--add-port` dans une même commande | Deux commandes séparées |
| SSH coupé après création des zones | Zones avec une source mais sans service | Console Hyper-V en root, ajouter `ssh` à la zone `admin` |
| SSH : mot de passe encore accepté | `01-…conf` lu avant `00-…conf` (la première valeur gagne) | Corriger les deux fichiers, `sshd -T` pour vérifier |
| Paramètre SSH ignoré | Fichier terminé par `.config` | Extension `.conf` obligatoire |
| `authorized_keys` vide (0 octet) | Redirection PowerShell avec ce type d'encodage | `scp` du `.pub`, puis `tr -d '\r'` |
| `mkfs.xfs` : périphérique introuvable | Le volume logique n'existait pas | `pvcreate`, `vgextend`, `lvcreate` d'abord |
| `mount -a` ne monte pas `uploads` | Espaces dans les options de `fstab` | Options séparées par des virgules, sans espace |
| `restorecon` remet `httpd_sys_content_t` | Règle `semanage` sans `/` initial | `semanage fcontext -d` puis la bonne règle |
| `dnf` : erreur 404 sur le dépôt Remi | `entreprise` au lieu de `enterprise` | Corriger l'URL |
| `mysql …` tapé dans le prompt `MariaDB [(none)]>` | Commande Linux dans le client SQL | `\c`, `EXIT;`, puis la commande dans le shell |
| `CREATE USER` : erreur de syntaxe | `INDENTIFIED` au lieu de `IDENTIFIED` | Corriger l'orthographe, terminer par `;` |
| Import SQL : « table existe déjà » | Export sans `DROP TABLE` | `DROP DATABASE` puis `CREATE DATABASE` (section 12.2) |
| Visiteurs : le serveur est injoignable | Bloqué par le switch (VLAN 50 isolé) | Règle sur le switch : VLAN 50 vers `192.168.20.10` TCP 8443 |

---

## 14. État et reste à faire

**Terminé et testé**
- Réseau fixe, deux sites HTTPS (intranet 443, extranet 8443), certificat avec SAN
- Accès par VLAN : `Require ip` et zones firewalld, zone `public` vide
- SSH par clé, `root` interdit, mot de passe désactivé
- fail2ban actif, volume `uploads` (XFS, `noexec`) monté, SELinux correct
- PHP 8.6 avec PHP-FPM, base importée, utilisateurs de la base avec droits minimaux

**À faire**
- [ ] Switch (Morad) : autoriser VLAN 50 vers `192.168.20.10` en TCP 8443 uniquement
- [ ] Internet pour les visiteurs : décider de l'architecture (seconde carte, routage et NAT sur le serveur Linux, ou autre)
- [ ] Récupérer le site PHP d'Antoine et le copier dans `/var/www/intranet` et `/var/www/extranet` (`chown apache`, `restorecon`)
- [ ] `config.php` avec les mots de passe de la base (droits `640`, `root:apache`, hors dépôt)
- [ ] Sauvegarde automatique de la base (`mysqldump` dans un `cron`) et test de restauration
- [ ] Confirmer l'authentification des utilisateurs avec Noam (la table `compte` n'a pas de mot de passe : annuaire Windows par LDAP)
- [ ] `.gitignore` : `*.key`, `*.crt`, `*.csv`, `*.sql`, `config.php`, `.env`, `uploads/`
