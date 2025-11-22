<?php
// DIAGNÓSTICO – valida caminho, includes e conexão PDO
header('Content-Type: text/plain; charset=utf-8');
echo "== DIAGNÓSTICO NFe ==\n";

$OUTSIDE_BASE = '/home/u801213482/fiscal'; // ajuste se necessário
$logFile = rtrim($OUTSIDE_BASE,'/').'/storage/logs/diag_nfe.log';
@mkdir(dirname($logFile), 0775, true);

function ok($m){ echo "[OK] $m\n"; }
function fail($m){ echo "[ERRO] $m\n"; }

register_shutdown_function(function() use($logFile){
  $e = error_get_last();
  if ($e && in_array($e['type'], [E_ERROR,E_PARSE,E_CORE_ERROR,E_COMPILE_ERROR])){
    file_put_contents($logFile, "[FATAL] {$e['message']} in {$e['file']}:{$e['line']}\n", FILE_APPEND);
  }
});

try{
  $base = realpath($OUTSIDE_BASE);
  if(!$base){ fail("Pasta fiscal inválida: $OUTSIDE_BASE"); exit; }
  ok("Pasta fiscal: $base");

  $f1 = $base.'/config/bootstrap.php';
  $f2 = $base.'/conexao/Conexao.php';
  $f3 = $base.'/config/nfe_config.php';

  foreach ([$f1,$f2,$f3] as $f){
    if(!is_file($f)){ fail("Arquivo ausente: $f"); exit; }
    ok("Encontrado: $f");
  }

  require_once $f1; ok("bootstrap.php incluído");
  require_once $f2; ok("Conexao.php incluído");
  $cfg = require $f3;
  if(!is_array($cfg)) { fail("nfe_config.php não retornou array"); exit; }
 

  if(!class_exists('Conexao')){ fail("Classe Conexao não existe após include"); exit; }
  $pdo = Conexao::getConexao();
  ok("Conexao::getConexao() OK – driver=".($pdo->getAttribute(PDO::ATTR_DRIVER_NAME)));

  $r = $pdo->query("SELECT 1")->fetchColumn();
  ok("Query SELECT 1 => ".$r);

  echo "\nTudo certo até aqui. Se a página nfe_emitir.php ainda cai em 500, veja logs em:\n$logFile\n";
}catch(Throwable $e){
  fail($e->getMessage());
  file_put_contents($logFile, "[EXCEPTION] ".$e, FILE_APPEND);
}
