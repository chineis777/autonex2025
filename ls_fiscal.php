<?php
header('Content-Type: text/plain; charset=utf-8');

$try = [
  '/home/u801213482/fiscal/config',
  realpath(__DIR__.'/../../../fiscal/config'),
  realpath(__DIR__.'/../../../../fiscal/config'),
];

$try = array_values(array_unique(array_filter($try)));

echo "open_basedir: ".(ini_get('open_basedir') ?: '(vazio)')."\n\n";

foreach ($try as $dir){
  echo "== Listando: $dir ==\n";
  if (!is_dir($dir)){ echo "  (não é diretório)\n\n"; continue; }
  $h = opendir($dir);
  if (!$h){ echo "  (sem permissão/open_basedir?)\n\n"; continue; }
  while(false !== ($f = readdir($h))){
    if ($f === '.' || $f === '..') continue;
    $p = $dir.'/'.$f;
    $perm = substr(sprintf('%o', @fileperms($p)), -3);
    echo sprintf("  %s  %s\n", $perm ?: '---', $f);
  }
  closedir($h);
  echo "\n";
}
