# Documentation : serveur Linux et base de données (FabLab Campus)

Projet interdisciplinaire BAC2 2026-2027.
Cette documentation décrit la mise en place d'un serveur **AlmaLinux** (VM Hyper-V) qui héberge un site web en HTTPS, ainsi que la **base de données** du projet.

> Ne jamais déposer sur GitHub : mots de passe, clés privées (`.key`), fichiers `.csv` contenant des données personnelles.

---

## 1. Vue d'ensemble

| Élément | Détail |
|---|---|
| Système | AlmaLinux 10.2 en machine virtuelle Hyper-V |
| Réseau attribué | `192.168.20.0/24`, passerelle `192.168.20.1` (fournie par le switch) |
| IP de la VM | `192.168.20.10/24` |
| Services | Apache (`httpd`), PHP (`php-fpm`), MariaDB |
| Accès | SSH depuis Windows, site en HTTPS |

---

## 2. Réseau de la VM

### 2.1 Commutateur Hyper-V

La VM est reliée au réseau du projet par un commutateur virtuel **externe** nommé `projet`, associé à l'adaptateur USB Ethernet. L'identification LAN virtuelle reste désactivée.

### 2.2 IP fixe

Sans DHCP, la VM n'obtient aucune IPv4. On crée donc un profil `nmcli` enregistré :

```bash
nmcli con add type ethernet ifname eth0 con-name lan \
  ipv4.method manual ipv4.addresses 192.168.20.10/24 \
  ipv4.gateway 192.168.20.1 connection.autoconnect-priority 10
nmcli con up lan
ip a show eth0
ip route
```

Résultat attendu : `inet 192.168.20.10/24` sur `eth0` et `default via 192.168.20.1`.

### 2.3 Tests

```bash
ping -c 4 192.168.20.1     # passerelle
ping -c 4 192.168.10.10    # machine d'un autre réseau
```

Depuis Windows : `ping 192.168.20.10` puis `ssh root@192.168.20.10`.

### 2.4 Internet pour l'installation

`dnf` a besoin d'Internet. On passe temporairement la carte de la VM sur le **Default Switch** :

```bash
nmcli con add type ethernet ifname eth0 con-name internet ipv4.method auto
nmcli con up internet
```

| Commutateur Hyper-V | Profil à activer | Usage |
|---|---|---|
| `projet` | `lan` | réseau du projet, SSH, site |
| Default Switch | `internet` | installation et mises à jour |

---

## 3. Serveur web

```bash
dnf install -y httpd php php-mysqlnd php-ldap mariadb-server openssl mod_ssl
systemctl enable --now httpd php-fpm mariadb
mariadb-secure-installation
firewall-cmd --permanent --add-service=http --add-service=https
firewall-cmd --reload
```

---

## 4. HTTPS

Le serveur est sur un réseau privé, donc Let's Encrypt n'est pas utilisable (il faut un nom de domaine public). On utilise un **certificat auto-signé** qui contient l'adresse IP :

```bash
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/pki/tls/private/fablab.key \
  -out /etc/pki/tls/certs/fablab.crt \
  -subj "/CN=fablab.local" \
  -addext "subjectAltName=IP:192.168.20.10,DNS:fablab.local"
chmod 600 /etc/pki/tls/private/fablab.key
restorecon -Rv /etc/pki/tls

sed -i 's|^SSLCertificateFile .*|SSLCertificateFile /etc/pki/tls/certs/fablab.crt|' /etc/httpd/conf.d/ssl.conf
sed -i 's|^SSLCertificateKeyFile .*|SSLCertificateKeyFile /etc/pki/tls/private/fablab.key|' /etc/httpd/conf.d/ssl.conf
httpd -t
systemctl restart httpd
```

Redirection HTTP vers HTTPS (`/etc/httpd/conf.d/redirect.conf`) :

```apache
<VirtualHost *:80>
    Redirect permanent / https://192.168.20.10/
</VirtualHost>
```

