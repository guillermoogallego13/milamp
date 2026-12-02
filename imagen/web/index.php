<?php
// index.php - página de milamp (P12, apartado 8)
// Muestra las versiones de Apache, PHP y MariaDB, los servicios de la tabla
// servicios y cuenta las visitas en la tabla visitas.

$version_apache = apache_get_version();
$version_php    = PHP_VERSION;
$version_lamp   = getenv('MILAMP_VERSION') ?: '?';
$version_db     = 'sin conexión';
$servicios      = [];
$visitas        = 0;
$error          = '';

try {
    $db = new mysqli('localhost', 'milamp', getenv('MILAMP_DB_PASS'), 'milamp');
    $db->set_charset('utf8mb4');
    $version_db = $db->query('SELECT VERSION()')->fetch_row()[0];
    $db->query('INSERT INTO visitas () VALUES ()');
    $visitas   = $db->query('SELECT COUNT(*) FROM visitas')->fetch_row()[0];
    $servicios = $db->query('SELECT nombre, url, descripcion FROM servicios ORDER BY id')->fetch_all(MYSQLI_ASSOC);
    $db->close();
} catch (mysqli_sql_exception $e) {
    $error = 'No se puede conectar con MariaDB: ' . $e->getMessage();
}

function h($t) { return htmlspecialchars($t, ENT_QUOTES, 'UTF-8'); }
?>
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>milamp · CasAsir</title>
<style>
  body  { font-family: Arial, sans-serif; background: #f4f6f9; color: #1f2d3d; margin: 0; }
  main  { max-width: 760px; margin: 40px auto; padding: 0 16px; }
  h1    { color: #1f4e79; margin-bottom: 4px; }
  p.sub { color: #595959; margin-top: 0; }
  table { border-collapse: collapse; width: 100%; background: #fff; margin: 16px 0; }
  th, td { border: 1px solid #d0d7de; padding: 8px 10px; text-align: left; }
  th    { background: #dbe8f5; width: 30%; }
  .error { background: #fde2e1; border: 1px solid #e5534b; padding: 10px; }
  a     { color: #1f4e79; }
</style>
</head>
<body>
<main>
  <h1>milamp</h1>
  <p class="sub">LAMP de Guillermo en un contenedor: Linux (Debian), Apache, MariaDB y PHP</p>

  <table>
    <tr><th>Imagen</th><td>guillermoogallego/milamp <?= h($version_lamp) ?></td></tr>
    <tr><th>Apache</th><td><?= h($version_apache) ?></td></tr>
    <tr><th>PHP</th><td><?= h($version_php) ?></td></tr>
    <tr><th>MariaDB</th><td><?= h($version_db) ?></td></tr>
    <tr><th>Visitas</th><td><?= h($visitas) ?></td></tr>
  </table>

<?php if ($error): ?>
  <p class="error"><?= h($error) ?></p>
<?php else: ?>
  <h2>Servicios de casasir.es (tabla servicios de MariaDB)</h2>
  <table>
    <tr><th>Servicio</th><th>Descripción</th></tr>
<?php foreach ($servicios as $s): ?>
    <tr><td><a href="<?= h($s['url']) ?>"><?= h($s['nombre']) ?></a></td><td><?= h($s['descripcion']) ?></td></tr>
<?php endforeach; ?>
  </table>
<?php endif; ?>
</main>
</body>
</html>
