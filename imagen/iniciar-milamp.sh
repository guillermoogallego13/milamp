#!/bin/bash
# iniciar-milamp.sh - arranque del contenedor milamp (P12, apartado 8)
# 1) prepara y arranca MariaDB, 2) crea la base de datos y el usuario de la web,
# 3) deja Apache en primer plano como proceso principal del contenedor.
set -e

# La contraseña del usuario de la base de datos llega como variable de entorno (-e o .env)
: "${MILAMP_DB_PASS:?Falta la variable MILAMP_DB_PASS con la contraseña de la base de datos}"

# 1. MariaDB: carpeta del socket y, si el volumen está vacío, la base de datos inicial
mkdir -p /run/mysqld
chown mysql:mysql /run/mysqld
if [ ! -d /var/lib/mysql/mysql ]; then
    echo "milamp: volumen vacío, inicializando MariaDB"
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql > /dev/null
fi
chown -R mysql:mysql /var/lib/mysql

echo "milamp: arrancando MariaDB"
mariadbd-safe --datadir=/var/lib/mysql > /dev/null 2>&1 &

# Espera hasta 30 s a que MariaDB responda
for i in $(seq 1 30); do
    mariadb-admin ping --silent > /dev/null 2>&1 && break
    sleep 1
done
mariadb-admin ping --silent > /dev/null 2>&1 || { echo "milamp: MariaDB no arranca"; exit 1; }

# 2. Base de datos milamp y usuario milamp (root entra por el socket, sin contraseña)
echo "milamp: creando la base de datos y el usuario"
mariadb -u root <<SQL
CREATE DATABASE IF NOT EXISTS milamp CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'milamp'@'localhost' IDENTIFIED BY '${MILAMP_DB_PASS}';
ALTER USER 'milamp'@'localhost' IDENTIFIED BY '${MILAMP_DB_PASS}';
GRANT ALL PRIVILEGES ON milamp.* TO 'milamp'@'localhost';
FLUSH PRIVILEGES;
SQL
mariadb -u root milamp < /opt/milamp/milamp.sql

# 3. Al parar el contenedor (docker stop), para Apache y MariaDB de forma ordenada
parar() {
    echo "milamp: parando Apache y MariaDB"
    apachectl -k stop
    mariadb-admin shutdown
    exit 0
}
trap parar TERM INT

echo "milamp: arrancando Apache"
apachectl -D FOREGROUND &
wait $!
