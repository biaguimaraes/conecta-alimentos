-- Conecta Alimentos - MySQL 8.0+
-- Executar com: mysql -u root -p < sql/conecta_alimentos_mysql.sql

DROP DATABASE IF EXISTS conecta_alimentos;
CREATE DATABASE conecta_alimentos CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE conecta_alimentos;

CREATE TABLE endereco (
  id_endereco BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  logradouro VARCHAR(120) NOT NULL,
  numero VARCHAR(12) NOT NULL,
  complemento VARCHAR(60), bairro VARCHAR(80) NOT NULL,
  cidade VARCHAR(80) NOT NULL, estado CHAR(2) NOT NULL,
  cep CHAR(8) NOT NULL,
  latitude DECIMAL(9,6), longitude DECIMAL(9,6),
  CONSTRAINT chk_endereco_estado CHECK (estado REGEXP '^[A-Z]{2}$'),
  CONSTRAINT chk_endereco_cep CHECK (cep REGEXP '^[0-9]{8}$'),
  CONSTRAINT chk_endereco_lat CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90),
  CONSTRAINT chk_endereco_lon CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180)
) ENGINE=InnoDB;

CREATE TABLE usuario (
  id_usuario BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(120) NOT NULL,
  email VARCHAR(160) NOT NULL,
  senha_hash VARCHAR(255) NOT NULL,
  telefone VARCHAR(20),
  perfil ENUM('ADMIN','DOADOR','RECEPTOR','VOLUNTARIO') NOT NULL,
  ativo BOOLEAN NOT NULL DEFAULT TRUE,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  atualizado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT uk_usuario_email UNIQUE (email)
) ENGINE=InnoDB;

CREATE TABLE organizacao (
  id_organizacao BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_endereco BIGINT UNSIGNED NOT NULL,
  razao_social VARCHAR(150) NOT NULL,
  nome_fantasia VARCHAR(120) NOT NULL,
  documento VARCHAR(14) NOT NULL,
  tipo ENUM('RESTAURANTE','SUPERMERCADO','PADARIA','PRODUTOR','ONG','ABRIGO','BANCO_ALIMENTOS') NOT NULL,
  verificada BOOLEAN NOT NULL DEFAULT FALSE,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uk_organizacao_documento UNIQUE (documento),
  CONSTRAINT fk_organizacao_endereco FOREIGN KEY (id_endereco) REFERENCES endereco(id_endereco),
  CONSTRAINT chk_organizacao_documento CHECK (documento REGEXP '^[0-9]{11}([0-9]{3})?$')
) ENGINE=InnoDB;

CREATE TABLE usuario_organizacao (
  id_usuario BIGINT UNSIGNED NOT NULL,
  id_organizacao BIGINT UNSIGNED NOT NULL,
  papel ENUM('RESPONSAVEL','OPERADOR','CONSULTA') NOT NULL DEFAULT 'OPERADOR',
  vinculado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_usuario,id_organizacao),
  CONSTRAINT fk_uo_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE,
  CONSTRAINT fk_uo_organizacao FOREIGN KEY (id_organizacao) REFERENCES organizacao(id_organizacao) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE categoria_alimento (
  id_categoria SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(60) NOT NULL,
  perecivel BOOLEAN NOT NULL,
  temperatura_min DECIMAL(4,1), temperatura_max DECIMAL(4,1),
  CONSTRAINT uk_categoria_nome UNIQUE (nome),
  CONSTRAINT chk_categoria_temperatura CHECK (temperatura_min IS NULL OR temperatura_max IS NULL OR temperatura_min <= temperatura_max)
) ENGINE=InnoDB;

CREATE TABLE doacao (
  id_doacao BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_organizacao_doadora BIGINT UNSIGNED NOT NULL,
  titulo VARCHAR(120) NOT NULL,
  descricao VARCHAR(500),
  status ENUM('RASCUNHO','DISPONIVEL','RESERVADA','EM_COLETA','CONCLUIDA','CANCELADA','EXPIRADA') NOT NULL DEFAULT 'RASCUNHO',
  disponivel_de DATETIME NOT NULL, disponivel_ate DATETIME NOT NULL,
  observacao_retirada VARCHAR(300),
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  atualizado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_doacao_doador FOREIGN KEY (id_organizacao_doadora) REFERENCES organizacao(id_organizacao),
  CONSTRAINT chk_doacao_periodo CHECK (disponivel_ate > disponivel_de)
) ENGINE=InnoDB;

