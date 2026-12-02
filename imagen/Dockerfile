# Dockerfile - imagen LAMP propia milamp (P12, apartado 8)
# Linux (Debian) + Apache + MariaDB + PHP en un solo contenedor.
# Construcción:  docker build --build-arg VERSION=1.0 -t guillermoogallego/milamp:1.0 .
# Docker Hub:    https://hub.docker.com/r/guillermoogallego/milamp

# Imagen base: Debian 13 (trixie) en su versión reducida
FROM debian:trixie-slim

# Metadatos de la imagen (se ven con docker inspect)
LABEL org.opencontainers.image.title="milamp" \
      org.opencontainers.image.description="LAMP de Guillermo: Debian, Apache, MariaDB y PHP" \
      org.opencontainers.image.authors="Guillermo Gallego López <guillermolgallego@gmail.com>" \
      org.opencontainers.image.url="https://hub.docker.com/r/guillermoogallego/milamp"

# Versión: se pasa al construir (--build-arg) y queda como variable de entorno
ARG VERSION=1.0
ENV MILAMP_VERSION=${VERSION} \
    DEBIAN_FRONTEND=noninteractive

# Instala Apache, PHP (con el módulo de Apache y el conector de MySQL/MariaDB),
# MariaDB y curl (para el HEALTHCHECK), y borra la caché de apt
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      apache2 libapache2-mod-php php-mysql mariadb-server curl \
 && rm -rf /var/lib/apt/lists/*

# Nada con nombres por defecto: quitamos el sitio 000-default y su página de ejemplo,
# y ponemos nuestro sitio milamp.conf y el ServerName global en milamp-servername.conf
RUN a2dissite 000-default \
 && rm -f /etc/apache2/sites-available/000-default.conf /etc/apache2/sites-available/default-ssl.conf \
 && rm -rf /var/www/html \
 && echo "ServerName milamp" > /etc/apache2/conf-available/milamp-servername.conf \
 && a2enconf milamp-servername
COPY milamp.conf /etc/apache2/sites-available/milamp.conf
RUN a2ensite milamp

# La web en PHP, el SQL de la base de datos y el script de arranque
COPY web/ /var/www/milamp/
COPY milamp.sql /opt/milamp/milamp.sql
COPY iniciar-milamp.sh /usr/local/bin/iniciar-milamp.sh
RUN chmod +x /usr/local/bin/iniciar-milamp.sh \
 && echo "milamp ${VERSION}" > /var/www/milamp/version.txt \
 && chown -R www-data:www-data /var/www/milamp

# Los datos de MariaDB van en un volumen para que no se pierdan al recrear el contenedor
VOLUME /var/lib/mysql

# Puerto en el que escucha Apache dentro del contenedor (documentación)
EXPOSE 80

# Docker comprueba cada 30 s que la web responde (tras 20 s de margen al arrancar)
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD curl -fs http://localhost/version.txt >/dev/null || exit 1

# Proceso principal: el script arranca MariaDB y deja Apache en primer plano
CMD ["/usr/local/bin/iniciar-milamp.sh"]
