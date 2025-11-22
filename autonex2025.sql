-- phpMyAdmin SQL Dump
-- version 5.2.2
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1:3306
-- Tempo de geração: 22/11/2025 às 01:08
-- Versão do servidor: 11.8.3-MariaDB-log
-- Versão do PHP: 7.2.34

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Banco de dados: `u801213482_autoitu`
--

-- --------------------------------------------------------

--
-- Estrutura para tabela `boletos`
--

CREATE TABLE `boletos` (
  `id` bigint(20) NOT NULL,
  `firm_id` bigint(20) NOT NULL,
  `titulo` varchar(160) NOT NULL,
  `linha_digitavel` varchar(120) DEFAULT NULL,
  `valor` decimal(12,2) NOT NULL,
  `vencimento` date NOT NULL,
  `status` enum('pendente','pago','cancelado') NOT NULL DEFAULT 'pendente',
  `anexo_url` varchar(255) DEFAULT NULL,
  `criado_em` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `caixa_mov`
--

CREATE TABLE `caixa_mov` (
  `id` int(11) NOT NULL,
  `sessao_id` int(11) DEFAULT NULL,
  `data` datetime NOT NULL DEFAULT current_timestamp(),
  `tipo` enum('entrada','saida') NOT NULL,
  `origem` enum('PDV','Recebimento','Ajuste','Pagamento') NOT NULL,
  `ref_id` int(11) DEFAULT NULL,
  `descricao` varchar(255) DEFAULT NULL,
  `valor` decimal(12,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `caixa_sessao`
--

CREATE TABLE `caixa_sessao` (
  `id` int(11) NOT NULL,
  `usuario_id` int(11) DEFAULT NULL,
  `data_abertura` datetime NOT NULL DEFAULT current_timestamp(),
  `valor_abertura` decimal(12,2) NOT NULL DEFAULT 0.00,
  `data_fechamento` datetime DEFAULT NULL,
  `valor_fechamento` decimal(12,2) DEFAULT NULL,
  `observacao` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `Carros`
--

CREATE TABLE `Carros` (
  `id` int(11) NOT NULL,
  `marca` varchar(100) NOT NULL,
  `modelo` varchar(100) NOT NULL,
  `versao` varchar(255) NOT NULL,
  `ano` int(11) NOT NULL,
  `motor` varchar(50) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `carros`
--

CREATE TABLE `carros` (
  `id` int(11) NOT NULL,
  `marca` varchar(255) NOT NULL,
  `modelo` varchar(255) NOT NULL,
  `ano` int(11) NOT NULL,
  `placa` varchar(10) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `Carros_Pecas`
--

CREATE TABLE `Carros_Pecas` (
  `id` int(11) NOT NULL,
  `carro_id` int(11) NOT NULL,
  `peca_id` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Acionadores `Carros_Pecas`
--
DELIMITER $$
CREATE TRIGGER `trg_carros_pecas_after_delete` AFTER DELETE ON `Carros_Pecas` FOR EACH ROW BEGIN
  DELETE FROM product_applications
  WHERE carro_id = OLD.carro_id
    AND peca_id = OLD.peca_id
    AND fonte = 'Carros_Pecas';
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_carros_pecas_after_insert` AFTER INSERT ON `Carros_Pecas` FOR EACH ROW BEGIN
  -- somente se houver peça associada
  IF NEW.peca_id IS NOT NULL THEN
    INSERT INTO product_applications
      (marca, modelo, versao, ano_ini, ano_fim, motor, carro_id, peca_id, peca_codigo, peca_nome, estoque, relevancia, fonte, observacao, atualizado_em)
    SELECT
      COALESCE(c.marca,''),
      COALESCE(c.modelo,''),
      COALESCE(c.versao,''),
      COALESCE(c.ano, NULL),
      COALESCE(c.ano, NULL),
      COALESCE(c.motor,''),
      NEW.carro_id,
      NEW.peca_id,
      COALESCE(p.cod_peca,''),
      COALESCE(p.nome,''),
      COALESCE(p.estoque,0),
      5,
      'Carros_Pecas',
      NULL,
      NOW()
    FROM Carros c LEFT JOIN Pecas p ON p.id = NEW.peca_id
    WHERE c.id = NEW.carro_id
    ON DUPLICATE KEY UPDATE
      peca_id = VALUES(peca_id),
      peca_codigo = VALUES(peca_codigo),
      peca_nome = VALUES(peca_nome),
      estoque = VALUES(estoque),
      relevancia = GREATEST(COALESCE(relevancia,0), VALUES(relevancia)),
      atualizado_em = NOW();
  END IF;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_carros_pecas_after_update` AFTER UPDATE ON `Carros_Pecas` FOR EACH ROW BEGIN
  -- se mudou a peça ou carro, remove a antiga origem
  IF OLD.carro_id IS NOT NULL AND OLD.peca_id IS NOT NULL THEN
    DELETE FROM product_applications
    WHERE carro_id = OLD.carro_id
      AND peca_id = OLD.peca_id
      AND fonte = 'Carros_Pecas';
  END IF;

  -- insere/atualiza com os dados novos (se ainda existe nova peca_id)
  IF NEW.peca_id IS NOT NULL THEN
    INSERT INTO product_applications
      (marca, modelo, versao, ano_ini, ano_fim, motor, carro_id, peca_id, peca_codigo, peca_nome, estoque, relevancia, fonte, observacao, atualizado_em)
    SELECT
      COALESCE(c.marca,''),
      COALESCE(c.modelo,''),
      COALESCE(c.versao,''),
      COALESCE(c.ano, NULL),
      COALESCE(c.ano, NULL),
      COALESCE(c.motor,''),
      NEW.carro_id,
      NEW.peca_id,
      COALESCE(p.cod_peca,''),
      COALESCE(p.nome,''),
      COALESCE(p.estoque,0),
      5,
      'Carros_Pecas',
      NULL,
      NOW()
    FROM Carros c LEFT JOIN Pecas p ON p.id = NEW.peca_id
    WHERE c.id = NEW.carro_id
    ON DUPLICATE KEY UPDATE
      peca_id = VALUES(peca_id),
      peca_codigo = VALUES(peca_codigo),
      peca_nome = VALUES(peca_nome),
      estoque = VALUES(estoque),
      relevancia = GREATEST(COALESCE(relevancia,0), VALUES(relevancia)),
      atualizado_em = NOW();
  END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura para tabela `carteira_mov`
--

CREATE TABLE `carteira_mov` (
  `id` int(11) NOT NULL,
  `id_usuario` int(11) NOT NULL,
  `tipo` enum('credito','debito','ajuste','transfer_in','transfer_out') NOT NULL,
  `valor` decimal(10,2) NOT NULL,
  `descricao` varchar(255) DEFAULT NULL,
  `ref_tabela` varchar(50) DEFAULT NULL,
  `ref_id` int(11) DEFAULT NULL,
  `competencia` char(7) DEFAULT NULL,
  `criado_em` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `clientes`
--

CREATE TABLE `clientes` (
  `id` int(11) NOT NULL,
  `nome` varchar(255) NOT NULL,
  `email` varchar(255) DEFAULT NULL,
  `telefone` varchar(20) DEFAULT NULL,
  `carteira_saldo` decimal(10,2) NOT NULL DEFAULT 0.00,
  `endereco` varchar(255) DEFAULT NULL,
  `cpf_cnpj` varchar(20) DEFAULT NULL,
  `id_usuario` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `clientes_carros`
--

CREATE TABLE `clientes_carros` (
  `id` int(11) NOT NULL,
  `user_id` int(11) NOT NULL,
  `apelido` varchar(100) DEFAULT NULL,
  `placa` varchar(10) DEFAULT NULL,
  `marca` varchar(255) NOT NULL,
  `modelo` varchar(255) NOT NULL,
  `versao` varchar(255) DEFAULT NULL,
  `ano` int(11) DEFAULT NULL,
  `motor` varchar(50) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `clientes_veiculos`
--

CREATE TABLE `clientes_veiculos` (
  `id` int(11) NOT NULL,
  `cliente_id` int(11) NOT NULL,
  `carro_id` int(11) DEFAULT NULL,
  `placa` varchar(8) NOT NULL,
  `apelido` varchar(60) DEFAULT NULL,
  `firm_id` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `cliente_veiculos`
--

CREATE TABLE `cliente_veiculos` (
  `id` int(11) NOT NULL,
  `cliente_id` int(11) NOT NULL,
  `placa` varchar(10) NOT NULL,
  `marca` varchar(100) DEFAULT NULL,
  `modelo` varchar(100) DEFAULT NULL,
  `ano` varchar(10) DEFAULT NULL,
  `motor` varchar(50) DEFAULT NULL,
  `oficina_id` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `contas_mecanico`
--

CREATE TABLE `contas_mecanico` (
  `id` int(11) NOT NULL,
  `id_mecanico` int(11) NOT NULL,
  `descricao` varchar(255) NOT NULL,
  `valor` decimal(10,2) NOT NULL,
  `forma_pagamento` varchar(50) DEFAULT NULL,
  `status` varchar(50) DEFAULT 'Em aberto',
  `data_criacao` datetime DEFAULT current_timestamp(),
  `data_pagamento` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `contas_pagar`
--

CREATE TABLE `contas_pagar` (
  `id` int(11) NOT NULL,
  `fornecedor_nome` varchar(255) DEFAULT NULL,
  `descricao` text DEFAULT NULL,
  `cnpj` varchar(20) DEFAULT NULL,
  `valor_total` decimal(10,2) DEFAULT NULL,
  `data_emissao` date DEFAULT NULL,
  `data_vencimento` date DEFAULT NULL,
  `paga` tinyint(1) DEFAULT 0,
  `data_pagamento` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `contas_pagar_admin`
--

CREATE TABLE `contas_pagar_admin` (
  `id` int(11) NOT NULL,
  `id_fornecedor` int(11) DEFAULT NULL,
  `nome_fornecedor` varchar(255) DEFAULT NULL,
  `descricao` varchar(255) DEFAULT NULL,
  `cnpj` varchar(20) DEFAULT NULL,
  `valor_total` decimal(10,2) DEFAULT NULL,
  `data_emissao` date DEFAULT NULL,
  `data_vencimento` date DEFAULT NULL,
  `paga` tinyint(4) DEFAULT 0,
  `data_pagamento` datetime DEFAULT NULL,
  `criado_por` int(11) DEFAULT NULL,
  `id_usuario` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `contas_receber`
--

CREATE TABLE `contas_receber` (
  `id` int(11) NOT NULL,
  `id_cliente` int(11) NOT NULL,
  `id_usuario` int(11) DEFAULT NULL,
  `descricao` varchar(255) NOT NULL,
  `valor` decimal(10,2) NOT NULL,
  `vencimento` date NOT NULL,
  `status` enum('pendente','pago') DEFAULT 'pendente',
  `data_pagamento` date DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `cupons`
--

CREATE TABLE `cupons` (
  `id` int(11) NOT NULL,
  `codigo` varchar(50) NOT NULL,
  `descricao` varchar(255) DEFAULT NULL,
  `desconto_percentual` decimal(5,2) NOT NULL DEFAULT 0.00,
  `validade` date DEFAULT NULL,
  `limite_uso` int(11) DEFAULT NULL,
  `usos_consumidos` int(11) NOT NULL DEFAULT 0,
  `ativo` tinyint(1) DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `cupons_pecas`
--

CREATE TABLE `cupons_pecas` (
  `id` int(11) NOT NULL,
  `cupom_id` int(11) NOT NULL,
  `peca_id` int(11) NOT NULL,
  `preco_promocional` decimal(10,2) DEFAULT NULL,
  `desconto_percentual` decimal(5,2) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `cupons_usos`
--

CREATE TABLE `cupons_usos` (
  `id` int(11) NOT NULL,
  `cupom_id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `pedido_id` int(11) DEFAULT NULL,
  `total_desconto` decimal(10,2) DEFAULT 0.00,
  `usado_em` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `features`
--

CREATE TABLE `features` (
  `slug` varchar(60) NOT NULL,
  `nome` varchar(120) NOT NULL,
  `descricao` varchar(255) DEFAULT NULL,
  `ativo` tinyint(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `firms`
--

CREATE TABLE `firms` (
  `id` bigint(20) NOT NULL,
  `nome` varchar(140) NOT NULL,
  `tipo` enum('autopecas','oficina') NOT NULL,
  `logo_url` varchar(255) DEFAULT NULL,
  `tema` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`tema`)),
  `plano` enum('starter','pro','enterprise') NOT NULL DEFAULT 'starter',
  `ativo` tinyint(1) NOT NULL DEFAULT 1,
  `criado_em` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `firm_marketing`
--

CREATE TABLE `firm_marketing` (
  `id` bigint(20) NOT NULL,
  `firm_id` bigint(20) NOT NULL,
  `asset_id` bigint(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `firm_subscriptions`
--

CREATE TABLE `firm_subscriptions` (
  `id` bigint(20) NOT NULL,
  `firm_id` bigint(20) NOT NULL,
  `plano` enum('starter','pro','enterprise') NOT NULL,
  `seats` int(11) NOT NULL DEFAULT 3,
  `os_quota` int(11) NOT NULL DEFAULT 100,
  `ia_quota` int(11) NOT NULL DEFAULT 1000,
  `status` enum('trial','ativa','suspensa','cancelada') NOT NULL DEFAULT 'trial',
  `renovacao` date DEFAULT NULL,
  `criado_em` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `formas_pagamento`
--

CREATE TABLE `formas_pagamento` (
  `id` int(11) NOT NULL,
  `nome` varchar(50) NOT NULL,
  `ativo` tinyint(1) DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `fornecedores_admin`
--

CREATE TABLE `fornecedores_admin` (
  `id` int(11) NOT NULL,
  `usuario_id` int(11) DEFAULT NULL,
  `nome` varchar(255) NOT NULL,
  `cnpj` varchar(20) DEFAULT NULL,
  `telefone` varchar(20) DEFAULT NULL,
  `email` varchar(100) DEFAULT NULL,
  `endereco` text DEFAULT NULL,
  `criado_em` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `fotos_veiculo`
--

CREATE TABLE `fotos_veiculo` (
  `id` int(11) NOT NULL,
  `id_veiculo` int(11) NOT NULL,
  `url` varchar(255) NOT NULL,
  `ordem` int(11) DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `grupo`
--

CREATE TABLE `grupo` (
  `id` int(11) NOT NULL,
  `nome` varchar(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `invites`
--

CREATE TABLE `invites` (
  `id` bigint(20) NOT NULL,
  `firm_id` bigint(20) DEFAULT NULL,
  `role_slug` varchar(40) NOT NULL,
  `code` varchar(12) NOT NULL,
  `expires_at` datetime DEFAULT NULL,
  `used_by` bigint(20) DEFAULT NULL,
  `criado_em` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `itens_nf_temp`
--

CREATE TABLE `itens_nf_temp` (
  `id` int(11) NOT NULL,
  `codigo_xml` varchar(50) DEFAULT NULL,
  `nome_xml` varchar(255) DEFAULT NULL,
  `quantidade` decimal(10,2) DEFAULT NULL,
  `valor_custo` decimal(10,2) DEFAULT NULL,
  `id_produto` int(11) DEFAULT NULL,
  `sessao` varchar(100) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `itens_pedido`
--

CREATE TABLE `itens_pedido` (
  `id` int(11) NOT NULL,
  `id_pedido` int(11) NOT NULL,
  `id_peca` int(11) NOT NULL,
  `nome_peca` varchar(100) NOT NULL,
  `valor` decimal(10,2) NOT NULL,
  `cod_peca` varchar(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `laudos`
--

CREATE TABLE `laudos` (
  `id` int(10) UNSIGNED NOT NULL,
  `os_id` int(10) UNSIGNED DEFAULT NULL,
  `perito_id` int(10) UNSIGNED NOT NULL,
  `cliente_nome` varchar(150) DEFAULT NULL,
  `placa` varchar(20) DEFAULT NULL,
  `chassi` varchar(50) DEFAULT NULL,
  `titulo` varchar(190) DEFAULT 'Laudo',
  `conteudo` longtext NOT NULL,
  `criado_em` datetime NOT NULL DEFAULT current_timestamp(),
  `atualizado_em` datetime DEFAULT NULL ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `laudos_log`
--

CREATE TABLE `laudos_log` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `os_id` int(11) NOT NULL,
  `usuario` varchar(120) DEFAULT NULL,
  `acao` enum('salvar','finalizar') NOT NULL,
  `quando` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `laudo_extra`
--

CREATE TABLE `laudo_extra` (
  `os_id` int(11) NOT NULL,
  `sintomas` text DEFAULT NULL,
  `diagnostico` text DEFAULT NULL,
  `pecas_json` longtext DEFAULT NULL,
  `prioridade` enum('baixa','media','alta','critica') DEFAULT 'media',
  `prazo_previsto` date DEFAULT NULL,
  `estimativa_total` decimal(12,2) DEFAULT NULL,
  `km_veiculo` int(11) DEFAULT NULL,
  `aprovacao` enum('pendente','aprovado','reprovado') DEFAULT 'pendente',
  `assinatura_url` varchar(255) DEFAULT NULL,
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `laudo_foto`
--

CREATE TABLE `laudo_foto` (
  `id` int(11) NOT NULL,
  `os_id` int(11) NOT NULL,
  `path` varchar(255) NOT NULL,
  `caption` varchar(255) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `leads`
--

CREATE TABLE `leads` (
  `id` int(11) NOT NULL,
  `id_veiculo` int(11) NOT NULL,
  `nome` varchar(120) NOT NULL,
  `telefone` varchar(30) NOT NULL,
  `email` varchar(120) DEFAULT NULL,
  `origem` varchar(40) DEFAULT 'site',
  `mensagem` text DEFAULT NULL,
  `quando` datetime DEFAULT current_timestamp(),
  `status` enum('novo','contatado','agendado','fechado','perdido') DEFAULT 'novo'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `leads_publico`
--

CREATE TABLE `leads_publico` (
  `id` int(11) NOT NULL,
  `nome` varchar(120) NOT NULL,
  `whats` varchar(20) NOT NULL,
  `utm_source` varchar(100) DEFAULT NULL,
  `utm_medium` varchar(100) DEFAULT NULL,
  `utm_campaign` varchar(100) DEFAULT NULL,
  `utm_content` varchar(100) DEFAULT NULL,
  `utm_term` varchar(100) DEFAULT NULL,
  `criado_em` datetime NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `linha`
--

CREATE TABLE `linha` (
  `id` int(11) NOT NULL,
  `nome` varchar(100) NOT NULL,
  `grupo_id` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `log_buscas`
--

CREATE TABLE `log_buscas` (
  `id` int(11) NOT NULL,
  `usuario_id` int(11) DEFAULT NULL,
  `termo` varchar(255) NOT NULL,
  `fonte` enum('busca_rapida','ia') NOT NULL,
  `nlp_json` text DEFAULT NULL,
  `resultados` int(11) DEFAULT 0,
  `criado_em` datetime NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `marcas`
--

CREATE TABLE `marcas` (
  `id` int(11) NOT NULL,
  `nome` varchar(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `marcas_pecas`
--

CREATE TABLE `marcas_pecas` (
  `id` int(11) NOT NULL,
  `nome` varchar(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `marketing_assets`
--

CREATE TABLE `marketing_assets` (
  `id` bigint(20) NOT NULL,
  `titulo` varchar(160) NOT NULL,
  `tipo` enum('imagem','video','pdf','texto','zip') NOT NULL,
  `url` varchar(255) NOT NULL,
  `tags` varchar(255) DEFAULT NULL,
  `criado_em` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `menu_items`
--

CREATE TABLE `menu_items` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `area` enum('adm','acesso','vendedor','public') NOT NULL DEFAULT 'acesso',
  `label` varchar(80) NOT NULL,
  `path` varchar(160) NOT NULL,
  `feature_slug` varchar(60) DEFAULT NULL,
  `icon` varchar(40) DEFAULT NULL,
  `ordem` int(11) NOT NULL DEFAULT 0,
  `ativo` tinyint(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `modelos`
--

CREATE TABLE `modelos` (
  `id` int(11) NOT NULL,
  `nome` varchar(255) NOT NULL,
  `marca_id` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `movimentacoes_estoque`
--

CREATE TABLE `movimentacoes_estoque` (
  `id` int(11) NOT NULL,
  `id_peca` int(11) NOT NULL,
  `id_usuario` int(11) NOT NULL,
  `tipo` enum('entrada','saida') NOT NULL,
  `quantidade` int(11) NOT NULL,
  `data` datetime DEFAULT current_timestamp(),
  `observacao` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `nfe`
--

CREATE TABLE `nfe` (
  `id` int(10) UNSIGNED NOT NULL,
  `cnpj_emitente` varchar(20) NOT NULL,
  `serie` varchar(10) NOT NULL DEFAULT '1',
  `numero` int(10) UNSIGNED NOT NULL,
  `ambiente` tinyint(1) NOT NULL DEFAULT 1 COMMENT '1=Homologação, 2=Produção',
  `data_emissao` datetime NOT NULL,
  `valor_total` decimal(15,2) NOT NULL DEFAULT 0.00,
  `status` varchar(40) NOT NULL DEFAULT 'gerada',
  `chave_nfe` char(44) DEFAULT NULL,
  `protocolo` varchar(50) DEFAULT NULL,
  `xml_assinado` text DEFAULT NULL,
  `xml_autorizado` text DEFAULT NULL,
  `motivo` varchar(255) DEFAULT NULL,
  `ref_chave_nfe` char(44) DEFAULT NULL COMMENT 'usado para devoluções',
  `id_venda` int(11) DEFAULT NULL,
  `id_usuario` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `nfe_eventos`
--

CREATE TABLE `nfe_eventos` (
  `id` int(10) UNSIGNED NOT NULL,
  `id_nfe` int(10) UNSIGNED NOT NULL,
  `tipo` varchar(40) NOT NULL COMMENT 'cancelamento, carta_correcao, inutilizacao',
  `protocolo` varchar(50) DEFAULT NULL,
  `descricao` varchar(255) DEFAULT NULL,
  `xml_evento` text DEFAULT NULL,
  `xml_retorno` text DEFAULT NULL,
  `criado_em` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `nfe_log`
--

CREATE TABLE `nfe_log` (
  `id` int(10) UNSIGNED NOT NULL,
  `acao` varchar(100) NOT NULL,
  `mensagem` text DEFAULT NULL,
  `criado_em` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `oficinas`
--

CREATE TABLE `oficinas` (
  `id` int(11) NOT NULL,
  `nome_fantasia` varchar(150) NOT NULL,
  `cnpj` varchar(18) DEFAULT NULL,
  `telefone` varchar(20) DEFAULT NULL,
  `whatsapp` varchar(20) DEFAULT NULL,
  `email` varchar(120) DEFAULT NULL,
  `desconto_padrao` tinyint(4) NOT NULL DEFAULT 0,
  `endereco` text DEFAULT NULL,
  `status` enum('ativo','inativo') NOT NULL DEFAULT 'ativo',
  `criado_em` datetime DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `oficina_usuarios`
--

CREATE TABLE `oficina_usuarios` (
  `id` int(11) NOT NULL,
  `oficina_id` int(11) NOT NULL,
  `usuario_id` int(11) NOT NULL,
  `papel` enum('master','mecanico','gestor','atendente') NOT NULL DEFAULT 'mecanico',
  `ativo` tinyint(1) NOT NULL DEFAULT 1,
  `criado_em` datetime DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `ordem_servico`
--

CREATE TABLE `ordem_servico` (
  `id` int(11) NOT NULL,
  `id_usuario` int(11) DEFAULT NULL,
  `cliente_id` int(11) DEFAULT NULL,
  `tipo` enum('entrada','saida') DEFAULT 'saida',
  `status` enum('rascunho','aberta','em_execucao','finalizada','cancelada','vendida') NOT NULL DEFAULT 'rascunho',
  `data` datetime DEFAULT current_timestamp(),
  `cliente_nome` varchar(120) DEFAULT NULL,
  `cliente_telefone` varchar(30) DEFAULT NULL,
  `cliente_endereco` varchar(180) DEFAULT NULL,
  `veiculo_modelo` varchar(80) DEFAULT NULL,
  `veiculo_placa` varchar(15) DEFAULT NULL,
  `observacoes` text DEFAULT NULL,
  `share_token` varchar(64) DEFAULT NULL,
  `share_expires` datetime DEFAULT NULL,
  `cliente_decisao` enum('pendente','aprovado','reprovado') NOT NULL DEFAULT 'pendente',
  `cliente_decisao_em` datetime DEFAULT NULL,
  `cliente_decisao_ip` varchar(45) DEFAULT NULL,
  `cliente_obs` text DEFAULT NULL,
  `pagamento_forma` varchar(30) DEFAULT NULL,
  `pagamento_sinal` decimal(10,2) DEFAULT NULL,
  `pagamento_status` enum('nao_definido','aguardando_sinal','sinal_recebido','pago') NOT NULL DEFAULT 'nao_definido'
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `ordem_servico_peca`
--

CREATE TABLE `ordem_servico_peca` (
  `id` int(11) NOT NULL,
  `ordem_id` int(11) DEFAULT NULL,
  `peca_id` int(11) DEFAULT NULL,
  `quantidade` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `ordem_servico_servico`
--

CREATE TABLE `ordem_servico_servico` (
  `id` int(11) NOT NULL,
  `ordem_id` int(11) NOT NULL,
  `servico_id` int(11) DEFAULT NULL,
  `codigo` varchar(50) DEFAULT NULL,
  `nome` varchar(255) NOT NULL,
  `quantidade` int(11) NOT NULL DEFAULT 1,
  `valor_unit` decimal(10,2) NOT NULL,
  `valor_total` decimal(10,2) NOT NULL,
  `observacao` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `os`
--

CREATE TABLE `os` (
  `id` bigint(20) NOT NULL,
  `firm_id` bigint(20) NOT NULL,
  `cliente_id` bigint(20) DEFAULT NULL,
  `placa` varchar(10) DEFAULT NULL,
  `descricao` text DEFAULT NULL,
  `status` enum('aberta','aprovada','finalizada','cancelada') DEFAULT 'aberta',
  `criado_em` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `os_itens`
--

CREATE TABLE `os_itens` (
  `id` bigint(20) NOT NULL,
  `os_id` bigint(20) NOT NULL,
  `produto_codigo` varchar(80) NOT NULL,
  `produto_nome` varchar(255) DEFAULT NULL,
  `qtd` decimal(12,3) NOT NULL DEFAULT 1.000,
  `preco` decimal(12,2) DEFAULT NULL,
  `origem` enum('ia','manual') DEFAULT 'manual'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `Pecas`
--

CREATE TABLE `Pecas` (
  `id` int(11) NOT NULL,
  `nome` varchar(100) NOT NULL,
  `descricao` text DEFAULT NULL,
  `valor` decimal(10,2) NOT NULL,
  `marca_peca` varchar(255) NOT NULL,
  `grupo_id` int(11) NOT NULL,
  `linha_id` int(11) NOT NULL,
  `cod_peca` varchar(50) NOT NULL,
  `imagem` varchar(255) DEFAULT NULL,
  `estoque` int(11) NOT NULL DEFAULT 0,
  `valor_custo` decimal(10,2) NOT NULL DEFAULT 0.00
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Acionadores `Pecas`
--
DELIMITER $$
CREATE TRIGGER `trg_pecas_after_update` AFTER UPDATE ON `Pecas` FOR EACH ROW BEGIN
  UPDATE product_applications
    SET peca_nome = NEW.nome, estoque = NEW.estoque, peca_codigo = NEW.cod_peca, atualizado_em = NOW()
  WHERE peca_id = NEW.id;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura para tabela `pecas`
--

CREATE TABLE `pecas` (
  `id` int(11) NOT NULL,
  `nome_peca` varchar(255) NOT NULL,
  `descricao` text DEFAULT NULL,
  `preco` decimal(10,2) NOT NULL,
  `quantidade` int(11) NOT NULL,
  `imagem` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `pecas_mecanico`
--

CREATE TABLE `pecas_mecanico` (
  `id` int(11) NOT NULL,
  `id_usuario` int(11) NOT NULL,
  `nome` varchar(255) NOT NULL,
  `marca` varchar(100) DEFAULT NULL,
  `codigo` varchar(100) DEFAULT NULL,
  `categoria` varchar(100) DEFAULT NULL,
  `aplicacao` text DEFAULT NULL,
  `preco_cliente` decimal(10,2) DEFAULT NULL,
  `custo` decimal(10,2) DEFAULT NULL,
  `estoque` int(11) DEFAULT 0,
  `imagem` varchar(255) DEFAULT NULL,
  `data_cadastro` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `pedidos`
--

CREATE TABLE `pedidos` (
  `id` int(11) NOT NULL,
  `data_pedido` datetime NOT NULL,
  `total` decimal(10,2) NOT NULL,
  `cliente` varchar(255) DEFAULT NULL,
  `id_usuario` int(11) NOT NULL,
  `comprador` varchar(255) DEFAULT NULL,
  `total_liquido` decimal(10,2) DEFAULT NULL,
  `status` enum('em andamento','entregue') NOT NULL DEFAULT 'em andamento',
  `repasse_mecanico` decimal(10,2) DEFAULT 0.00,
  `custo` decimal(10,2) DEFAULT 0.00,
  `mao_obra` decimal(10,2) DEFAULT 0.00,
  `id_cliente` int(11) DEFAULT NULL,
  `comissao` decimal(10,2) DEFAULT 0.00,
  `pago` varchar(1) DEFAULT '0',
  `valor_pago` decimal(10,2) DEFAULT 0.00,
  `forma_pagamento` enum('Pix','Dinheiro','CartÃ£o') DEFAULT NULL,
  `status_pagamento` enum('Pago','Em aberto') DEFAULT 'Em aberto',
  `placa` varchar(8) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `pericia_laudos`
--

CREATE TABLE `pericia_laudos` (
  `id` int(10) UNSIGNED NOT NULL,
  `os_id` int(10) UNSIGNED NOT NULL,
  `placa` varchar(10) NOT NULL,
  `tipo` varchar(40) NOT NULL,
  `perito_id` int(10) UNSIGNED NOT NULL,
  `perito_nome` varchar(190) DEFAULT NULL,
  `oficina_nome` varchar(190) DEFAULT NULL,
  `status` enum('rascunho','em_analise','aprovado','reprovado') NOT NULL DEFAULT 'em_analise',
  `valor_laudo` decimal(10,2) NOT NULL DEFAULT 0.00,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `pericia_solicitacoes`
--

CREATE TABLE `pericia_solicitacoes` (
  `id` int(11) NOT NULL,
  `oficina_id` int(11) DEFAULT NULL,
  `cliente_id` int(11) DEFAULT NULL,
  `veiculo_id` int(11) DEFAULT NULL,
  `perito_usuario_id` int(11) DEFAULT NULL,
  `tipo` varchar(100) DEFAULT NULL,
  `status` enum('aberta','em_andamento','concluida','cancelada') DEFAULT 'aberta',
  `observacoes` text DEFAULT NULL,
  `criado_em` datetime DEFAULT current_timestamp(),
  `atualizado_em` datetime DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `placa_cache`
--

CREATE TABLE `placa_cache` (
  `id` int(11) NOT NULL,
  `placa` varchar(10) NOT NULL,
  `payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`payload`)),
  `provider` varchar(50) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `placa_log`
--

CREATE TABLE `placa_log` (
  `id` bigint(20) NOT NULL,
  `placa` varchar(10) NOT NULL,
  `provider` varchar(50) NOT NULL,
  `status_code` int(11) NOT NULL,
  `ok` tinyint(1) NOT NULL,
  `message` varchar(255) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `product_applications`
--

CREATE TABLE `product_applications` (
  `id` bigint(20) NOT NULL,
  `marca` varchar(120) NOT NULL,
  `modelo` varchar(120) NOT NULL,
  `versao` varchar(255) DEFAULT NULL,
  `ano_ini` int(11) DEFAULT NULL,
  `ano_fim` int(11) DEFAULT NULL,
  `motor` varchar(80) DEFAULT NULL,
  `carro_id` int(11) DEFAULT NULL,
  `peca_id` int(11) DEFAULT NULL,
  `peca_codigo` varchar(80) DEFAULT NULL,
  `peca_nome` varchar(255) DEFAULT NULL,
  `estoque` int(11) DEFAULT NULL,
  `relevancia` tinyint(4) NOT NULL DEFAULT 5,
  `fonte` enum('Carros_Pecas','SINTOMAS','OS','IMPORT') NOT NULL DEFAULT 'Carros_Pecas',
  `observacao` text DEFAULT NULL,
  `atualizado_em` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `roles`
--

CREATE TABLE `roles` (
  `id` int(11) NOT NULL,
  `slug` varchar(40) NOT NULL,
  `nome` varchar(80) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `role_feature`
--

CREATE TABLE `role_feature` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `role_id` int(11) NOT NULL,
  `feature_slug` varchar(60) NOT NULL,
  `can_view` tinyint(1) NOT NULL DEFAULT 1,
  `can_create` tinyint(1) NOT NULL DEFAULT 0,
  `can_update` tinyint(1) NOT NULL DEFAULT 0,
  `can_delete` tinyint(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `servicos_mecanico`
--

CREATE TABLE `servicos_mecanico` (
  `id` int(11) NOT NULL,
  `id_usuario` int(11) NOT NULL,
  `codigo` varchar(50) NOT NULL,
  `nome` varchar(255) NOT NULL,
  `preco` decimal(10,2) NOT NULL DEFAULT 0.00,
  `custo` decimal(10,2) NOT NULL DEFAULT 0.00,
  `descricao` text DEFAULT NULL,
  `data_cadastro` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `sintomas_pecas`
--

CREATE TABLE `sintomas_pecas` (
  `id` bigint(20) NOT NULL,
  `sintoma` varchar(160) NOT NULL,
  `produto_codigo` varchar(80) NOT NULL,
  `relevancia` tinyint(4) NOT NULL DEFAULT 5,
  `marca` varchar(80) DEFAULT NULL,
  `modelo` varchar(120) DEFAULT NULL,
  `motor` varchar(60) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `solicitacoes_pagamento`
--

CREATE TABLE `solicitacoes_pagamento` (
  `id` int(11) NOT NULL,
  `id_usuario` int(11) NOT NULL,
  `valor` decimal(10,2) NOT NULL,
  `status` enum('pendente','aprovado','recusado') DEFAULT 'pendente',
  `data_solicitacao` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `users`
--

CREATE TABLE `users` (
  `id` int(11) NOT NULL,
  `email` varchar(100) NOT NULL,
  `senha` varchar(255) DEFAULT NULL,
  `tipo` varchar(10) NOT NULL DEFAULT '0',
  `nome` varchar(255) DEFAULT NULL,
  `cnpj` varchar(255) DEFAULT NULL,
  `telefone` varchar(255) DEFAULT NULL,
  `celular` varchar(255) DEFAULT NULL,
  `cep` varchar(255) DEFAULT NULL,
  `rua` varchar(255) DEFAULT NULL,
  `bairro` varchar(255) DEFAULT NULL,
  `cidade` varchar(255) DEFAULT NULL,
  `estado` varchar(255) DEFAULT NULL,
  `inscricao_estadual` varchar(255) DEFAULT NULL,
  `carteira` decimal(10,2) NOT NULL DEFAULT 0.00,
  `notificacao` text DEFAULT NULL,
  `perfil` enum('autopecas_admin','autopecas_vendedor','oficina_master','oficina_func','perito','admin_cipav','cliente') NOT NULL DEFAULT 'cliente',
  `desconto_percentual` tinyint(4) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `user_firm_roles`
--

CREATE TABLE `user_firm_roles` (
  `id` bigint(20) NOT NULL,
  `user_id` bigint(20) NOT NULL,
  `firm_id` bigint(20) DEFAULT NULL,
  `role_id` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `usuarios_clientes`
--

CREATE TABLE `usuarios_clientes` (
  `id` int(11) NOT NULL,
  `usuario_id` int(11) NOT NULL,
  `cliente_id` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `usuarios_pericia`
--

CREATE TABLE `usuarios_pericia` (
  `id` int(11) NOT NULL,
  `user_id` int(11) NOT NULL,
  `status` enum('ativo','pendente','inativo') NOT NULL DEFAULT 'pendente',
  `valor_por_laudo` decimal(10,2) NOT NULL DEFAULT 0.00,
  `laudos_mes` int(11) NOT NULL DEFAULT 0,
  `cidade` varchar(120) DEFAULT NULL,
  `uf` char(2) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `veiculos`
--

CREATE TABLE `veiculos` (
  `id` int(11) NOT NULL,
  `id_carro` int(11) DEFAULT NULL,
  `categoria` varchar(30) DEFAULT NULL,
  `tipo_veiculo` varchar(30) DEFAULT NULL,
  `preco` decimal(12,2) NOT NULL,
  `ano_modelo` int(11) NOT NULL,
  `ano_fabricacao` int(11) DEFAULT NULL,
  `quilometragem` int(11) DEFAULT 0,
  `km_zerado` tinyint(1) NOT NULL DEFAULT 0,
  `cor` varchar(40) DEFAULT NULL,
  `cambio` varchar(30) DEFAULT NULL,
  `combustivel` varchar(30) DEFAULT NULL,
  `portas` tinyint(4) DEFAULT NULL,
  `placa_oculta` varchar(10) DEFAULT NULL,
  `cidade` varchar(80) DEFAULT NULL,
  `uf` char(2) DEFAULT NULL,
  `opcionais` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`opcionais`)),
  `descricao` text DEFAULT NULL,
  `status` enum('ativo','vendido','pausado') DEFAULT 'ativo',
  `destaque` tinyint(1) DEFAULT 0,
  `revisado` tinyint(1) NOT NULL DEFAULT 0,
  `unico_dono` tinyint(1) NOT NULL DEFAULT 0,
  `origem` varchar(30) DEFAULT NULL,
  `criado_em` datetime DEFAULT current_timestamp(),
  `atualizado_em` datetime DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `deleted_at` datetime DEFAULT NULL,
  `placa` varchar(10) DEFAULT NULL,
  `capa_url` varchar(255) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `views` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `cliques_whatsapp` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `leads` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `last_view_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `veiculos_cliente`
--

CREATE TABLE `veiculos_cliente` (
  `id` int(11) NOT NULL,
  `cliente_id` int(11) NOT NULL,
  `oficina_id` int(11) DEFAULT NULL,
  `placa` varchar(10) NOT NULL,
  `marca` varchar(100) DEFAULT NULL,
  `modelo` varchar(150) DEFAULT NULL,
  `ano` varchar(10) DEFAULT NULL,
  `motor` varchar(60) DEFAULT NULL,
  `cor` varchar(60) DEFAULT NULL,
  `uf` varchar(5) DEFAULT NULL,
  `criado_em` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `vendas`
--

CREATE TABLE `vendas` (
  `id` int(11) NOT NULL,
  `cliente_id` int(11) DEFAULT NULL,
  `usuario_id` int(11) DEFAULT NULL,
  `data` datetime NOT NULL DEFAULT current_timestamp(),
  `total` decimal(12,2) NOT NULL DEFAULT 0.00,
  `desconto` decimal(12,2) NOT NULL DEFAULT 0.00,
  `pagamento` enum('avista','prazo') NOT NULL DEFAULT 'avista',
  `forma_pagto_id` int(11) DEFAULT NULL,
  `status` enum('aberta','fechada','cancelada') NOT NULL DEFAULT 'fechada',
  `caixa_sessao_id` int(11) DEFAULT NULL,
  `obs` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `venda_itens`
--

CREATE TABLE `venda_itens` (
  `id` int(11) NOT NULL,
  `venda_id` int(11) NOT NULL,
  `produto_id` int(11) DEFAULT NULL,
  `nome` varchar(200) NOT NULL,
  `qtd` decimal(12,3) NOT NULL DEFAULT 1.000,
  `valor_unit` decimal(12,2) NOT NULL DEFAULT 0.00,
  `subtotal` decimal(12,2) NOT NULL DEFAULT 0.00
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `versao`
--

CREATE TABLE `versao` (
  `id` int(11) NOT NULL,
  `nome` varchar(255) NOT NULL,
  `modelo` varchar(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- --------------------------------------------------------

--
-- Estrutura stand-in para view `v_nfe_resumo`
-- (Veja abaixo para a visão atual)
--
CREATE TABLE `v_nfe_resumo` (
`id` int(10) unsigned
,`cnpj_emitente` varchar(20)
,`serie` varchar(10)
,`numero` int(10) unsigned
,`data_emissao` datetime
,`valor_total` decimal(15,2)
,`status` varchar(40)
,`chave_nfe` char(44)
,`ultimo_evento` varchar(40)
,`evento_descricao` varchar(255)
,`evento_data` datetime
);

-- --------------------------------------------------------

--
-- Estrutura para tabela `xml_nf_temp`
--

CREATE TABLE `xml_nf_temp` (
  `id` int(11) NOT NULL,
  `sessao` varchar(255) NOT NULL,
  `fornecedor_nome` varchar(255) DEFAULT NULL,
  `cnpj` varchar(20) DEFAULT NULL,
  `valor_total` decimal(10,2) DEFAULT NULL,
  `data_emissao` date DEFAULT NULL,
  `data_vencimento` date DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

--
-- Índices para tabelas despejadas
--

--
-- Índices de tabela `boletos`
--
ALTER TABLE `boletos`
  ADD PRIMARY KEY (`id`),
  ADD KEY `firm_id` (`firm_id`,`status`,`vencimento`);

--
-- Índices de tabela `caixa_mov`
--
ALTER TABLE `caixa_mov`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `caixa_sessao`
--
ALTER TABLE `caixa_sessao`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `Carros`
--
ALTER TABLE `Carros`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_carros_marca_modelo_ano` (`marca`,`modelo`,`ano`);

--
-- Índices de tabela `carros`
--
ALTER TABLE `carros`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `placa` (`placa`),
  ADD KEY `idx_carros_placa` (`placa`);

--
-- Índices de tabela `Carros_Pecas`
--
ALTER TABLE `Carros_Pecas`
  ADD PRIMARY KEY (`id`),
  ADD KEY `carro_id` (`carro_id`),
  ADD KEY `peca_id` (`peca_id`);

--
-- Índices de tabela `carteira_mov`
--
ALTER TABLE `carteira_mov`
  ADD PRIMARY KEY (`id`),
  ADD KEY `id_usuario` (`id_usuario`);

--
-- Índices de tabela `clientes`
--
ALTER TABLE `clientes`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- Índices de tabela `clientes_carros`
--
ALTER TABLE `clientes_carros`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_user` (`user_id`),
  ADD KEY `idx_placa` (`placa`),
  ADD KEY `idx_user_marca_modelo` (`user_id`,`marca`,`modelo`,`ano`);

--
-- Índices de tabela `clientes_veiculos`
--
ALTER TABLE `clientes_veiculos`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_cli` (`cliente_id`),
  ADD KEY `idx_placa` (`placa`),
  ADD KEY `idx_firm` (`firm_id`);

--
-- Índices de tabela `cliente_veiculos`
--
ALTER TABLE `cliente_veiculos`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `contas_mecanico`
--
ALTER TABLE `contas_mecanico`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `contas_pagar`
--
ALTER TABLE `contas_pagar`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `contas_pagar_admin`
--
ALTER TABLE `contas_pagar_admin`
  ADD PRIMARY KEY (`id`),
  ADD KEY `criado_por` (`criado_por`);

--
-- Índices de tabela `contas_receber`
--
ALTER TABLE `contas_receber`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `cupons`
--
ALTER TABLE `cupons`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `codigo` (`codigo`),
  ADD UNIQUE KEY `idx_cupons_codigo` (`codigo`);

--
-- Índices de tabela `cupons_pecas`
--
ALTER TABLE `cupons_pecas`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_cupom_peca` (`cupom_id`,`peca_id`);

--
-- Índices de tabela `cupons_usos`
--
ALTER TABLE `cupons_usos`
  ADD PRIMARY KEY (`id`),
  ADD KEY `cupom_id` (`cupom_id`);

--
-- Índices de tabela `features`
--
ALTER TABLE `features`
  ADD PRIMARY KEY (`slug`);

--
-- Índices de tabela `firms`
--
ALTER TABLE `firms`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `firm_marketing`
--
ALTER TABLE `firm_marketing`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_fa` (`firm_id`,`asset_id`),
  ADD KEY `firm_id` (`firm_id`),
  ADD KEY `asset_id` (`asset_id`);

--
-- Índices de tabela `firm_subscriptions`
--
ALTER TABLE `firm_subscriptions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `firm_id` (`firm_id`,`status`);

--
-- Índices de tabela `formas_pagamento`
--
ALTER TABLE `formas_pagamento`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `fornecedores_admin`
--
ALTER TABLE `fornecedores_admin`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `fotos_veiculo`
--
ALTER TABLE `fotos_veiculo`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_foto_veic` (`id_veiculo`);

--
-- Índices de tabela `grupo`
--
ALTER TABLE `grupo`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `invites`
--
ALTER TABLE `invites`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `code` (`code`),
  ADD KEY `firm_id` (`firm_id`,`role_slug`,`code`);

--
-- Índices de tabela `itens_nf_temp`
--
ALTER TABLE `itens_nf_temp`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `itens_pedido`
--
ALTER TABLE `itens_pedido`
  ADD PRIMARY KEY (`id`),
  ADD KEY `id_pedido` (`id_pedido`);

--
-- Índices de tabela `laudos`
--
ALTER TABLE `laudos`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_os` (`os_id`),
  ADD KEY `idx_perito` (`perito_id`),
  ADD KEY `idx_placa` (`placa`);

--
-- Índices de tabela `laudos_log`
--
ALTER TABLE `laudos_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_os` (`os_id`,`quando`);

--
-- Índices de tabela `laudo_extra`
--
ALTER TABLE `laudo_extra`
  ADD PRIMARY KEY (`os_id`),
  ADD KEY `idx_laudo_prio` (`prioridade`),
  ADD KEY `idx_laudo_aprov` (`aprovacao`),
  ADD KEY `idx_laudo_prazo` (`prazo_previsto`);

--
-- Índices de tabela `laudo_foto`
--
ALTER TABLE `laudo_foto`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_laudo_foto_os` (`os_id`);

--
-- Índices de tabela `leads`
--
ALTER TABLE `leads`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_lead_veic` (`id_veiculo`);

--
-- Índices de tabela `leads_publico`
--
ALTER TABLE `leads_publico`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `linha`
--
ALTER TABLE `linha`
  ADD PRIMARY KEY (`id`),
  ADD KEY `grupo_id` (`grupo_id`);

--
-- Índices de tabela `log_buscas`
--
ALTER TABLE `log_buscas`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `marcas`
--
ALTER TABLE `marcas`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `marcas_pecas`
--
ALTER TABLE `marcas_pecas`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `marketing_assets`
--
ALTER TABLE `marketing_assets`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `menu_items`
--
ALTER TABLE `menu_items`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_area_path` (`area`,`path`);

--
-- Índices de tabela `modelos`
--
ALTER TABLE `modelos`
  ADD PRIMARY KEY (`id`),
  ADD KEY `marca_id` (`marca_id`);

--
-- Índices de tabela `movimentacoes_estoque`
--
ALTER TABLE `movimentacoes_estoque`
  ADD PRIMARY KEY (`id`),
  ADD KEY `id_peca` (`id_peca`),
  ADD KEY `id_usuario` (`id_usuario`);

--
-- Índices de tabela `nfe`
--
ALTER TABLE `nfe`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_chave` (`chave_nfe`),
  ADD KEY `idx_cnpj_serie_num` (`cnpj_emitente`,`serie`,`numero`),
  ADD KEY `idx_status` (`status`);

--
-- Índices de tabela `nfe_eventos`
--
ALTER TABLE `nfe_eventos`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_evento_nfe` (`id_nfe`);

--
-- Índices de tabela `nfe_log`
--
ALTER TABLE `nfe_log`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `oficinas`
--
ALTER TABLE `oficinas`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `oficina_usuarios`
--
ALTER TABLE `oficina_usuarios`
  ADD PRIMARY KEY (`id`),
  ADD KEY `oficina_id` (`oficina_id`),
  ADD KEY `usuario_id` (`usuario_id`);

--
-- Índices de tabela `ordem_servico`
--
ALTER TABLE `ordem_servico`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_os_placa` (`veiculo_placa`),
  ADD KEY `idx_os_cliente` (`cliente_nome`),
  ADD KEY `idx_os_cliente_id` (`cliente_id`),
  ADD KEY `idx_os_share` (`share_token`);

--
-- Índices de tabela `ordem_servico_peca`
--
ALTER TABLE `ordem_servico_peca`
  ADD PRIMARY KEY (`id`),
  ADD KEY `ordem_id` (`ordem_id`),
  ADD KEY `peca_id` (`peca_id`);

--
-- Índices de tabela `ordem_servico_servico`
--
ALTER TABLE `ordem_servico_servico`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_ordem` (`ordem_id`),
  ADD KEY `idx_servico` (`servico_id`);

--
-- Índices de tabela `os`
--
ALTER TABLE `os`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `os_itens`
--
ALTER TABLE `os_itens`
  ADD PRIMARY KEY (`id`),
  ADD KEY `os_id` (`os_id`);

--
-- Índices de tabela `Pecas`
--
ALTER TABLE `Pecas`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_pecas_cod_peca` (`cod_peca`),
  ADD KEY `idx_pecas_marca` (`marca_peca`);
ALTER TABLE `Pecas` ADD FULLTEXT KEY `ft_pecas_nome_descricao` (`nome`,`descricao`,`cod_peca`);

--
-- Índices de tabela `pecas`
--
ALTER TABLE `pecas`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_pecas_nome_peca` (`nome_peca`);
ALTER TABLE `pecas` ADD FULLTEXT KEY `ft_pecas_nome_peca` (`nome_peca`,`descricao`);

--
-- Índices de tabela `pecas_mecanico`
--
ALTER TABLE `pecas_mecanico`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `pedidos`
--
ALTER TABLE `pedidos`
  ADD PRIMARY KEY (`id`),
  ADD KEY `id_usuario` (`id_usuario`),
  ADD KEY `idx_pedidos_data` (`data_pedido`);

--
-- Índices de tabela `pericia_laudos`
--
ALTER TABLE `pericia_laudos`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_os` (`os_id`),
  ADD KEY `idx_perito` (`perito_id`),
  ADD KEY `idx_status` (`status`);

--
-- Índices de tabela `pericia_solicitacoes`
--
ALTER TABLE `pericia_solicitacoes`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `placa_cache`
--
ALTER TABLE `placa_cache`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_placa` (`placa`),
  ADD KEY `idx_created_at` (`created_at`);

--
-- Índices de tabela `placa_log`
--
ALTER TABLE `placa_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_placa_log` (`placa`,`created_at`);

--
-- Índices de tabela `product_applications`
--
ALTER TABLE `product_applications`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_aplicacao_unica` (`marca`,`modelo`,`versao`,`ano_ini`,`ano_fim`,`peca_codigo`),
  ADD KEY `idx_app_marca_modelo` (`marca`,`modelo`),
  ADD KEY `idx_app_ano` (`ano_ini`,`ano_fim`),
  ADD KEY `idx_app_peca_codigo` (`peca_codigo`),
  ADD KEY `idx_app_relevancia` (`relevancia`),
  ADD KEY `idx_app_marca` (`marca`),
  ADD KEY `idx_app_modelo` (`modelo`),
  ADD KEY `idx_app_versao` (`versao`(40));

--
-- Índices de tabela `roles`
--
ALTER TABLE `roles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `slug` (`slug`);

--
-- Índices de tabela `role_feature`
--
ALTER TABLE `role_feature`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_role_feat` (`role_id`,`feature_slug`),
  ADD KEY `idx_feat` (`feature_slug`);

--
-- Índices de tabela `servicos_mecanico`
--
ALTER TABLE `servicos_mecanico`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_user_codigo` (`id_usuario`,`codigo`),
  ADD KEY `idx_user` (`id_usuario`);

--
-- Índices de tabela `sintomas_pecas`
--
ALTER TABLE `sintomas_pecas`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `solicitacoes_pagamento`
--
ALTER TABLE `solicitacoes_pagamento`
  ADD PRIMARY KEY (`id`),
  ADD KEY `id_usuario` (`id_usuario`);

--
-- Índices de tabela `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `usuario` (`email`);

--
-- Índices de tabela `user_firm_roles`
--
ALTER TABLE `user_firm_roles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk` (`user_id`,`firm_id`,`role_id`),
  ADD KEY `idx_user` (`user_id`),
  ADD KEY `idx_firm` (`firm_id`),
  ADD KEY `fk_role` (`role_id`);

--
-- Índices de tabela `usuarios_clientes`
--
ALTER TABLE `usuarios_clientes`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_user_cli` (`usuario_id`,`cliente_id`);

--
-- Índices de tabela `usuarios_pericia`
--
ALTER TABLE `usuarios_pericia`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_user_id` (`user_id`);

--
-- Índices de tabela `veiculos`
--
ALTER TABLE `veiculos`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_veic_carros` (`id_carro`);

--
-- Índices de tabela `veiculos_cliente`
--
ALTER TABLE `veiculos_cliente`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_cliente` (`cliente_id`),
  ADD KEY `idx_oficina` (`oficina_id`),
  ADD KEY `idx_placa` (`placa`);

--
-- Índices de tabela `vendas`
--
ALTER TABLE `vendas`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `venda_itens`
--
ALTER TABLE `venda_itens`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `versao`
--
ALTER TABLE `versao`
  ADD PRIMARY KEY (`id`);

--
-- Índices de tabela `xml_nf_temp`
--
ALTER TABLE `xml_nf_temp`
  ADD PRIMARY KEY (`id`);

--
-- AUTO_INCREMENT para tabelas despejadas
--

--
-- AUTO_INCREMENT de tabela `boletos`
--
ALTER TABLE `boletos`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `caixa_mov`
--
ALTER TABLE `caixa_mov`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `caixa_sessao`
--
ALTER TABLE `caixa_sessao`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `Carros`
--
ALTER TABLE `Carros`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `carros`
--
ALTER TABLE `carros`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `Carros_Pecas`
--
ALTER TABLE `Carros_Pecas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `carteira_mov`
--
ALTER TABLE `carteira_mov`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `clientes`
--
ALTER TABLE `clientes`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `clientes_carros`
--
ALTER TABLE `clientes_carros`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `clientes_veiculos`
--
ALTER TABLE `clientes_veiculos`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `cliente_veiculos`
--
ALTER TABLE `cliente_veiculos`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `contas_mecanico`
--
ALTER TABLE `contas_mecanico`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `contas_pagar`
--
ALTER TABLE `contas_pagar`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `contas_pagar_admin`
--
ALTER TABLE `contas_pagar_admin`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `contas_receber`
--
ALTER TABLE `contas_receber`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `cupons`
--
ALTER TABLE `cupons`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `cupons_pecas`
--
ALTER TABLE `cupons_pecas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `cupons_usos`
--
ALTER TABLE `cupons_usos`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `firms`
--
ALTER TABLE `firms`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `firm_marketing`
--
ALTER TABLE `firm_marketing`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `firm_subscriptions`
--
ALTER TABLE `firm_subscriptions`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `formas_pagamento`
--
ALTER TABLE `formas_pagamento`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `fornecedores_admin`
--
ALTER TABLE `fornecedores_admin`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `fotos_veiculo`
--
ALTER TABLE `fotos_veiculo`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `grupo`
--
ALTER TABLE `grupo`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `invites`
--
ALTER TABLE `invites`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `itens_nf_temp`
--
ALTER TABLE `itens_nf_temp`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `itens_pedido`
--
ALTER TABLE `itens_pedido`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `laudos`
--
ALTER TABLE `laudos`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `laudos_log`
--
ALTER TABLE `laudos_log`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `laudo_foto`
--
ALTER TABLE `laudo_foto`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `leads`
--
ALTER TABLE `leads`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `leads_publico`
--
ALTER TABLE `leads_publico`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `linha`
--
ALTER TABLE `linha`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `log_buscas`
--
ALTER TABLE `log_buscas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `marcas`
--
ALTER TABLE `marcas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `marcas_pecas`
--
ALTER TABLE `marcas_pecas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `marketing_assets`
--
ALTER TABLE `marketing_assets`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `menu_items`
--
ALTER TABLE `menu_items`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `modelos`
--
ALTER TABLE `modelos`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `movimentacoes_estoque`
--
ALTER TABLE `movimentacoes_estoque`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `nfe`
--
ALTER TABLE `nfe`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `nfe_eventos`
--
ALTER TABLE `nfe_eventos`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `nfe_log`
--
ALTER TABLE `nfe_log`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `oficinas`
--
ALTER TABLE `oficinas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `oficina_usuarios`
--
ALTER TABLE `oficina_usuarios`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `ordem_servico`
--
ALTER TABLE `ordem_servico`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `ordem_servico_peca`
--
ALTER TABLE `ordem_servico_peca`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `ordem_servico_servico`
--
ALTER TABLE `ordem_servico_servico`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `os`
--
ALTER TABLE `os`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `os_itens`
--
ALTER TABLE `os_itens`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `Pecas`
--
ALTER TABLE `Pecas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `pecas`
--
ALTER TABLE `pecas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `pecas_mecanico`
--
ALTER TABLE `pecas_mecanico`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `pedidos`
--
ALTER TABLE `pedidos`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `pericia_laudos`
--
ALTER TABLE `pericia_laudos`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `pericia_solicitacoes`
--
ALTER TABLE `pericia_solicitacoes`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `placa_cache`
--
ALTER TABLE `placa_cache`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `placa_log`
--
ALTER TABLE `placa_log`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `product_applications`
--
ALTER TABLE `product_applications`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `roles`
--
ALTER TABLE `roles`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `role_feature`
--
ALTER TABLE `role_feature`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `servicos_mecanico`
--
ALTER TABLE `servicos_mecanico`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `sintomas_pecas`
--
ALTER TABLE `sintomas_pecas`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `solicitacoes_pagamento`
--
ALTER TABLE `solicitacoes_pagamento`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `users`
--
ALTER TABLE `users`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `user_firm_roles`
--
ALTER TABLE `user_firm_roles`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `usuarios_clientes`
--
ALTER TABLE `usuarios_clientes`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `usuarios_pericia`
--
ALTER TABLE `usuarios_pericia`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `veiculos`
--
ALTER TABLE `veiculos`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `veiculos_cliente`
--
ALTER TABLE `veiculos_cliente`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `vendas`
--
ALTER TABLE `vendas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `venda_itens`
--
ALTER TABLE `venda_itens`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `versao`
--
ALTER TABLE `versao`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `xml_nf_temp`
--
ALTER TABLE `xml_nf_temp`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

-- --------------------------------------------------------

--
-- Estrutura para view `v_nfe_resumo`
--
DROP TABLE IF EXISTS `v_nfe_resumo`;

CREATE ALGORITHM=UNDEFINED DEFINER=`u801213482_autoitu`@`127.0.0.1` SQL SECURITY DEFINER VIEW `v_nfe_resumo`  AS SELECT `n`.`id` AS `id`, `n`.`cnpj_emitente` AS `cnpj_emitente`, `n`.`serie` AS `serie`, `n`.`numero` AS `numero`, `n`.`data_emissao` AS `data_emissao`, `n`.`valor_total` AS `valor_total`, `n`.`status` AS `status`, `n`.`chave_nfe` AS `chave_nfe`, `e`.`tipo` AS `ultimo_evento`, `e`.`descricao` AS `evento_descricao`, `e`.`criado_em` AS `evento_data` FROM (`nfe` `n` left join `nfe_eventos` `e` on(`e`.`id_nfe` = `n`.`id`)) ORDER BY `n`.`id` DESC ;

--
-- Restrições para tabelas despejadas
--

--
-- Restrições para tabelas `Carros_Pecas`
--
ALTER TABLE `Carros_Pecas`
  ADD CONSTRAINT `Carros_Pecas_ibfk_1` FOREIGN KEY (`carro_id`) REFERENCES `Carros` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `Carros_Pecas_ibfk_2` FOREIGN KEY (`peca_id`) REFERENCES `Pecas` (`id`) ON DELETE CASCADE;

--
-- Restrições para tabelas `contas_pagar_admin`
--
ALTER TABLE `contas_pagar_admin`
  ADD CONSTRAINT `contas_pagar_admin_ibfk_1` FOREIGN KEY (`criado_por`) REFERENCES `users` (`id`);

--
-- Restrições para tabelas `cupons_pecas`
--
ALTER TABLE `cupons_pecas`
  ADD CONSTRAINT `cupons_pecas_ibfk_1` FOREIGN KEY (`cupom_id`) REFERENCES `cupons` (`id`) ON DELETE CASCADE;

--
-- Restrições para tabelas `cupons_usos`
--
ALTER TABLE `cupons_usos`
  ADD CONSTRAINT `cupons_usos_ibfk_1` FOREIGN KEY (`cupom_id`) REFERENCES `cupons` (`id`) ON DELETE CASCADE;

--
-- Restrições para tabelas `fotos_veiculo`
--
ALTER TABLE `fotos_veiculo`
  ADD CONSTRAINT `fk_foto_veic` FOREIGN KEY (`id_veiculo`) REFERENCES `veiculos` (`id`);

--
-- Restrições para tabelas `laudo_extra`
--
ALTER TABLE `laudo_extra`
  ADD CONSTRAINT `fk_laudoextra_os` FOREIGN KEY (`os_id`) REFERENCES `ordem_servico` (`id`) ON DELETE CASCADE;

--
-- Restrições para tabelas `laudo_foto`
--
ALTER TABLE `laudo_foto`
  ADD CONSTRAINT `fk_laudo_foto_os` FOREIGN KEY (`os_id`) REFERENCES `ordem_servico` (`id`) ON DELETE CASCADE;

--
-- Restrições para tabelas `leads`
--
ALTER TABLE `leads`
  ADD CONSTRAINT `fk_lead_veic` FOREIGN KEY (`id_veiculo`) REFERENCES `veiculos` (`id`);

--
-- Restrições para tabelas `nfe_eventos`
--
ALTER TABLE `nfe_eventos`
  ADD CONSTRAINT `fk_evento_nfe` FOREIGN KEY (`id_nfe`) REFERENCES `nfe` (`id`) ON DELETE CASCADE;

--
-- Restrições para tabelas `oficina_usuarios`
--
ALTER TABLE `oficina_usuarios`
  ADD CONSTRAINT `oficina_usuarios_ibfk_1` FOREIGN KEY (`oficina_id`) REFERENCES `oficinas` (`id`),
  ADD CONSTRAINT `oficina_usuarios_ibfk_2` FOREIGN KEY (`usuario_id`) REFERENCES `users` (`id`);

--
-- Restrições para tabelas `usuarios_pericia`
--
ALTER TABLE `usuarios_pericia`
  ADD CONSTRAINT `fk_usuarios_pericia_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Restrições para tabelas `veiculos`
--
ALTER TABLE `veiculos`
  ADD CONSTRAINT `fk_veic_carros` FOREIGN KEY (`id_carro`) REFERENCES `Carros` (`id`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