CREATE TABLE item_doacao (
  id_item BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_doacao BIGINT UNSIGNED NOT NULL,
  id_categoria SMALLINT UNSIGNED NOT NULL,
  nome_alimento VARCHAR(100) NOT NULL,
  quantidade DECIMAL(10,3) NOT NULL,
  unidade ENUM('KG','L','UNIDADE','CAIXA') NOT NULL,
  validade DATETIME NOT NULL,
  peso_estimado_kg DECIMAL(10,3) NOT NULL,
  valor_estimado DECIMAL(12,2) NOT NULL DEFAULT 0,
  lote VARCHAR(40), alergênicos VARCHAR(250),
  CONSTRAINT fk_item_doacao FOREIGN KEY (id_doacao) REFERENCES doacao(id_doacao) ON DELETE CASCADE,
  CONSTRAINT fk_item_categoria FOREIGN KEY (id_categoria) REFERENCES categoria_alimento(id_categoria),
  CONSTRAINT chk_item_quantidade CHECK (quantidade > 0),
  CONSTRAINT chk_item_peso CHECK (peso_estimado_kg > 0),
  CONSTRAINT chk_item_valor CHECK (valor_estimado >= 0)
) ENGINE=InnoDB;

CREATE TABLE solicitacao (
  id_solicitacao BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_doacao BIGINT UNSIGNED NOT NULL,
  id_organizacao_receptora BIGINT UNSIGNED NOT NULL,
  id_usuario_solicitante BIGINT UNSIGNED NOT NULL,
  status ENUM('PENDENTE','APROVADA','RECUSADA','CANCELADA') NOT NULL DEFAULT 'PENDENTE',
  justificativa VARCHAR(400) NOT NULL,
  pessoas_beneficiadas INT UNSIGNED NOT NULL,
  solicitada_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  decidida_em DATETIME,
  CONSTRAINT uk_solicitacao_doacao_receptor UNIQUE (id_doacao,id_organizacao_receptora),
  CONSTRAINT fk_solicitacao_doacao FOREIGN KEY (id_doacao) REFERENCES doacao(id_doacao),
  CONSTRAINT fk_solicitacao_receptor FOREIGN KEY (id_organizacao_receptora) REFERENCES organizacao(id_organizacao),
  CONSTRAINT fk_solicitacao_usuario FOREIGN KEY (id_usuario_solicitante) REFERENCES usuario(id_usuario),
  CONSTRAINT chk_solicitacao_pessoas CHECK (pessoas_beneficiadas > 0)
) ENGINE=InnoDB;

CREATE TABLE coleta (
  id_coleta BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_solicitacao BIGINT UNSIGNED NOT NULL,
  id_voluntario BIGINT UNSIGNED,
  status ENUM('AGENDADA','EM_ANDAMENTO','ENTREGUE','NAO_REALIZADA') NOT NULL DEFAULT 'AGENDADA',
  agendada_para DATETIME NOT NULL,
  retirada_em DATETIME, entrega_em DATETIME,
  comprovante_url VARCHAR(500), observacao VARCHAR(300),
  CONSTRAINT uk_coleta_solicitacao UNIQUE (id_solicitacao),
  CONSTRAINT fk_coleta_solicitacao FOREIGN KEY (id_solicitacao) REFERENCES solicitacao(id_solicitacao),
  CONSTRAINT fk_coleta_voluntario FOREIGN KEY (id_voluntario) REFERENCES usuario(id_usuario),
  CONSTRAINT chk_coleta_datas CHECK (entrega_em IS NULL OR retirada_em IS NULL OR entrega_em >= retirada_em)
) ENGINE=InnoDB;

