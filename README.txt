AUTONEX • Pacote DENTRO do public_html

Arquivos:
- config/config_local.php    (apontar $OUTSIDE_BASE para /home/SEU_USUARIO/autonex_outside_v2)
- index.php                  (roteador mínimo; acesse ?r=adm/nfe)
- helpers/auth.php           (require_admin)
- helpers/csrf.php           (CSRF)
- view/adm/nfe_emitir.php    (telas simples para criar registro de NF-e e Devolução)
- api/nfe/autorizar.php      (POST: serie, id_venda? valor_total?)
- api/nfe/devolucao.php      (POST: serie, ref_chave_nfe, valor_total)
- api/nfe/.htaccess          (impede listagem)

Fluxo:
1) Ajuste config/config_local.php com seu caminho real do "outside".
2) Faça login como admin (garanta $_SESSION['tipo']='admin').
3) Acesse /index.php?r=adm/nfe
4) Gere registros. (Próxima etapa: integrar autorização SEFAZ)