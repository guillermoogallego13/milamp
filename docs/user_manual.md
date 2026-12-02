# Manual de usuario y resolución de problemas

[← Volver al README](../README.md)

## 1. Acceso

| Quién | Cómo |
|---|---|
| Usuario final | Navegador → **https://lamp.casasir.es** (no necesita credenciales) |
| Administrador | SSH a sauron como `guillermo` (alias `ssh sauron-guillermo` del `~/.ssh/config` del PC) y gestión con `docker compose` en `~/stacks/milamp` |

## 2. Qué muestra la aplicación

La página principal de milamp muestra:

1. Las **versiones** de Apache, PHP, MariaDB y de la propia imagen milamp. Que aparezca la versión de MariaDB demuestra que PHP conecta con la base de datos.
2. La **lista de servicios de casasir.es** (npm, Uptime Kuma, osTicket, Portainer y la propia milamp) con su enlace, leída de la tabla `servicios`.
3. El **contador de visitas**: cada carga inserta una fila en la tabla `visitas` y se muestra el total.

Si los tres bloques aparecen, la pila LAMP completa funciona. Si la base de datos falla, la página lo dice con el mensaje *No se puede conectar con MariaDB*.

## 3. Resolución de problemas (*troubleshooting*)

### Comandos de diagnóstico

```bash
cd ~/stacks/milamp
docker compose ps
docker logs --tail 30 milamp
docker inspect --format '{{.State.Health.Status}}' milamp
docker exec milamp apachectl -t
docker exec milamp mariadb -e "SELECT COUNT(*) FROM milamp.visitas;"
docker network inspect proxy --format '{{range .Containers}}{{.Name}} {{end}}'
```

### Problemas frecuentes

| Síntoma | Causa probable | Solución |
|---|---|---|
| **502 Bad Gateway** en `lamp.casasir.es` | El contenedor está parado o no está en la red `proxy` | `docker compose up -d` y comprobar que `milamp` aparece en `docker network inspect proxy` |
| npm no consigue emitir el certificado | El registro A no apunta todavía a `79.137.76.223` o no ha propagado | `nslookup lamp.casasir.es 8.8.8.8`; esperar y repetir la solicitud |
| El contenedor se para nada más arrancar y el log dice *Falta la variable MILAMP_DB_PASS* | No existe el `.env` o no tiene la variable | `cp milamp.env.ejemplo .env`, poner la contraseña y `docker compose up -d` |
| El log dice *milamp: MariaDB no arranca* | El volumen de datos está dañado o lleno | `docker logs milamp`; comprobar el espacio con `df -h`; como último recurso, restaurar una copia en un volumen nuevo |
| La página dice *No se puede conectar con MariaDB* | Contraseña distinta entre `.env` y la base de datos | Revisar `.env` y recrear con `docker compose up -d --force-recreate`: el script de arranque vuelve a fijar la contraseña del usuario `milamp` en cada arranque |
| `docker compose ps` muestra `unhealthy` | Apache no responde a `/version.txt` | `docker exec milamp apachectl -t` y `docker logs milamp`; reiniciar con `docker compose restart` |
| `docker compose` dice *network proxy declared as external, but could not be found* | Servidor nuevo sin la red de npm | `docker network create proxy` |
| `git push` responde *Permission denied (publickey)* | La llave SSH de sauron no está añadida en GitHub | Añadir `~/.ssh/github-sauron.pub` en GitHub › Settings › SSH and GPG keys y probar `ssh -T git@github.com` |

### Dónde registrar una incidencia

Las incidencias resueltas se anotan en la base de conocimiento (BookStack › *Incidencias y Mantenimiento* › *Registro de errores*) y, si son graves, con un *post-mortem* en Wiki.js. Si la solución cambia algún procedimiento, se actualiza **también** esta página del repositorio.