Le navigateur affiche « Not secure » tant que le certificat n'est pas approuvé : la connexion est bien chiffrée, mais l'autorité n'est pas connue. Pour le supprimer sur un poste Windows :

```cmd
scp root@192.168.20.10:/etc/pki/tls/certs/fablab.crt C:\fablab.crt
certutil -addstore -f Root C:\fablab.crt
```

---

## 5. Hébergement du site

Les fichiers sont écrits sur Windows, puis envoyés sur la VM (PowerShell, sur Windows) :

```powershell
scp -r C:\Users\mehdi\Downloads\site\* root@192.168.20.10:/var/www/html/
```

Puis, sur la VM :

```bash
chown -R apache:apache /var/www/html
restorecon -Rv /var/www/html
```

- Les chemins dans le HTML doivent être relatifs (`css/style.css`).
- Sur AlmaLinux, `index.php` passe avant `index.html` : le fichier de test `index.php` doit être supprimé pour afficher le vrai site.
- `restorecon` remet le contexte SELinux, sans quoi Apache peut renvoyer une erreur 403.

---

## 6. Base de données

### 6.1 Création sur le serveur

```sql
CREATE DATABASE fablab CHARACTER SET utf8mb4;
CREATE USER 'fablab_app'@'localhost' IDENTIFIED BY 'MotDePasseAChanger';
GRANT SELECT, INSERT, UPDATE, DELETE ON fablab.* TO 'fablab_app'@'localhost';
```

Le site se connecte avec cet utilisateur limité, jamais avec `root` :

```php
$pdo = new PDO("mysql:host=localhost;dbname=fablab;charset=utf8mb4", "fablab_app", "MotDePasseAChanger");
```

### 6.2 Structure

La base `fablab` a été construite sous MySQL (XAMPP et phpMyAdmin). Les tables de référence (filament, imprimante, matériel, personnel) sont remplies à partir de fichiers CSV. Le script de création contient notamment les tables `DEMANDE`, `TRAVAIL`, `COMPATIBLE` et `MATIERE` (PLA, PETG, TPU). Il s'exécute correctement après correction des clés étrangères.

> [à compléter : schéma de la base (MCD ou MLD) et liste des tables]

### 6.3 Import et mise à jour depuis un CSV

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

---

## 7. Problèmes rencontrés

| Symptôme | Cause | Solution |
|---|---|---|
| Aucune IPv4 sur `eth0` | Pas de DHCP sur le réseau | Profil `nmcli` avec IP fixe |
| `Network is unreachable` | Pas d'IP ou de passerelle sur la VM | Recréer le profil `lan` (`ip route` doit afficher la route par défaut) |
| L'adresse disparaît | Aucun profil enregistré | `nmcli con add …` puis `nmcli con up lan` |
| SSH : `Connection timed out` | VM sur le Default Switch ou IP Windows en `169.254.x.x` | VM sur `projet`, IP fixe sur la carte vEthernet de Windows |
| `openssl: command not found` | OpenSSL non installé | `dnf install openssl mod_ssl` (Internet requis) |
| « Not secure » malgré HTTPS | Certificat auto-signé non approuvé | Importer le `.crt` avec `certutil` |
| Le site affiche l'ancien message de test | `index.php` prioritaire sur `index.html` | Supprimer `index.php` |
| `scp` ne trouve pas `C:\...` | Commande lancée depuis la VM | La lancer depuis PowerShell sur Windows |
| CSV entier dans une seule colonne | Mauvais séparateur | Choisir `;` à l'import |
| Erreur à la création des tables | Clés étrangères vers des tables pas encore créées | Créer les tables dans le bon ordre, corriger les clés |

---

## 8. Sécurité et suite

- [ ] Créer un utilisateur non administrateur et désactiver la connexion SSH de `root`
- [ ] Changer tous les mots de passe par défaut
- [ ] Relier le site PHP à la base de données
- [ ] Sauvegarde régulière (`mysqldump`) et test de restauration
- [ ] `.gitignore` : `*.key`, `*.csv`, fichiers de configuration avec mots de passe
