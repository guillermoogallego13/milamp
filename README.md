# milamp · LAMP propio en contenedor

Aplicación LAMP (**L**inux + **A**pache + **M**ariaDB + **P**HP) empaquetada en una **imagen Docker propia**, [`guillermoogallego/milamp:1.0`](https://hub.docker.com/r/guillermoogallego/milamp), y desplegada en el VPS **sauron** (OVH, Debian 13) detrás de **Nginx Proxy Manager**, publicada con HTTPS en:

> 🌐 **https://lamp.casasir.es**

Proyecto de 2º CFGS ASIR (IES Politécnico Jesús Marín, curso 26/27). Creado en la P12 («SRI & SAD, qué bonita unión») y documentado siguiendo la filosofía *Docs as Code* en la PI-1.

---

## Visión general

```mermaid
flowchart LR
    U([Usuario<br/>navegador]) -->|HTTPS 443| NPM[npm<br/>Nginx Proxy Manager]
    NPM -->|HTTP 80<br/>red proxy| L[milamp<br/>Apache + PHP + MariaDB]
    L --- V[(volumen<br/>milamp-datos)]
    H[(Docker Hub<br/>guillermoogallego/milamp:1.0)] -.docker compose pull.-> L
```

El contenedor `milamp` no publica ningún puerto en el VPS: solo es alcanzable a través de npm por la red Docker `proxy`, que es quien termina el TLS con un certificado de Let's Encrypt. La página muestra las versiones de Apache, PHP y MariaDB, la lista de servicios publicados en casasir.es (leída de la base de datos) y un contador de visitas.

## Tecnologías

| Capa | Tecnología | Detalle |
|---|---|---|
| Sistema base de la imagen | Debian 13 (trixie) | `debian:trixie-slim` |
| Servidor web | Apache HTTP Server 2.4 | sitio propio `milamp.conf` (el `000-default` se borra) |
| Lenguaje | PHP + `libapache2-mod-php` + `php-mysql` | paquetes de Debian |
| Base de datos | MariaDB | paquete `mariadb-server`, dentro del mismo contenedor |
| Imagen | `guillermoogallego/milamp:1.0` | publicada en Docker Hub, con `HEALTHCHECK` |
| Contenedores | Docker Engine + Docker Compose v2 | stack `docker-compose.yaml` |
| Proxy inverso / TLS | Nginx Proxy Manager + Let's Encrypt | proxy host `lamp.casasir.es` → `milamp:80` |
| Host | VPS OVH VPS-2 «sauron» | Debian 13, IP 79.137.76.223 |

## Documentación completa

| Documento | Contenido |
|---|---|
| [docs/architecture.md](docs/architecture.md) | Arquitectura, esquema de red y contenedor, modelo de datos |
| [docs/deployment.md](docs/deployment.md) | Despliegue paso a paso desde cero y construcción de la imagen |
| [docs/user_manual.md](docs/user_manual.md) | Manual de uso y resolución de problemas (*troubleshooting*) |

También publicada en GitBook, sincronizada con este repositorio.

## Despliegue rápido

```bash
git clone git@github.com:guillermoogallego13/milamp.git ~/stacks/milamp
cd ~/stacks/milamp
cp milamp.env.ejemplo .env      # poner la contraseña real
docker compose up -d
```

La guía completa (DNS, npm, certificado, comprobaciones) está en [docs/deployment.md](docs/deployment.md).

## Estructura del repositorio

```text
milamp/
├── README.md              ← esta portada
├── SUMMARY.md             ← índice para GitBook
├── .gitbook.yaml          ← portada e índice para GitBook
├── gitbook-docs.yaml      ← estructura del sitio para GitBook Git Sync
├── .gitignore             ← evita subir .env (secretos) y las copias
├── docker-compose.yaml    ← stack que despliega milamp en sauron
├── milamp.env.ejemplo     ← plantilla del .env (sin la contraseña)
├── imagen/                ← código de la imagen guillermoogallego/milamp
│   ├── Dockerfile
│   ├── .dockerignore
│   ├── iniciar-milamp.sh  ← arranque: MariaDB + Apache
│   ├── milamp.conf        ← VirtualHost de Apache
│   ├── milamp.sql         ← tablas servicios y visitas
│   └── web/index.php      ← la aplicación
└── docs/
    ├── architecture.md
    ├── deployment.md
    └── user_manual.md
```

## Autor

**Guillermo Gallego López** · GitHub [@guillermoogallego13](https://github.com/guillermoogallego13) · Docker Hub [guillermoogallego](https://hub.docker.com/u/guillermoogallego)
