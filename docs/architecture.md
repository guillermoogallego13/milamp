# Arquitectura de milamp

[← Volver al README](../README.md)

## 1. Visión general

milamp es un **LAMP monolítico en un único contenedor**: Apache, PHP y MariaDB viven en la misma imagen, `guillermoogallego/milamp:1.0`, construida con el `Dockerfile` de la carpeta `imagen/` y publicada en Docker Hub. En el VPS **sauron** se despliega con `docker-compose.yaml`, que descarga esa imagen, y se publica a Internet a través de **Nginx Proxy Manager (npm)**, que comparte con el contenedor la red Docker externa `proxy`.

> Usar un único contenedor (en lugar de separar web y base de datos) es intencionado: en la P12 se pedía que el **Dockerfile fuese un LAMP**. Está registrado como ADR en la base de conocimiento del proyecto (BookStack › Arquitectura y Diseño › ADR-001).

## 2. Esquema de red

```mermaid
flowchart TB
    subgraph Internet
        U([Usuario])
        DNS[(DNS Nominalia<br/>lamp.casasir.es → 79.137.76.223)]
        HUB[(Docker Hub<br/>guillermoogallego/milamp:1.0)]
    end

    subgraph sauron["VPS sauron · 79.137.76.223 · Debian 13"]
        direction TB
        FW{{Puertos abiertos<br/>22 · 80 · 443}}
        subgraph proxy["Red Docker externa «proxy»"]
            NPM[npm<br/>:80 / :443 publicados]
            L[milamp<br/>:80 interno]
            OTROS[uptime-kuma · osticket ·<br/>portainer · casasir-web …]
        end
        V[(volumen milamp_milamp-datos<br/>/var/lib/mysql)]
    end

    U -->|1. resuelve| DNS
    U -->|2. HTTPS :443| FW --> NPM
    NPM -->|3. HTTP milamp:80| L
    L --- V
    HUB -.imagen.-> L
    NPM -.-> OTROS
```

| Elemento | Valor |
|---|---|
| Dominio | `lamp.casasir.es` (registro A en Nominalia) |
| IP pública | `79.137.76.223` (VPS sauron) |
| Puertos publicados en el host | Solo los de npm: 80 (HTTP → redirección) y 443 (HTTPS) |
| Puerto interno de milamp | 80 (Apache), **no publicado** |
| Red Docker | `proxy` (externa, compartida con npm) |
| Certificado | Let's Encrypt, emitido y renovado por npm |

## 3. Flujo de una petición

```mermaid
sequenceDiagram
    autonumber
    participant N as Navegador
    participant P as npm (443)
    participant A as Apache (milamp:80)
    participant PHP as PHP (mod_php)
    participant DB as MariaDB (localhost)

    N->>P: GET https://lamp.casasir.es/
    P->>P: Termina TLS (Let's Encrypt)
    P->>A: GET / (HTTP por la red proxy)
    A->>PHP: Ejecuta /var/www/milamp/index.php
    PHP->>DB: SELECT VERSION() · INSERT visita · SELECT servicios
    DB-->>PHP: Filas
    PHP-->>A: HTML
    A-->>P: 200 OK
    P-->>N: 200 OK (HTTPS)
```

## 4. Imagen y contenedor

```mermaid
flowchart LR
    subgraph img["Imagen guillermoogallego/milamp:1.0"]
        D[debian:trixie-slim] --> AP[apache2 + milamp.conf<br/>000-default borrado]
        D --> PH[libapache2-mod-php + php-mysql]
        D --> MB[mariadb-server]
        D --> C[curl para el HEALTHCHECK]
        S[iniciar-milamp.sh] -.1. arranca.-> MB
        S -.2. crea BD y usuario.-> MB
        S -.3. primer plano.-> AP
        W[web/index.php] --> AP
    end
```

| Fichero (`imagen/`) | Función |
|---|---|
| `Dockerfile` | Parte de `debian:trixie-slim`, instala Apache, PHP, MariaDB y curl, borra el sitio `000-default` y activa `milamp.conf` y `milamp-servername.conf`. Declara el volumen `/var/lib/mysql`, el puerto 80 y un `HEALTHCHECK` que pide `/version.txt` cada 30 s |
| `iniciar-milamp.sh` | Punto de entrada: exige `MILAMP_DB_PASS`, inicializa MariaDB si el volumen está vacío, la arranca, crea la base de datos y el usuario `milamp`, carga `milamp.sql` y deja Apache en primer plano. Con `docker stop` para Apache y MariaDB de forma ordenada |
| `milamp.conf` | VirtualHost con `DocumentRoot /var/www/milamp`; pasa a PHP `MILAMP_DB_PASS` y `MILAMP_VERSION` (`PassEnv`) y prohíbe servir ficheros `.sql` |
| `milamp.sql` | Tablas y datos; se ejecuta en cada arranque, pero solo crea lo que no existe |
| `web/index.php` | La aplicación |
| `.dockerignore` | Deja fuera del contexto de construcción el Dockerfile y los .md |

En sauron, `docker-compose.yaml` solo define el contenedor `milamp`, la variable `MILAMP_DB_PASS` (leída del fichero `.env` de la carpeta), el volumen `milamp-datos` y la red `proxy`.

## 5. Modelo de datos

Base de datos `milamp`, usuario `milamp` (solo con permisos sobre esa base de datos; root solo entra por el socket local, sin contraseña).

```mermaid
erDiagram
    SERVICIOS {
        INT id PK
        VARCHAR nombre "p. ej. Uptime Kuma"
        VARCHAR url "https://ukuma.casasir.es"
        VARCHAR descripcion
    }
    VISITAS {
        INT id PK
        DATETIME fecha "por defecto, la hora actual"
    }
```

Las dos tablas son independientes: `SERVICIOS` es la lista de servicios de casasir.es que muestra la página y `VISITAS` guarda una fila por cada carga.

## 6. Persistencia

| Dato | Dónde vive | Persistente |
|---|---|---|
| Base de datos | Volumen `milamp_milamp-datos` (en el compose se llama `milamp-datos` y Docker le añade el nombre del proyecto) → `/var/lib/mysql` | Sí, sobrevive a `docker compose down` y a cambiar de imagen |
| Código web | Dentro de la imagen (`/var/www/milamp`) | Se regenera con cada versión de la imagen (está versionado en Git, en `imagen/`) |
| Contraseña | `.env` en `~/stacks/milamp` | Sí, **nunca** se sube a Git (`.gitignore`) |

Las copias de seguridad se hacen con `mariadb-dump` (ver [deployment.md › Copias de seguridad](deployment.md#9-copias-de-seguridad)).

## 7. Decisiones de arquitectura (resumen)

El detalle está en la base de conocimiento (BookStack, estante *Arquitectura y Diseño*). Aquí solo se enlazan, para no duplicar información:

| ADR | Decisión |
|---|---|
| ADR-001 | LAMP en un único contenedor (monolito) en lugar de microservicios |
| ADR-002 | Publicación solo a través de npm; el contenedor no publica puertos |
| ADR-003 | Documentación técnica en el repositorio (Docs as Code) y bitácora en BookStack / runbooks en Wiki.js |
