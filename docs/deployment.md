# Guía de despliegue de milamp

[← Volver al README](../README.md)

Guía para desplegar milamp **desde cero** en un servidor Debian 13 con Docker. Siguiendo solo esta página, cualquiera (un nuevo miembro del equipo, el cliente o la profesora) debe poder dejar la aplicación funcionando en `https://lamp.casasir.es`.

```mermaid
flowchart LR
    A[1. Requisitos] --> B[2. Clonar repo]
    B --> C[3. Contraseña<br/>.env]
    C --> D[4. docker compose up]
    D --> E[5. Comprobar<br/>contenedor]
    E --> F[6. DNS<br/>registro A]
    F --> G[7. npm<br/>certificado + proxy host]
    G --> H((HTTPS OK))
```

## 1. Requisitos previos

| Requisito | Comprobación |
|---|---|
| Servidor Debian 13 con acceso SSH (en producción: VPS **sauron**, `79.137.76.223`) | `cat /etc/debian_version` |
| Usuario con permiso para usar Docker (en sauron: `guillermo`, miembro del grupo `docker`) | `id` |
| Docker Engine y el plugin Compose v2 | `docker --version` · `docker compose version` |
| Git | `git --version` |
| Nginx Proxy Manager funcionando en la red Docker externa `proxy` | `docker network ls` · `docker ps --filter name=npm` |
| Acceso al panel DNS del dominio (Nominalia, `casasir.es`) | — |

Si la red `proxy` no existe (servidor nuevo sin npm), se crea así:

```bash
docker network create proxy
```

## 2. Clonar el repositorio

En sauron los stacks viven en `~/stacks` del usuario `guillermo`:

```bash
cd ~/stacks
git clone git@github.com:guillermoogallego13/milamp.git
cd milamp
```

> Si no tienes llave SSH registrada en GitHub, clona por HTTPS: `git clone https://github.com/guillermoogallego13/milamp.git`

## 3. Contraseña de la base de datos (`.env`)

La contraseña no está en el repositorio. Se parte de la plantilla:

```bash
cp milamp.env.ejemplo .env
nano .env
chmod 600 .env
```

| Variable | Obligatoria | Para qué sirve |
|---|---|---|
| `MILAMP_DB_PASS` | Sí | Contraseña del usuario `milamp` de MariaDB. El script de arranque se niega a arrancar si falta. Se escribe sin comillas simples |

`docker compose` lee automáticamente el fichero `.env` de la carpeta y se la pasa al contenedor.

## 4. Levantar el stack

```bash
docker compose pull
docker compose up -d
```

- `pull`: descarga `guillermoogallego/milamp:1.0` de Docker Hub.
- `up -d`: crea el volumen `milamp_milamp-datos`, conecta el contenedor a la red `proxy` y lo arranca en segundo plano.

## 5. Comprobar el contenedor

```bash
docker compose ps
docker logs milamp
docker inspect --format '{{.State.Health.Status}}' milamp
docker exec milamp mariadb -e "SHOW DATABASES;"
```

Resultado esperado:

- `ps`: el servicio `milamp` en estado `running (healthy)` y **sin puertos publicados**.
- `logs`: las líneas `milamp: arrancando MariaDB`, `milamp: creando la base de datos y el usuario` y `milamp: arrancando Apache`.
- `inspect`: `healthy` (el `HEALTHCHECK` de la imagen pide `/version.txt` cada 30 s; los primeros 20 s sale `starting`).
- `SHOW DATABASES`: aparece `milamp`.

## 6. DNS

En el panel de Nominalia, zona `casasir.es`, crear:

| Tipo | Nombre | Valor | TTL |
|---|---|---|---|
| A | `lamp` | `79.137.76.223` | 3600 |

Comprobar la propagación (en el aula el DNS no responde: se pregunta a `8.8.8.8`):

```bash
nslookup lamp.casasir.es 8.8.8.8
```

## 7. Publicar en npm con HTTPS

En `https://npm.casasir.es`:

1. **Certificates › Add Certificate › Let's Encrypt** → dominio `lamp.casasir.es`. Esperar a que aparezca como válido.
2. **Hosts › Proxy Hosts › Add Proxy Host**:
   - *Details*: Domain `lamp.casasir.es` · Scheme `http` · Forward Hostname `milamp` · Port `80` · *Block Common Exploits* activado.
   - *SSL*: seleccionar el certificado de `lamp.casasir.es` · *Force SSL* · *HTTP/2 Support*.
3. Guardar y abrir **https://lamp.casasir.es**.

> npm resuelve `milamp` por nombre porque ambos contenedores están en la red `proxy`.

## 8. Construir una versión nueva de la imagen

Solo hace falta si se cambia el código de `imagen/`. Se construye, se sube a Docker Hub y se cambia la etiqueta en `docker-compose.yaml`:

```bash
cd ~/stacks/milamp/imagen
docker build --build-arg VERSION=1.1 -t guillermoogallego/milamp:1.1 .
docker login -u guillermoogallego
docker push guillermoogallego/milamp:1.1
```

- `--build-arg VERSION=1.1`: la versión queda en la variable `MILAMP_VERSION` y en `/version.txt`, y la página la muestra.
- El login se hace con un **token de acceso personal** de Docker Hub, nunca con la contraseña de la cuenta.

Después, en `docker-compose.yaml`, `image: guillermoogallego/milamp:1.1`, y desde `~/stacks/milamp`:

```bash
docker compose up -d
```

## 9. Copias de seguridad

Volcado de la base de datos a la carpeta del stack (root entra por el socket del contenedor, sin contraseña):

```bash
mkdir -p ~/stacks/milamp/copias
docker exec milamp mariadb-dump --databases milamp > ~/stacks/milamp/copias/milamp-$(date +%F).sql
ls -lh ~/stacks/milamp/copias
```

Restaurar un volcado:

```bash
docker exec -i milamp mariadb < ~/stacks/milamp/copias/milamp-AAAA-MM-DD.sql
```

## 10. Desmontar

```bash
docker compose down
```

`down` borra el contenedor pero **conserva** el volumen. Para borrar también los datos (irreversible): `docker compose down -v`.

Si algo falla, consultar [user_manual.md › Resolución de problemas](user_manual.md#3-resolución-de-problemas-troubleshooting).