CREATE TABLE historico_status_doacao (
  id_historico BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_doacao BIGINT UNSIGNED NOT NULL,
  status_anterior VARCHAR(20), status_novo VARCHAR(20) NOT NULL,
  alterado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_historico_doacao FOREIGN KEY (id_doacao) REFERENCES doacao(id_doacao) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_doacao_status_periodo ON doacao(status,disponivel_ate);
CREATE INDEX idx_doacao_doador ON doacao(id_organizacao_doadora);
CREATE INDEX idx_item_validade ON item_doacao(validade);
CREATE INDEX idx_solicitacao_status ON solicitacao(status,solicitada_em);
CREATE INDEX idx_solicitacao_receptor ON solicitacao(id_organizacao_receptora);
CREATE INDEX idx_coleta_agenda ON coleta(status,agendada_para);
CREATE INDEX idx_organizacao_tipo_cidade ON organizacao(tipo,id_endereco);

CREATE VIEW vw_doacoes_disponiveis AS
SELECT d.id_doacao,d.titulo,o.nome_fantasia AS doador,e.cidade,e.estado,d.disponivel_ate,
       ROUND(SUM(i.peso_estimado_kg),3) AS peso_total_kg,
       ROUND(SUM(i.valor_estimado),2) AS valor_total_estimado
FROM doacao d JOIN organizacao o ON o.id_organizacao=d.id_organizacao_doadora
JOIN endereco e ON e.id_endereco=o.id_endereco JOIN item_doacao i ON i.id_doacao=d.id_doacao
WHERE d.status='DISPONIVEL' AND d.disponivel_ate>NOW() AND i.validade>NOW()
GROUP BY d.id_doacao,d.titulo,o.nome_fantasia,e.cidade,e.estado,d.disponivel_ate;

CREATE VIEW vw_impacto_mensal AS
SELECT DATE_FORMAT(c.entrega_em,'%Y-%m') AS mes,
       COUNT(DISTINCT d.id_doacao) AS doacoes_concluidas,
       ROUND(SUM(i.peso_estimado_kg),2) AS alimentos_resgatados_kg,
       ROUND(SUM(i.valor_estimado),2) AS valor_social_estimado,
       SUM(s.pessoas_beneficiadas) AS atendimentos_informados
FROM coleta c JOIN solicitacao s ON s.id_solicitacao=c.id_solicitacao
JOIN doacao d ON d.id_doacao=s.id_doacao JOIN item_doacao i ON i.id_doacao=d.id_doacao
WHERE c.status='ENTREGUE' GROUP BY DATE_FORMAT(c.entrega_em,'%Y-%m');

CREATE VIEW vw_desempenho_organizacoes AS
SELECT o.id_organizacao,o.nome_fantasia,o.tipo,
 COUNT(DISTINCT d.id_doacao) AS doacoes_cadastradas,
 COUNT(DISTINCT CASE WHEN d.status='CONCLUIDA' THEN d.id_doacao END) AS doacoes_concluidas,
 COALESCE(ROUND(SUM(CASE WHEN d.status='CONCLUIDA' THEN i.peso_estimado_kg ELSE 0 END),2),0) AS kg_resgatados
FROM organizacao o LEFT JOIN doacao d ON d.id_organizacao_doadora=o.id_organizacao
LEFT JOIN item_doacao i ON i.id_doacao=d.id_doacao GROUP BY o.id_organizacao,o.nome_fantasia,o.tipo;

DELIMITER $$
CREATE TRIGGER trg_doacao_status_audit
AFTER UPDATE ON doacao FOR EACH ROW
BEGIN
 IF NOT (OLD.status <=> NEW.status) THEN
   INSERT INTO historico_status_doacao(id_doacao,status_anterior,status_novo) VALUES(NEW.id_doacao,OLD.status,NEW.status);
 END IF;
END$$

CREATE TRIGGER trg_item_validade
BEFORE INSERT ON item_doacao FOR EACH ROW
BEGIN
 IF NEW.validade <= NOW() THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='A validade do alimento deve estar no futuro'; END IF;
END$$

CREATE TRIGGER trg_solicitacao_aprovada
AFTER UPDATE ON solicitacao FOR EACH ROW
BEGIN
 IF NEW.status='APROVADA' AND OLD.status<>'APROVADA' THEN
   UPDATE doacao SET status='RESERVADA' WHERE id_doacao=NEW.id_doacao AND status='DISPONIVEL';
 END IF;
END$$

CREATE PROCEDURE sp_publicar_doacao(IN p_id_doacao BIGINT UNSIGNED)
BEGIN
 IF NOT EXISTS(SELECT 1 FROM item_doacao WHERE id_doacao=p_id_doacao) THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='A doacao precisa possuir ao menos um item';
 END IF;
 UPDATE doacao SET status='DISPONIVEL' WHERE id_doacao=p_id_doacao AND status='RASCUNHO' AND disponivel_ate>NOW();
 IF ROW_COUNT()=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Doacao inexistente, expirada ou fora do estado RASCUNHO'; END IF;
END$$

CREATE PROCEDURE sp_aprovar_solicitacao(IN p_id_solicitacao BIGINT UNSIGNED,IN p_agendada_para DATETIME)
BEGIN
 DECLARE v_doacao BIGINT UNSIGNED; DECLARE v_status VARCHAR(20);
 START TRANSACTION;
 SELECT id_doacao,status INTO v_doacao,v_status FROM solicitacao WHERE id_solicitacao=p_id_solicitacao FOR UPDATE;
 IF v_doacao IS NULL OR v_status<>'PENDENTE' THEN ROLLBACK; SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Solicitacao invalida ou ja decidida'; END IF;
 IF p_agendada_para<=NOW() THEN ROLLBACK; SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Agendamento deve estar no futuro'; END IF;
 UPDATE solicitacao SET status='APROVADA',decidida_em=NOW() WHERE id_solicitacao=p_id_solicitacao;
 UPDATE solicitacao SET status='RECUSADA',decidida_em=NOW() WHERE id_doacao=v_doacao AND id_solicitacao<>p_id_solicitacao AND status='PENDENTE';
 INSERT INTO coleta(id_solicitacao,agendada_para) VALUES(p_id_solicitacao,p_agendada_para);
 COMMIT;
END$$

CREATE PROCEDURE sp_concluir_entrega(IN p_id_coleta BIGINT UNSIGNED,IN p_comprovante VARCHAR(500))
BEGIN
 DECLARE v_doacao BIGINT UNSIGNED;
 START TRANSACTION;
 SELECT s.id_doacao INTO v_doacao FROM coleta c JOIN solicitacao s ON s.id_solicitacao=c.id_solicitacao
 WHERE c.id_coleta=p_id_coleta FOR UPDATE;
 IF v_doacao IS NULL THEN ROLLBACK; SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Coleta nao encontrada'; END IF;
 UPDATE coleta SET status='ENTREGUE',entrega_em=NOW(),comprovante_url=p_comprovante WHERE id_coleta=p_id_coleta;
 UPDATE doacao SET status='CONCLUIDA' WHERE id_doacao=v_doacao;
 COMMIT;
END$$
DELIMITER ;

-- Dados ficticios (datas futuras para execução consistente em 2026)
INSERT INTO endereco(logradouro,numero,complemento,bairro,cidade,estado,cep,latitude,longitude) VALUES
('Alameda Rio Negro','585',NULL,'Alphaville','Barueri','SP','06454000',-23.497500,-46.848900),
('Rua das Flores','120','Galpao 2','Centro','Osasco','SP','06010010',-23.532900,-46.791600),
('Avenida Paulista','1500',NULL,'Bela Vista','Sao Paulo','SP','01310200',-23.561300,-46.655900),
('Rua da Solidariedade','45',NULL,'Lapa','Sao Paulo','SP','05072000',-23.522800,-46.704500);

INSERT INTO usuario(nome,email,senha_hash,telefone,perfil) VALUES
('Marina Alves','marina@mercadoverde.test','$2y$10$HASH_FICTICIO_01','11999990001','DOADOR'),
('Carlos Lima','carlos@acolhersp.test','$2y$10$HASH_FICTICIO_02','11999990002','RECEPTOR'),
('Beatriz Souza','bia@voluntarios.test','$2y$10$HASH_FICTICIO_03','11999990003','VOLUNTARIO'),
('Administrador Conecta','admin@conecta.test','$2y$10$HASH_FICTICIO_04',NULL,'ADMIN');

INSERT INTO organizacao(id_endereco,razao_social,nome_fantasia,documento,tipo,verificada) VALUES
(1,'Mercado Verde Alphaville Ltda','Mercado Verde','12345678000190','SUPERMERCADO',TRUE),
(2,'Padaria Pao do Dia Ltda','Pao do Dia','22345678000191','PADARIA',TRUE),
(3,'Instituto Acolher Sao Paulo','Instituto Acolher','32345678000192','ONG',TRUE),
(4,'Banco de Alimentos Esperanca','Banco Esperanca','42345678000193','BANCO_ALIMENTOS',TRUE);

INSERT INTO usuario_organizacao VALUES (1,1,'RESPONSAVEL',NOW()),(2,3,'RESPONSAVEL',NOW());
INSERT INTO categoria_alimento(nome,perecivel,temperatura_min,temperatura_max) VALUES
('Hortifruti',TRUE,5,15),('Panificados',TRUE,15,25),('Laticinios',TRUE,1,7),('Nao pereciveis',FALSE,NULL,NULL),('Refeicoes prontas',TRUE,1,5);

INSERT INTO doacao(id_organizacao_doadora,titulo,descricao,status,disponivel_de,disponivel_ate,observacao_retirada) VALUES
(1,'Hortifruti da semana','Frutas e legumes maduros, proprios para consumo','DISPONIVEL','2026-11-25 08:00:00','2027-12-01 18:00:00','Retirar no acesso de carga'),
(2,'Paes do dia','Paes frescos excedentes da producao','DISPONIVEL','2026-11-25 17:00:00','2027-12-02 20:00:00','Levar caixas higienizadas'),
(1,'Leite refrigerado','Caixas fechadas proximas da validade','RESERVADA','2026-11-24 09:00:00','2027-12-03 15:00:00','Manter cadeia fria'),
(1,'Cesta entregue em novembro','Itens variados destinados ao Banco Esperanca','CONCLUIDA','2026-11-10 08:00:00','2027-11-11 12:00:00',NULL);

INSERT INTO item_doacao(id_doacao,id_categoria,nome_alimento,quantidade,unidade,validade,peso_estimado_kg,valor_estimado,lote,alergênicos) VALUES
(1,1,'Banana prata',35,'KG','2027-12-03 12:00:00',35,175,'BAN-1126',NULL),
(1,1,'Tomate italiano',20,'KG','2027-12-02 12:00:00',20,140,'TOM-1126',NULL),
(2,2,'Pao frances',180,'UNIDADE','2027-12-02 23:00:00',9,135,'PAO-2511','Gluten'),
(3,3,'Leite integral UHT',48,'L','2027-12-05 23:59:00',49.4,240,'LEI-1126','Leite e derivados'),
(4,4,'Arroz tipo 1',30,'KG','2027-12-30 23:59:00',30,180,'ARR-1026',NULL),
(4,4,'Feijao carioca',20,'KG','2027-12-30 23:59:00',20,160,'FEI-1026',NULL);

INSERT INTO solicitacao(id_doacao,id_organizacao_receptora,id_usuario_solicitante,status,justificativa,pessoas_beneficiadas,solicitada_em,decidida_em) VALUES
(3,3,2,'APROVADA','Atendimento semanal de familias cadastradas',80,'2026-11-24 10:00:00','2026-11-24 11:00:00'),
(4,4,2,'APROVADA','Composicao de cestas emergenciais',50,'2026-11-10 09:00:00','2026-11-10 09:30:00'),
(1,3,2,'PENDENTE','Reforco alimentar para o jantar comunitario',60,'2026-11-25 14:00:00',NULL);

INSERT INTO coleta(id_solicitacao,id_voluntario,status,agendada_para,retirada_em,entrega_em,comprovante_url) VALUES
(1,3,'AGENDADA','2027-12-03 10:00:00',NULL,NULL,NULL),
(2,3,'ENTREGUE','2026-11-11 09:00:00','2026-11-11 09:05:00','2026-11-11 10:10:00','https://exemplo.test/comprovantes/coleta-2');

-- Dados ficticios adicionais: pelo menos 5 novos registros em cada tabela
INSERT INTO endereco(logradouro,numero,complemento,bairro,cidade,estado,cep,latitude,longitude) VALUES
('Avenida dos Autonomistas','2400',NULL,'Centro','Osasco','SP','06090010',-23.532200,-46.779100),
('Rua Antonio Agú','800','Loja 4','Centro','Osasco','SP','06093006',-23.530500,-46.778000),
('Avenida Brigadeiro Faria Lima','3200',NULL,'Itaim Bibi','Sao Paulo','SP','04538132',-23.584900,-46.682100),
('Rua Clélia','1500','Galpao A','Agua Branca','Sao Paulo','SP','05042000',-23.524700,-46.694800),
('Avenida Tamboré','900',NULL,'Tambore','Barueri','SP','06460000',-23.504300,-46.832700);

INSERT INTO usuario(nome,email,senha_hash,telefone,perfil) VALUES
('Renato Martins','renato@hortaviva.test','$2y$10$HASH_FICTICIO_05','11999990005','DOADOR'),
('Juliana Rocha','juliana@mesasolidaria.test','$2y$10$HASH_FICTICIO_06','11999990006','RECEPTOR'),
('Felipe Nunes','felipe@rotasolidaria.test','$2y$10$HASH_FICTICIO_07','11999990007','VOLUNTARIO'),
('Ana Cardoso','ana@casadeapoio.test','$2y$10$HASH_FICTICIO_08','11999990008','RECEPTOR'),
('Priscila Gomes','priscila@mercadobom.test','$2y$10$HASH_FICTICIO_09','11999990009','DOADOR');

INSERT INTO organizacao(id_endereco,razao_social,nome_fantasia,documento,tipo,verificada) VALUES
(5,'Horta Viva Produtores Associados','Horta Viva','52345678000194','PRODUTOR',TRUE),
(6,'Associacao Mesa Solidaria','Mesa Solidaria','62345678000195','ONG',TRUE),
(7,'Restaurante Sabor Urbano Ltda','Sabor Urbano','72345678000196','RESTAURANTE',TRUE),
(8,'Casa de Apoio Novo Caminho','Casa Novo Caminho','82345678000197','ABRIGO',TRUE),
(9,'Mercado Bom Tambore Ltda','Mercado Bom','92345678000198','SUPERMERCADO',TRUE);

INSERT INTO usuario_organizacao(id_usuario,id_organizacao,papel) VALUES
(5,5,'RESPONSAVEL'),(6,6,'RESPONSAVEL'),(8,8,'RESPONSAVEL'),(9,9,'RESPONSAVEL'),(7,6,'OPERADOR');

INSERT INTO categoria_alimento(nome,perecivel,temperatura_min,temperatura_max) VALUES
('Carnes e aves',TRUE,-18,4),('Ovos',TRUE,5,20),('Bebidas',FALSE,NULL,NULL),
('Graos e cereais',FALSE,NULL,NULL),('Doces e sobremesas',TRUE,1,10);

INSERT INTO doacao(id_organizacao_doadora,titulo,descricao,status,disponivel_de,disponivel_ate,observacao_retirada) VALUES
(5,'Legumes da colheita','Abobrinhas, cenouras e chuchus colhidos recentemente','DISPONIVEL','2026-12-01 08:00:00','2027-12-04 17:00:00','Retirada no galpao principal'),
(7,'Refeicoes embaladas','Marmitas resfriadas preparadas no mesmo dia','RESERVADA','2026-12-01 14:00:00','2027-12-02 18:00:00','Necessario transporte refrigerado'),
(9,'Cestas de produtos secos','Arroz, feijao e farinha em embalagens fechadas','CONCLUIDA','2026-11-20 09:00:00','2027-11-22 16:00:00','Acesso pela doca 2'),
(7,'Sobremesas refrigeradas','Porcoes individuais de pudim e gelatina','DISPONIVEL','2026-12-02 10:00:00','2027-12-03 15:00:00','Manter entre 1 e 10 graus'),
(9,'Bebidas nao alcoolicas','Sucos integrais e agua de coco em caixas fechadas','CANCELADA','2026-11-28 09:00:00','2027-11-30 18:00:00','Retirada no atendimento ao fornecedor');

INSERT INTO item_doacao(id_doacao,id_categoria,nome_alimento,quantidade,unidade,validade,peso_estimado_kg,valor_estimado,lote,alergênicos) VALUES
(5,1,'Abobrinha italiana',18,'KG','2027-12-06 12:00:00',18,90,'ABO-1226',NULL),
(5,1,'Cenoura',22,'KG','2027-12-07 12:00:00',22,110,'CEN-1226',NULL),
(6,5,'Marmita de arroz, feijao e frango',45,'UNIDADE','2027-12-02 20:00:00',22.5,540,'MAR-1226','Pode conter gluten'),
(7,9,'Arroz integral',40,'KG','2028-04-30 23:59:00',40,280,'ARI-1126',NULL),
(7,9,'Feijao preto',30,'KG','2028-03-31 23:59:00',30,270,'FEP-1126',NULL),
(8,10,'Pudim individual',60,'UNIDADE','2027-12-04 10:00:00',9,210,'PUD-1226','Leite e ovos'),
(9,8,'Suco integral de uva',24,'L','2028-01-31 23:59:00',25,240,'SUC-1126',NULL);

INSERT INTO solicitacao(id_doacao,id_organizacao_receptora,id_usuario_solicitante,status,justificativa,pessoas_beneficiadas,solicitada_em,decidida_em) VALUES
(5,6,6,'PENDENTE','Preparacao de refeicoes comunitarias',70,'2026-12-01 09:00:00',NULL),
(6,8,8,'APROVADA','Jantar dos residentes da casa de apoio',35,'2026-12-01 14:30:00','2026-12-01 15:00:00'),
(7,6,6,'APROVADA','Montagem de cestas mensais',100,'2026-11-20 10:00:00','2026-11-20 10:20:00'),
(8,8,8,'PENDENTE','Complemento da alimentacao semanal',40,'2026-12-02 10:30:00',NULL),
(9,6,6,'CANCELADA','Evento comunitario cancelado',55,'2026-11-28 11:00:00','2026-11-29 08:00:00');

INSERT INTO coleta(id_solicitacao,id_voluntario,status,agendada_para,retirada_em,entrega_em,comprovante_url,observacao) VALUES
(4,7,'AGENDADA','2027-12-04 09:00:00',NULL,NULL,NULL,'Aguardando aprovacao da solicitacao'),
(5,7,'EM_ANDAMENTO','2026-12-01 16:00:00','2026-12-01 16:10:00',NULL,NULL,'Carga refrigerada em transporte'),
(6,7,'ENTREGUE','2026-11-21 09:00:00','2026-11-21 09:05:00','2026-11-21 10:00:00','https://exemplo.test/comprovantes/coleta-5','Entrega conferida pela organizacao'),
(7,3,'AGENDADA','2027-12-03 11:00:00',NULL,NULL,NULL,'Coleta condicionada a aprovacao'),
(8,7,'NAO_REALIZADA','2026-11-30 14:00:00',NULL,NULL,NULL,'Doacao cancelada antes da retirada');

INSERT INTO historico_status_doacao(id_doacao,status_anterior,status_novo,alterado_em) VALUES
(5,'RASCUNHO','DISPONIVEL','2026-12-01 08:05:00'),
(6,'DISPONIVEL','RESERVADA','2026-12-01 15:00:00'),
(7,'RESERVADA','EM_COLETA','2026-11-21 09:05:00'),
(7,'EM_COLETA','CONCLUIDA','2026-11-21 10:00:00'),
(9,'DISPONIVEL','CANCELADA','2026-11-29 08:00:00');

-- Consultas para relatorios
-- 1) Doacoes disponiveis por cidade e prazo
SELECT * FROM vw_doacoes_disponiveis ORDER BY disponivel_ate;
-- 2) Impacto mensal
SELECT * FROM vw_impacto_mensal ORDER BY mes DESC;
-- 3) Desempenho de doadores
SELECT * FROM vw_desempenho_organizacoes ORDER BY kg_resgatados DESC;
-- 4) Categorias mais resgatadas
SELECT ca.nome,ROUND(SUM(i.peso_estimado_kg),2) AS kg_resgatados
FROM coleta c JOIN solicitacao s ON s.id_solicitacao=c.id_solicitacao
JOIN item_doacao i ON i.id_doacao=s.id_doacao JOIN categoria_alimento ca ON ca.id_categoria=i.id_categoria
WHERE c.status='ENTREGUE' GROUP BY ca.id_categoria,ca.nome ORDER BY kg_resgatados DESC;
-- 5) Taxa de conversao das doacoes
SELECT COUNT(*) AS total,
 SUM(status='CONCLUIDA') AS concluidas,
 ROUND(100*SUM(status='CONCLUIDA')/NULLIF(COUNT(*),0),2) AS taxa_conclusao_pct
FROM doacao;
-- 6) Coletas futuras
SELECT c.id_coleta,c.agendada_para,d.titulo,od.nome_fantasia AS doador,orec.nome_fantasia AS receptor
FROM coleta c JOIN solicitacao s ON s.id_solicitacao=c.id_solicitacao JOIN doacao d ON d.id_doacao=s.id_doacao
JOIN organizacao od ON od.id_organizacao=d.id_organizacao_doadora
JOIN organizacao orec ON orec.id_organizacao=s.id_organizacao_receptora
WHERE c.status='AGENDADA' ORDER BY c.agendada_para;
