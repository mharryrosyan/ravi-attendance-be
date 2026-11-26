<?php
// Run once inside a disposable, uninstalled sandbox container. Secrets arrive via stdin.
require __DIR__ . '/../src/vendor/autoload.php';
use Symfony\Component\Yaml\Yaml;
[$root, $app, $admin] = explode(' ', trim(fgets(STDIN)));
foreach ([$root, $app, $admin] as $value) {
    if (!preg_match('/^[0-9a-f]{48}$/D', $value)) { exit(2); }
}
$file = __DIR__ . '/../installer/cli_install_config.yaml';
$config = Yaml::parseFile($file);
$config['database'] = array_merge($config['database'], [
    'hostName' => 'db', 'databaseName' => 'attendance', 'privilegedDatabasePassword' => $root,
    'useSameDbUserForOrangeHRM' => 'n', 'orangehrmDatabaseUser' => 'attendance_app', 'orangehrmDatabasePassword' => $app,
]);
$config['admin']['adminPassword'] = 'At!' . $admin;
$config['admin']['registrationConsent'] = false;
$config['organization']['name'] = 'Attendance Sandbox';
$config['instance']['baseUrl'] = 'http://127.0.0.1:18743/attendance/index.php';
umask(0077);
file_put_contents($file, Yaml::dump($config));
require __DIR__ . '/../installer/cli_install.php';
if (!file_exists(__DIR__ . '/../lib/confs/Conf.php')) { exit(1); }
