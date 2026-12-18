#!/bin/bash
# FabLab Campus : met TOUT le serveur Linux dans un seul fichier de secours.
#   bash creer-secours.sh        (en root, sur le serveur)
# Résultat : /root/secours/fablab_secours_<date>.sh, chiffré avec un mot de passe.
# Sur un AlmaLinux neuf, ce fichier remet tout en place :  bash fablab_secours_<date>.sh
# Ce script ne modifie rien sur le serveur.
set -euo pipefail
umask 077
stop() { echo "ARRÊT : $1" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || stop "lancer en root"
command -v openssl >/dev/null || stop "openssl manque"

DATE=$(date +%F_%Hh%M)
DEST=/root/secours
FICHIER=$DEST/fablab_secours_$DATE.sh
mkdir -p "$DEST"
T=$(mktemp -d /root/secours_tmp.XXXXXX)
trap 'rm -rf -- "$T"' EXIT
mkdir "$T/meta"

# Ce qu'on garde. Ce qui n'existe pas est signalé, pas bloquant.
ELEMENTS=(
    etc/httpd/conf etc/httpd/conf.d etc/httpd/intranet.keytab etc/httpd/.htpasswd
    etc/pki/tls/certs/fablab.crt etc/pki/tls/private/fablab.key
    etc/krb5.conf etc/krb5.conf.d
    etc/opt/remi/php86
    etc/my.cnf etc/my.cnf.d
    etc/firewalld
    etc/fail2ban/jail.local etc/fail2ban/jail.d
    etc/ssh/sshd_config etc/ssh/sshd_config.d
    etc/chrony.conf etc/hosts
    etc/NetworkManager/system-connections
    etc/systemd/system/backup-fablab.service etc/systemd/system/backup-fablab.timer etc/cron.d/fablab-backup
    home/admin1/.ssh
    var/www
)
for k in /etc/ssh/ssh_host_* /usr/local/bin/*fablab*; do [ -e "$k" ] && ELEMENTS+=("${k#/}"); done
# Les indispensables : sans eux, la restauration ne servirait à rien.
for x in etc/httpd/conf.d etc/pki/tls/private/fablab.key var/www/intranet/config/config.php var/www/extranet/config/config.php; do
    [ -e "/$x" ] || stop "/$x introuvable"
done

echo "== 1. Base de données"
mysqldump --single-transaction --routines --triggers --events --default-character-set=utf8mb4 fablab > "$T/meta/fablab.sql"
# Les comptes techniques (intranet, extranet_app) avec leurs droits.
mysql -N --raw -e "SELECT CONCAT(QUOTE(User), '@', QUOTE(Host)) FROM mysql.user WHERE User NOT IN ('root','mysql','mariadb.sys','') AND Host <> ''" > "$T/meta/liste_comptes"
while read -r compte; do
    mysql -N --raw -e "SHOW CREATE USER $compte" | sed 's/^CREATE USER /CREATE USER IF NOT EXISTS /; s/$/;/'
    mysql -N --raw -e "SHOW GRANTS FOR $compte" | sed 's/$/;/'
done < "$T/meta/liste_comptes" > "$T/meta/comptes.sql"
echo "   $(grep -c '^CREATE TABLE' "$T/meta/fablab.sql") tables, $(wc -l < "$T/meta/liste_comptes") comptes techniques"

echo "== 2. Paquets, SELinux et volume des dépôts"
rpm -qa --qf '%{NAME}\n' | sort -u > "$T/meta/paquets"
semanage export > "$T/meta/selinux"
findmnt -no OPTIONS /var/www/uploads > "$T/meta/options_uploads" 2>/dev/null || true
{ hostname; timedatectl show -p Timezone --value; } > "$T/meta/machine"
awk -F: '$1=="admin1"{print $3}' /etc/passwd > "$T/meta/uid_admin1"

PRESENTS=()
for x in "${ELEMENTS[@]}"; do
    if [ -e "/$x" ]; then PRESENTS+=("$x"); else echo "   absent, ignoré : /$x"; fi
done
printf '%s\n' "${PRESENTS[@]}" > "$T/meta/elements"

besoin=$(du -sk "${PRESENTS[@]/#//}" 2>/dev/null | awk '{s+=$1} END{print s}')
libre=$(df -k --output=avail "$DEST" | tail -1)
[ "$libre" -gt "$((besoin + 102400))" ] || stop "pas assez de place dans $DEST ($((libre/1024)) Mo libres, il faut $((besoin/1024 + 100)) Mo)"

echo "== 3. Mot de passe du fichier"
echo "   Le fichier contient les clés et les mots de passe du serveur : il est donc chiffré."
echo "   SANS ce mot de passe, il est IRRÉCUPÉRABLE. Le noter ailleurs que sur la VM."
while true; do
    read -rsp "   Mot de passe (12 caractères au minimum) : " MDP; echo
    [ "${#MDP}" -ge 12 ] || { echo "   Trop court."; continue; }
    read -rsp "   Encore une fois : " MDP2; echo
    [ "$MDP" = "$MDP2" ] && break
    echo "   Différents, on recommence."
done

echo "== 4. Création du fichier"
tar -cz --warning=no-file-changed -C "$T" meta -C / "${PRESENTS[@]}" \
    | openssl enc -aes-256-cbc -pbkdf2 -iter 600000 -salt -pass fd:3 3<<<"$MDP" > "$T/donnees"
SOMME=$(sha256sum "$T/donnees" | cut -d' ' -f1)

cat > "$T/entete" <<'RESTAURER'
#!/bin/bash
# FabLab Campus : fichier de secours du serveur Linux, créé le @DATE@.
#
#   bash CE_FICHIER              remet tout sur un AlmaLinux NEUF (en root, depuis la console)
#   bash CE_FICHIER --verifier   vérifie que tout marche, une fois sur le réseau du projet
#   bash CE_FICHIER --tester     vérifie le fichier et le mot de passe, sans rien installer
set -euo pipefail
umask 022
SOMME=@SOMME@
IP=192.168.20.10
stop() { echo "ARRÊT : $1" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || stop "lancer en root"

verifier() {
    local ko=0 s
    bon() { echo "   OK  $1"; }
    mauvais() { echo "   KO  $1"; ko=1; }
    for s in httpd php86-php-fpm mariadb firewalld fail2ban chronyd sshd backup-fablab.timer; do
        if systemctl is-active --quiet "$s"; then bon "service $s"; else mauvais "service $s"; fi
    done
    [ "$(getenforce)" = Enforcing ] && bon "SELinux" || mauvais "SELinux : $(getenforce)"
    [ "$(mysql -N -e 'SELECT COUNT(*) FROM fablab.employe' 2>/dev/null || echo 0)" -gt 0 ] && bon "base fablab" || mauvais "base fablab"
    findmnt -no OPTIONS /var/www/uploads 2>/dev/null | grep -q noexec && bon "volume des dépôts (noexec)" || mauvais "volume des dépôts"
    if ip -4 addr | grep -q "$IP/"; then
        for s in "extranet /index.php?page=connexion 200" "extranet /config/config.php 404" "intranet / 401"; do
            set -- $s
            c=$(curl -sk -o /dev/null -w '%{http_code}' --resolve "$1.projet.lan:443:$IP" "https://$1.projet.lan$2" || true)
            [ "$c" = "$3" ] && bon "$1 $2 ($c)" || mauvais "$1 $2 : $c au lieu de $3"
        done
    else
        echo "   --  sites non testés : le serveur n'a pas encore l'adresse $IP"
    fi
    [ "$ko" = 0 ] && echo "TOUT EST BON" || echo "Il reste des KO ci-dessus."
}
if [ "${1:-}" = "--verifier" ]; then verifier; exit; fi

command -v openssl >/dev/null || dnf install -y openssl
command -v tar >/dev/null || dnf install -y tar
T=$(mktemp -d /root/restauration.XXXXXX); chmod 700 "$T"
trap 'rm -rf -- "$T"' EXIT

echo "== 1. Ouverture du fichier"
ligne=$(grep -a -n -m1 '^__DONNEES__$' "$0" | cut -d: -f1)
tail -n +"$((ligne + 1))" "$0" > "$T/donnees"
[ "$(sha256sum "$T/donnees" | cut -d' ' -f1)" = "$SOMME" ] || stop "fichier abîmé ou incomplet : le recopier"
read -rsp "   Mot de passe du fichier : " MDP; echo
mkdir "$T/f"
openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -pass fd:3 -in "$T/donnees" 3<<<"$MDP" 2>/dev/null | tar -xzp -C "$T/f" 2>/dev/null \
    || stop "mot de passe incorrect"
M=$T/f/meta
echo "   OK : $(grep -c '^CREATE TABLE' "$M/fablab.sql") tables, $(wc -l < "$M/elements") éléments"
if [ "${1:-}" = "--tester" ]; then echo "Le fichier est bon. Rien n'a été installé."; exit; fi

# Sécurité : on n'écrase jamais un serveur FabLab qui existe encore.
# Seule exception : une restauration de ce fichier qui s'est arrêtée au milieu, qu'on relance.
REPRISE=/root/.restauration_fablab
if [ -e "$REPRISE" ]; then echo "   reprise d'une restauration interrompue"
else [ ! -e /var/www/intranet ] && [ ! -d /var/lib/mysql/fablab ] || stop "ce serveur contient déjà le FabLab. À lancer seulement sur un AlmaLinux neuf."
fi
. /etc/os-release
case "$ID" in almalinux|rocky|rhel) ;; *) stop "prévu pour AlmaLinux, pas pour $ID" ;; esac
curl -sI --max-time 10 https://rpms.remirepo.net >/dev/null || stop "pas d'Internet : mettre la VM sur le Default Switch"
touch "$REPRISE"
trap 'echo; echo "INTERROMPU ligne $LINENO. Corriger le problème, puis relancer la même commande." >&2' ERR

echo "== 2. Installation des paquets (quelques minutes)"
dnf install -y epel-release
dnf install -y "https://rpms.remirepo.net/enterprise/remi-release-${VERSION_ID%%.*}.rpm"
/usr/bin/crb enable >/dev/null 2>&1 || true
dnf install -y httpd httpd-tools mod_ssl mod_auth_gssapi krb5-workstation mariadb-server firewalld fail2ban chrony \
    policycoreutils-python-utils lvm2 xfsprogs curl
mapfile -t php < <(grep '^php86' "$M/paquets")
dnf install -y --setopt=strict=0 "${php[@]}"
for c in httpd php86 mysql firewall-cmd semanage fail2ban-client; do command -v "$c" >/dev/null || stop "$c n'a pas été installé"; done

echo "== 3. Volume séparé pour les fichiers déposés"
options=$(grep -oE 'nodev|nosuid|noexec' "$M/options_uploads" | paste -sd, || true)
options=${options:-nodev,nosuid,noexec},nofail
mkdir -p /var/www/uploads
vg=$(vgs --noheadings --units g --nosuffix -o vg_name,vg_free 2>/dev/null | awk '$2 >= 5 {print $1; exit}')
if findmnt /var/www/uploads >/dev/null; then
    echo "   déjà monté"
elif grep -q ' /var/www/uploads ' /etc/fstab; then
    mount /var/www/uploads
elif [ -n "$vg" ] && [ ! -e "/dev/$vg/uploads" ]; then
    lvcreate -y -L 5G -n uploads "$vg"
    mkfs.xfs "/dev/$vg/uploads"
    echo "/dev/$vg/uploads /var/www/uploads xfs $options 0 0" >> /etc/fstab
    systemctl daemon-reload
    mount /var/www/uploads
    echo "   volume de 5 Go créé"
else
    # Pas de place pour un volume : le dossier est quand même protégé par noexec.
    echo "/var/www/uploads /var/www/uploads none bind,$options 0 0" >> /etc/fstab
    systemctl daemon-reload
    mount /var/www/uploads
    echo "   ATTENTION : pas 5 Go libres dans LVM, dossier simple en noexec"
fi

echo "== 4. Fichiers et réglages"
id admin1 >/dev/null 2>&1 || { useradd -m -G wheel -u "$(cat "$M/uid_admin1")" admin1 2>/dev/null || useradd -m -G wheel admin1; NOUVEAU=1; }
[ -e /etc/httpd/conf.d.neuf ] || mv /etc/httpd/conf.d /etc/httpd/conf.d.neuf      # sinon la page de test d'AlmaLinux reviendrait
[ -e /etc/firewalld.neuf ] || mv /etc/firewalld /etc/firewalld.neuf
# Le lien vers les dépôts est recréé juste après.
[ ! -L /var/www/intranet/storage/depots ] || unlink /var/www/intranet/storage/depots
while read -r x; do
    mkdir -p "/$(dirname "$x")"
    if [ -d "$T/f/$x" ]; then mkdir -p "/$x"; cp -a "$T/f/$x/." "/$x/"; else cp -a "$T/f/$x" "/$x"; fi
done < "$M/elements"
ln -sfn /var/www/uploads/depots /var/www/intranet/storage/depots
chown -h root:apache /var/www/intranet/storage/depots
[ ! -d /home/admin1/.ssh ] || chown -R admin1:admin1 /home/admin1/.ssh
hostnamectl set-hostname "$(sed -n 1p "$M/machine")"
timedatectl set-timezone "$(sed -n 2p "$M/machine")"
semanage import < "$M/selinux"
restorecon -R /etc /var/www /usr/local/bin /home/admin1

echo "== 5. Base de données"
systemctl enable --now mariadb
mysql -e "CREATE DATABASE IF NOT EXISTS fablab CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
mysql --default-character-set=utf8mb4 fablab < "$M/fablab.sql"
mysql < "$M/comptes.sql"
echo "   $(mysql -N -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='fablab'") tables, $(mysql -N -e 'SELECT COUNT(*) FROM fablab.employe') employés"

echo "== 6. Démarrage"
mkdir -p /root/backups /var/log/journal; chmod 700 /root/backups
systemctl daemon-reload
httpd -t || stop "configuration Apache refusée"
sshd -t || stop "configuration SSH refusée"
systemctl restart systemd-journald
systemctl enable httpd php86-php-fpm firewalld fail2ban chronyd sshd backup-fablab.timer
systemctl restart php86-php-fpm httpd firewalld fail2ban chronyd sshd backup-fablab.timer
nmcli con reload || true

trap - ERR
rm -f "$REPRISE"
echo "== 7. Contrôle"
verifier
[ -z "${NOUVEAU:-}" ] || echo "IMPORTANT : donner un mot de passe à admin1 :  passwd admin1"
cat <<FIN

Il reste à faire, depuis la console Hyper-V :
  1. remettre la carte réseau de la VM sur le commutateur "projet"
  2. nmcli con up lan
  3. bash $0 --verifier
FIN
exit 0
__DONNEES__
RESTAURER
sed -i "s/@DATE@/$(date '+%d\/%m\/%Y à %Hh%M')/; s/@SOMME@/$SOMME/" "$T/entete"
cat "$T/entete" "$T/donnees" > "$FICHIER"
chmod 600 "$FICHIER"

echo "== 5. Contrôle du fichier"
bash "$FICHIER" --tester <<<"$MDP" | sed 's/^/   /'
# Copie lisible par admin1, le temps de la sortir du serveur.
COPIE=""
if id admin1 >/dev/null 2>&1; then COPIE=/home/admin1/$(basename "$FICHIER"); install -o admin1 -g admin1 -m 600 "$FICHIER" "$COPIE"; fi

echo
echo "TERMINÉ : $FICHIER ($(du -h "$FICHIER" | cut -f1))"
echo "À copier MAINTENANT hors du serveur, sinon il sera perdu avec lui. Sur le PC :"
echo "  scp admin1@192.168.20.10:${COPIE:-$FICHIER} ."
[ -z "$COPIE" ] || echo "Puis, sur le serveur :  rm $COPIE"
