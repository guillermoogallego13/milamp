-- milamp.sql - tablas y datos de la base de datos milamp (P12, apartado 8)
-- Lo ejecuta iniciar-milamp.sh en cada arranque: solo crea lo que no existe.

-- Servicios que tenemos publicados en casasir.es
CREATE TABLE IF NOT EXISTS servicios (
    id          INT PRIMARY KEY,
    nombre      VARCHAR(40)  NOT NULL,
    url         VARCHAR(100) NOT NULL,
    descripcion VARCHAR(150) NOT NULL
);

INSERT IGNORE INTO servicios (id, nombre, url, descripcion) VALUES
    (1, 'Nginx Proxy Manager', 'https://npm.casasir.es',       'Proxy inverso con certificados SSL de Let''s Encrypt'),
    (2, 'Uptime Kuma',         'https://ukuma.casasir.es',     'Monitorización de los servicios'),
    (3, 'osTicket',            'https://osticket.casasir.es',  'Gestión de incidencias'),
    (4, 'Portainer',           'https://portainer.casasir.es', 'Gestión de Docker desde la web'),
    (5, 'milamp',              'https://lamp.casasir.es',      'Esta web: Apache, PHP y MariaDB en un contenedor');

-- Contador de visitas: una fila por cada vez que se carga la página
CREATE TABLE IF NOT EXISTS visitas (
    id    INT AUTO_INCREMENT PRIMARY KEY,
    fecha DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);
