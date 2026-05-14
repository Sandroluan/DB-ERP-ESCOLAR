USE mysql;
DROP DATABASE IF EXISTS SisGEsc;


CREATE DATABASE SisGEsc;
USE SisGEsc;

CREATE TABLE tb_pessoa (
  pk_cpf char(11) PRIMARY KEY NOT NULL,
  nome varchar(50) NOT NULL,
  sobrenome varchar(50) NOT NULL,
  data_nasc date NOT NULL,
  sexo enum('Masculino','Feminino','Outros') NOT NULL DEFAULT 'Outros',
  CONSTRAINT chk_cpf_format CHECK (pk_cpf REGEXP '^[0-9]{11}$'),
  CONSTRAINT chk_data_nasc CHECK (data_nasc > '1920-01-01')
);

CREATE TABLE tb_tipo_afastamento (
  pk_cid_afastamento char(5) PRIMARY KEY
);

CREATE TABLE tb_contrato (
  pk_id_contrato int NOT NULL AUTO_INCREMENT,
  pk_tipo enum('CLT','Temporário','PJ','Estágio') NOT NULL DEFAULT 'CLT',
  status_contrato bool DEFAULT TRUE,
  pk_cargo varchar(32) NOT NULL,
  data_admissao date NOT NULL,
  fk_cpf char(11) NOT NULL,
  PRIMARY KEY (pk_id_contrato),
  FOREIGN KEY (fk_cpf) REFERENCES tb_pessoa (pk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT unq_contrato_real UNIQUE (fk_cpf, data_admissao, pk_cargo)
);

CREATE TABLE tb_folha_pagamento (
  salario_base decimal(10,2) NOT NULL,
  fk_id_contrato int NOT NULL,
  pk_mes_referencia date NOT NULL,
  PRIMARY KEY (fk_id_contrato, pk_mes_referencia),
  FOREIGN KEY (fk_id_contrato) REFERENCES tb_contrato (pk_id_contrato) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE tb_beneficios (
  vale_transporte decimal(10,2) NOT NULL,
  vale_alimentacao decimal(10,2) NOT NULL,
  vale_refeicao decimal(10,2) NOT NULL,
  plano_saude decimal(10,2) NOT NULL,
  fk_id_contrato int NOT NULL,
  fk_mes_referencia date,
  PRIMARY KEY (fk_id_contrato, fk_mes_referencia),
  FOREIGN KEY (fk_id_contrato, fk_mes_referencia) REFERENCES tb_folha_pagamento (fk_id_contrato, pk_mes_referencia) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE tb_descontos (
  inss decimal(10,2) NOT NULL,
  fgts decimal(10,2) NOT NULL,
  faltas decimal(10,2) NOT NULL,
  atrasos decimal(10,2) NOT NULL,
  fk_id_contrato int NOT NULL,
  fk_mes_referencia date NOT NULL,
  PRIMARY KEY (fk_id_contrato, fk_mes_referencia),
  FOREIGN KEY (fk_id_contrato, fk_mes_referencia) REFERENCES tb_folha_pagamento (fk_id_contrato, pk_mes_referencia) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT chk_descontos_validos CHECK (inss >= 0 AND fgts >= 0 AND faltas >= 0 AND atrasos >= 0)
);

CREATE TABLE tb_ponto (
  entrada time NOT NULL,
  saida time NOT NULL,
  horas_extras time NOT NULL,
  fk_id_contrato int NOT NULL,
  pk_dia_trabalhado date NOT NULL,
  PRIMARY KEY (fk_id_contrato, pk_dia_trabalhado),
  FOREIGN KEY (fk_id_contrato) REFERENCES tb_contrato (pk_id_contrato) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT chk_fluxo_horario CHECK (saida > entrada)
);

CREATE TABLE tb_escala_trabalho (
  hora_inicio time NOT NULL,
  hora_fim time NOT NULL,
  dia_semana enum('Segunda','Terça','Quarta','Quinta','Sexta','Sábado','Domingo'),
  pk_turno enum('Matutino','Vespertino','Noturno') NOT NULL DEFAULT 'Matutino',
  fk_id_contrato int NOT NULL,
  PRIMARY KEY (pk_turno, fk_id_contrato),
  FOREIGN KEY (fk_id_contrato) REFERENCES tb_contrato (pk_id_contrato) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE tb_ferias (
  periodo_aquisitivo_inicio date NOT NULL,
  periodo_aquisitivo_fim date NOT NULL,
  periodo_gozo_inicio date NOT NULL,
  periodo_gozo_fim date NOT NULL,
  fk_id_contrato int NOT NULL,
  PRIMARY KEY (periodo_aquisitivo_inicio, fk_id_contrato),
  FOREIGN KEY (fk_id_contrato) REFERENCES tb_contrato (pk_id_contrato) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT chk_periodo_gozo CHECK (periodo_gozo_fim >= periodo_gozo_inicio),
  CONSTRAINT chk_periodo_aquisitivo CHECK (periodo_aquisitivo_fim >= periodo_aquisitivo_inicio)
);

CREATE TABLE tb_afastamento (
  inicio_afastamento date NOT NULL,
  fim_afastamento date NOT NULL,
  fk_cid_afastamento char(5),
  fk_id_contrato int NOT NULL,
  PRIMARY KEY (inicio_afastamento, fk_id_contrato),
  FOREIGN KEY (fk_cid_afastamento) REFERENCES tb_tipo_afastamento (pk_cid_afastamento) ON UPDATE CASCADE ON DELETE RESTRICT,
  FOREIGN KEY (fk_id_contrato) REFERENCES tb_contrato (pk_id_contrato) ON UPDATE CASCADE ON DELETE CASCADE
);


CREATE TABLE tb_empresas (
  pk_cnpj char(14) PRIMARY KEY NOT NULL,
  razao_social varchar(100) NOT NULL,
  data_criacao date NOT NULL,
  categoria_servico varchar(200) DEFAULT 'Outros'
);

CREATE TABLE tb_endereco (
  pk_cep char(8) NOT NULL,
  rua varchar(50) NOT NULL,
  pk_complemento varchar(50) NOT NULL,
  pk_numero int NOT NULL,
  bairro varchar(50) NOT NULL,
  cidade varchar(50) NOT NULL,
  estado varchar(50) NOT NULL,
  fk_cpf char(11),
  fk_cnpj char(14),
  PRIMARY KEY (pk_cep, pk_complemento, pk_numero),
  CONSTRAINT chk_cep_format CHECK (pk_cep REGEXP '^[0-9]{8}$'),
  FOREIGN KEY (fk_cpf) REFERENCES tb_pessoa (pk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT,
  FOREIGN KEY (fk_cnpj) REFERENCES tb_empresas (pk_cnpj) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_dono_endereco CHECK (
    (fk_cpf IS NOT NULL AND fk_cnpj IS NULL) OR 
    (fk_cpf IS NULL AND fk_cnpj IS NOT NULL)
  )
);

CREATE TABLE tb_email (
  pk_email varchar(100) NOT NULL,
  fk_cpf char(11),
  fk_cnpj char(14),
  PRIMARY KEY (pk_email),
  FOREIGN KEY (fk_cpf) REFERENCES tb_pessoa (pk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT,
  FOREIGN KEY (fk_cnpj) REFERENCES tb_empresas (pk_cnpj) ON UPDATE CASCADE ON DELETE RESTRICT,

  CONSTRAINT chk_email_format CHECK (pk_email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);

CREATE TABLE tb_telefone (
  pk_ddd int NOT NULL,
  pk_numero char(9) NOT NULL,
  tipo enum('Residencial','Celular') NOT NULL DEFAULT 'Celular',
  ativo bool NOT NULL,
  fk_cpf char(11),
  fk_cnpj char(14),
  PRIMARY KEY (pk_ddd, pk_numero),
  FOREIGN KEY (fk_cpf) REFERENCES tb_pessoa (pk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT,
  FOREIGN KEY (fk_cnpj) REFERENCES tb_empresas (pk_cnpj) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_dono_telefone CHECK (
    (fk_cpf IS NOT NULL AND fk_cnpj IS NULL) OR 
    (fk_cpf IS NULL AND fk_cnpj IS NOT NULL)
  )
);

CREATE TABLE tb_tesouraria (
  pk_id_transacao int NOT NULL AUTO_INCREMENT,
  pk_data_movimentacao datetime NOT NULL,
  saldo decimal(12,2) NOT NULL CHECK (saldo >= 0),
  saida decimal(12,2) DEFAULT 0 CHECK (saida >= 0),
  entrada decimal(12,2) DEFAULT 0 CHECK (entrada >= 0),
  descricao_movimentacao text,
  PRIMARY KEY (pk_id_transacao, pk_data_movimentacao),
  CONSTRAINT chk_movimentacao CHECK (saida >= 0 AND entrada >= 0)
);

CREATE TABLE tb_contas_a_pagar (
  pk_nf varchar(50) NOT NULL,
  descricao text,
  valor decimal(10,2) NOT NULL DEFAULT 0 CHECK (valor >= 0),
  data_vencimento date NOT NULL,
  parcelas varchar(2),
  fk_id_transacao int NOT NULL,
  fk_data_movimentacao datetime NOT NULL,
  fk_cnpj char(14) NOT NULL,
  PRIMARY KEY (pk_nf, fk_cnpj),
  FOREIGN KEY (fk_id_transacao, fk_data_movimentacao) REFERENCES tb_tesouraria (pk_id_transacao, pk_data_movimentacao) ON UPDATE CASCADE ON DELETE RESTRICT,
  FOREIGN KEY (fk_cnpj) REFERENCES tb_empresas (pk_cnpj) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_contas_a_receber (
  pk_danfe varchar(50) NOT NULL,
  valor_a_receber decimal(10,2) NOT NULL DEFAULT 0 CHECK (valor_a_receber >= 0),
  data_recebimento date NOT NULL,
  status_pagamento enum('Aberto','Pago','Inadimplente') NOT NULL DEFAULT 'Aberto',
  porcentagem_juros decimal(5,2),
  fk_id_transacao int NOT NULL,
  fk_data_movimentacao datetime NOT NULL,
  fk_cnpj char(14) NOT NULL,
  PRIMARY KEY (pk_danfe, fk_cnpj),
  FOREIGN KEY (fk_id_transacao, fk_data_movimentacao) REFERENCES tb_tesouraria (pk_id_transacao, pk_data_movimentacao) ON UPDATE CASCADE ON DELETE RESTRICT,
  FOREIGN KEY (fk_cnpj) REFERENCES tb_empresas (pk_cnpj) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_mensalidades (
  fk_ra int NOT NULL,
  valor_completo decimal(10,2) NOT NULL,
  valor_final decimal(10,2) NOT NULL,
  pk_vencimento date NOT NULL,
  pk_danfe_mensalidade varchar(50) NOT NULL,
  parcela_numero tinyint,
  status_recebimento enum('Aberto','Pago','Inadimplente') NOT NULL DEFAULT 'Aberto',
  fk_id_transacao int NOT NULL,
  fk_data_movimentacao datetime NOT NULL,
  PRIMARY KEY (fk_ra, pk_vencimento, pk_danfe_mensalidade),
  FOREIGN KEY (fk_id_transacao, fk_data_movimentacao) REFERENCES tb_tesouraria (pk_id_transacao, pk_data_movimentacao) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT chk_desconto_mensalidade CHECK (valor_final <= valor_completo AND valor_final >= 0),
  CONSTRAINT chk_parcela_limite CHECK (parcela_numero BETWEEN 1 AND 12)
);

CREATE TABLE tb_conta_bancaria (
  pk_agencia char(4) NOT NULL,
  pk_conta char(6) NOT NULL,
  fk_cnpj char(14) NOT NULL,
  fk_id_transacao int NOT NULL,
  fk_data_movimentacao datetime NOT NULL,
  PRIMARY KEY (pk_agencia, pk_conta, fk_cnpj),
  FOREIGN KEY (fk_cnpj) REFERENCES tb_empresas (pk_cnpj) ON UPDATE CASCADE ON DELETE RESTRICT,
  FOREIGN KEY (fk_id_transacao, fk_data_movimentacao) REFERENCES tb_tesouraria (pk_id_transacao, pk_data_movimentacao) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_pagamento_salario (
    fk_id_contrato int NOT NULL,
    fk_cpf char(11) NOT NULL,
    pk_mes_referencia date NOT NULL,
    data_emissao_holerite timestamp DEFAULT CURRENT_TIMESTAMP,
    valor_bruto decimal(10,2) NOT NULL,
    status_pagamento enum('Pendente', 'Pago', 'Estornado') DEFAULT 'Pendente',
    fk_id_transacao int,
    fk_data_movimentacao datetime,
    PRIMARY KEY (fk_id_contrato, pk_mes_referencia),
    FOREIGN KEY (fk_id_contrato) REFERENCES tb_contrato(pk_id_contrato) ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (fk_id_transacao, fk_data_movimentacao) REFERENCES tb_tesouraria(pk_id_transacao, pk_data_movimentacao) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_matricula (
    pk_ra int NOT NULL AUTO_INCREMENT UNIQUE,
    fk_cpf char(11) NOT NULL UNIQUE,
    data_matricula date NOT NULL,
    status_matricula enum('Ativa','Trancada','Cancelada','Concluída') NOT NULL,
    PRIMARY KEY (pk_ra),
    FOREIGN KEY (fk_cpf) REFERENCES tb_pessoa (pk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_data_matricula CHECK (data_matricula >= '2000-01-01')
);

CREATE TABLE tb_desconto_aluno (
    fk_ra INT NOT NULL,
    tipo_desconto ENUM('Filho de Funcionário', 'Irmão na Escola', 'Desempenho Acadêmico', 'Outros') NOT NULL,
    percentual DECIMAL(5,2) NOT NULL,
    PRIMARY KEY (fk_ra, tipo_desconto),
    FOREIGN KEY (fk_ra) REFERENCES tb_matricula(pk_ra) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_limite_percentual CHECK (percentual > 0 AND percentual <= 100)
);

CREATE TABLE tb_professor (
    fk_cpf char(11) NOT NULL,
    fk_id_contrato int NOT NULL,
    area_formacao varchar(50),
    biografia_resumida text,
    PRIMARY KEY (fk_cpf, fk_id_contrato),
    FOREIGN KEY (fk_cpf) REFERENCES tb_pessoa (pk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (fk_id_contrato) REFERENCES tb_contrato (pk_id_contrato) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE tb_disciplina (
    pk_codigo_disciplina varchar(5) NOT NULL,
    nome_disciplina varchar(50),
    ementa text,
    PRIMARY KEY (pk_codigo_disciplina)
);

CREATE TABLE tb_frequencia (
    fk_ra int NOT NULL,
    pk_data_aula date NOT NULL,
    pk_horario_inicio time NOT NULL,
    presenca bool,
    justificativa text,
    PRIMARY KEY (fk_ra, pk_data_aula, pk_horario_inicio),
    FOREIGN KEY (fk_ra) REFERENCES tb_matricula(pk_ra) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_turmas(
    pk_ano_letivo date NOT NULL,
    pk_sigla_turma char(2) NOT NULL,
    PRIMARY KEY (pk_sigla_turma, pk_ano_letivo)
);

CREATE TABLE tb_turma_disciplina (
    fk_sigla_turma char(2) NOT NULL,
    fk_ano_letivo date NOT NULL,
    fk_codigo_disciplina varchar(5) NOT NULL,
    fk_cpf_professor char(11) NOT NULL,
    PRIMARY KEY (fk_sigla_turma, fk_ano_letivo, fk_codigo_disciplina),
    FOREIGN KEY (fk_sigla_turma, fk_ano_letivo) REFERENCES tb_turmas(pk_sigla_turma, pk_ano_letivo) ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (fk_codigo_disciplina) REFERENCES tb_disciplina(pk_codigo_disciplina) ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (fk_cpf_professor) REFERENCES tb_professor(fk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_avaliacao(
    pk_data_avaliacao date NOT NULL,
    tipo enum('Prova','Trabalho'),
    pk_bimestre enum('1º','2º','3º','4º') NOT NULL,
    fk_sigla_turma char(2) NOT NULL,
    fk_ano_letivo date NOT NULL,
    fk_codigo_disciplina varchar(5) NOT NULL, -- Adicionado
    PRIMARY KEY (pk_data_avaliacao, pk_bimestre, fk_sigla_turma, fk_ano_letivo, fk_codigo_disciplina),
    FOREIGN KEY (fk_sigla_turma, fk_ano_letivo, fk_codigo_disciplina) REFERENCES tb_turma_disciplina(fk_sigla_turma, fk_ano_letivo, fk_codigo_disciplina) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_notas (
    fk_ra int NOT NULL,
    fk_codigo_disciplina varchar(5) NOT NULL,
    fk_bimestre enum('1º','2º','3º','4º') NOT NULL,
    fk_data_avaliacao date NOT NULL,
    fk_sigla_turma char(2) NOT NULL,
    fk_ano_letivo date NOT NULL,
    valor_nota decimal(4,2) NOT NULL,
    data_lancamento timestamp DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (fk_ra, fk_codigo_disciplina, fk_bimestre, fk_data_avaliacao),
    FOREIGN KEY (fk_ra) REFERENCES tb_matricula(pk_ra) ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (fk_data_avaliacao, fk_bimestre, fk_sigla_turma, fk_ano_letivo, fk_codigo_disciplina) REFERENCES tb_avaliacao(pk_data_avaliacao, pk_bimestre, fk_sigla_turma, fk_ano_letivo, fk_codigo_disciplina) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_valor_nota CHECK (valor_nota >= 0 AND valor_nota <= 10)
);

CREATE TABLE tb_aluno_turma (
    fk_ra INT NOT NULL,
    fk_sigla_turma char(2) NOT NULL,
    fk_ano_letivo date NOT NULL,
    data_entrada DATE NOT NULL,
    situacao_aluno ENUM('Ativo', 'Transferido', 'Ouvinte') DEFAULT 'Ativo',
    PRIMARY KEY (fk_ra, fk_sigla_turma, fk_ano_letivo),
    FOREIGN KEY (fk_ra) REFERENCES tb_matricula(pk_ra) ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (fk_sigla_turma, fk_ano_letivo) REFERENCES tb_turmas(pk_sigla_turma, pk_ano_letivo) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_grade_horaria(
    horario_inicio time NOT NULL,
    ano_letivo date NOT NULL,
    dia_aula enum('Segunda','Terça','Quarta','Quinta','Sexta') NOT NULL,
    fk_ra int NOT NULL,
    PRIMARY KEY (fk_ra, ano_letivo, dia_aula, horario_inicio),
    FOREIGN KEY (fk_ra) REFERENCES tb_matricula(pk_ra) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_responsavel(
    fk_cpf char(11) NOT NULL,
    pode_retirar_aluno bool DEFAULT true,
    PRIMARY KEY (fk_cpf),
    FOREIGN KEY (fk_cpf) REFERENCES tb_pessoa (pk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_aluno_responsavel(
    fk_cpf_aluno char(11) NOT NULL,
    fk_cpf_responsavel char(11) NOT NULL,
    PRIMARY KEY (fk_cpf_responsavel, fk_cpf_aluno),
    FOREIGN KEY (fk_cpf_aluno) REFERENCES tb_pessoa (pk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (fk_cpf_responsavel) REFERENCES tb_responsavel (fk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE tb_ocorrencia_disciplinar (
    fk_ra INT NOT NULL,
    pk_data_ocorrencia DATE NOT NULL,
    pk_hora_ocorrencia TIME NOT NULL,
    tipo_ocorrencia ENUM('Advertência', 'Suspensão') NOT NULL,
    fk_cpf_emissor CHAR(11) NOT NULL,
    descricao_motivo TEXT NOT NULL,
    data_inicio_suspensao DATE NULL,
    data_fim_suspensao DATE NULL,
    PRIMARY KEY (fk_ra, pk_data_ocorrencia, pk_hora_ocorrencia),
    FOREIGN KEY (fk_ra) REFERENCES tb_matricula (pk_ra) ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (fk_cpf_emissor) REFERENCES tb_pessoa (pk_cpf) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_periodo_suspensao CHECK (data_fim_suspensao >= data_inicio_suspensao)
);

DELIMITER //
CREATE TRIGGER tg_bloquear_pgto_contrato_inativo
BEFORE INSERT ON tb_folha_pagamento
FOR EACH ROW
BEGIN
    DECLARE v_status BOOLEAN;
    SELECT status_contrato INTO v_status FROM tb_contrato WHERE pk_id_contrato = NEW.fk_id_contrato;
    IF v_status = FALSE THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Erro: Não é possível gerar folha para contrato inativo.';
    END IF;
END; //
DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_validar_aluno_na_turma
BEFORE INSERT ON tb_notas
FOR EACH ROW
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM tb_aluno_turma
        WHERE fk_ra = NEW.fk_ra
        AND fk_sigla_turma = NEW.fk_sigla_turma
        AND fk_ano_letivo = NEW.fk_ano_letivo 
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Erro: O aluno não está matriculado nesta turma no ano letivo correspondente.';
    END IF;
END; //
DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_aplicar_desconto_mensalidade
BEFORE INSERT ON tb_mensalidades
FOR EACH ROW
BEGIN
    DECLARE v_percentual_total DECIMAL(5,2) DEFAULT 0;

    SELECT IFNULL(SUM(percentual), 0) INTO v_percentual_total
    FROM tb_desconto_aluno
    WHERE fk_ra = NEW.fk_ra;

    IF v_percentual_total > 100 THEN
        SET v_percentual_total = 100;
    END IF;

    IF v_percentual_total > 0 THEN
        SET NEW.valor_final = NEW.valor_completo - (NEW.valor_completo * (v_percentual_total / 100));
    END IF;
END; //
DELIMITER ;

DELIMITER //

CREATE TRIGGER tg_validar_desconto_funcionario
BEFORE INSERT ON tb_desconto_aluno
FOR EACH ROW
BEGIN
    DECLARE v_possui_vinculo INT DEFAULT 0;

    IF NEW.tipo_desconto = 'Filho de Funcionário' THEN
        
        SELECT COUNT(*) INTO v_possui_vinculo
        FROM tb_matricula m
        INNER JOIN tb_aluno_responsavel ar ON m.fk_cpf = ar.fk_cpf_aluno
        INNER JOIN tb_contrato c ON ar.fk_cpf_responsavel = c.fk_cpf
        WHERE m.pk_ra = NEW.fk_ra
          AND c.status_contrato = TRUE;

        IF v_possui_vinculo = 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Bloqueado: O aluno não possui nenhum responsável com contrato de trabalho ATIVO na instituição.';
        END IF;

    END IF;
END; //

DELIMITER ;

USE SisGEsc;

/* ==========================================================================
   NÍVEL 1: Tabelas Base Independentes
   ========================================================================== */

-- Inserindo Pessoas (2 Professores, 3 Alunos, 2 Responsáveis)
INSERT INTO tb_pessoa (pk_cpf, nome, sobrenome, data_nasc, sexo) VALUES 
('11111111111', 'Carlos', 'Silveira', '1985-04-12', 'Masculino'), -- Prof. Exatas
('22222222222', 'Fernanda', 'Lima', '1990-07-22', 'Feminino'),   -- Prof. Humanas
('33333333333', 'Ana', 'Beatriz', '2010-08-25', 'Feminino'),     -- Aluna 1
('44444444444', 'Lucas', 'Mendes', '2009-12-10', 'Masculino'),   -- Aluno 2
('55555555555', 'Julia', 'Costa', '2011-03-05', 'Feminino'),     -- Aluna 3
('66666666666', 'Marcos', 'Oliveira', '1978-11-03', 'Masculino'),-- Resp. Ana
('77777777777', 'Roberta', 'Costa', '1982-02-15', 'Feminino');   -- Resp. Lucas e Julia

INSERT INTO tb_tipo_afastamento (pk_cid_afastamento) VALUES 
('J00'), ('M545'), ('A09'), ('F41');

INSERT INTO tb_empresas (pk_cnpj, razao_social, data_criacao, categoria_servico) VALUES 
('12345678000199', 'Papelaria Central Ltda', '2015-05-10', 'Material Escolar'),
('98765432000188', 'TechEdu Soluções', '2018-09-20', 'Software Educacional'),
('55555555000177', 'Luz e Força S.A.', '1990-01-01', 'Energia Elétrica');

INSERT INTO tb_disciplina (pk_codigo_disciplina, nome_disciplina, ementa) VALUES 
('MAT01', 'Matemática', 'Álgebra, Geometria e Trigonometria.'),
('FIS01', 'Física', 'Mecânica clássica e termodinâmica.'),
('HIS01', 'História', 'História Geral e do Brasil.');

-- Tesouraria (PK Auto Incrementada 1 a 3)
INSERT INTO tb_tesouraria (pk_id_transacao, pk_data_movimentacao, saldo, saida, entrada, descricao_movimentacao) VALUES 
(1, '2026-01-10 10:00:00', 100000.00, 0, 100000.00, 'Caixa inicial'),
(2, '2026-02-05 14:30:00', 98000.00, 2000.00, 0, 'Pagamento Software'),
(3, '2026-02-10 10:00:00', 99100.00, 0, 1100.00, 'Mensalidade Ana');


/* ==========================================================================
   NÍVEL 2: Cadastros Dependentes (Contratos, Matrículas, Contatos)
   ========================================================================== */

-- Contratos
INSERT INTO tb_contrato (pk_tipo, status_contrato, pk_cargo, data_admissao, fk_cpf) VALUES 
('CLT', TRUE, 'Professor de Exatas', '2020-02-01', '11111111111'),
('PJ', TRUE, 'Professora de Humanas', '2023-01-15', '22222222222');

-- Matrículas (Gerando RA 1, 2 e 3)
INSERT INTO tb_matricula (fk_cpf, data_matricula, status_matricula) VALUES 
('33333333333', '2026-01-15', 'Ativa'),
('44444444444', '2026-01-16', 'Ativa'),
('55555555555', '2026-01-20', 'Trancada');

-- Responsáveis e Vínculos Familiares
INSERT INTO tb_responsavel (fk_cpf, pode_retirar_aluno) VALUES 
('66666666666', TRUE),
('77777777777', TRUE);

INSERT INTO tb_aluno_responsavel (fk_cpf_aluno, fk_cpf_responsavel) VALUES 
('33333333333', '66666666666'),
('44444444444', '77777777777'),
('55555555555', '77777777777');

-- Contatos (Polimorfismo: Endereço ou é de CPF ou de CNPJ)
INSERT INTO tb_endereco (pk_cep, rua, pk_complemento, pk_numero, bairro, cidade, estado, fk_cpf, fk_cnpj) VALUES 
('01001000', 'Rua das Flores', 'Casa', 10, 'Centro', 'São Paulo', 'SP', '11111111111', NULL),
('20040000', 'Avenida Paulista', 'Sala 405', 156, 'Bela Vista', 'São Paulo', 'SP', NULL, '98765432000188');

INSERT INTO tb_telefone (pk_ddd, pk_numero, tipo, ativo, fk_cpf, fk_cnpj) VALUES 
(11, '987654321', 'Celular', TRUE, '11111111111', NULL),
(21, '321456789', 'Residencial', TRUE, NULL, '98765432000188');


/* ==========================================================================
   NÍVEL 3: Vínculos Profissionais e Financeiros
   ========================================================================== */

INSERT INTO tb_professor (fk_cpf, fk_id_contrato, area_formacao, biografia_resumida) VALUES 
('11111111111', 1, 'Matemática e Física', 'Mestre em exatas.'),
('22222222222', 2, 'História e Geografia', 'Doutora em Geopolítica.');

-- Folha de Pagamento, Benefícios e Salário do Prof. Carlos (ID 1)
INSERT INTO tb_folha_pagamento (salario_base, fk_id_contrato, pk_mes_referencia) VALUES 
(4500.00, 1, '2026-02-01');

INSERT INTO tb_beneficios (vale_transporte, vale_alimentacao, vale_refeicao, plano_saude, fk_id_contrato, fk_mes_referencia) VALUES 
(250.00, 400.00, 0.00, 150.00, 1, '2026-02-01');

INSERT INTO tb_descontos (inss, fgts, faltas, atrasos, fk_id_contrato, fk_mes_referencia) VALUES 
(350.00, 360.00, 0.00, 0.00, 1, '2026-02-01');

-- Mensalidade da Ana
INSERT INTO tb_mensalidades (fk_ra, valor_completo, valor_final, pk_vencimento, pk_danfe_mensalidade, parcela_numero, status_recebimento, fk_id_transacao, fk_data_movimentacao) VALUES 
(1, 1200.00, 1100.00, '2026-02-10', 'BOL-A01', 2, 'Pago', 3, '2026-02-10 10:00:00');


/* ==========================================================================
   NÍVEL 4: O NOVO MODELO DE TURMAS E DISCIPLINAS
   ========================================================================== */

-- 1. Criação das Salas de Aula
INSERT INTO tb_turmas (pk_ano_letivo, pk_sigla_turma) VALUES 
('2026-01-01', '1A'),
('2026-01-01', '1B');

-- 2. Alocando as Disciplinas e Professores nas Turmas (Grade)
INSERT INTO tb_turma_disciplina (fk_sigla_turma, fk_ano_letivo, fk_codigo_disciplina, fk_cpf_professor) VALUES 
('1A', '2026-01-01', 'MAT01', '11111111111'), -- Prof. Carlos dá Matemática na 1A
('1A', '2026-01-01', 'HIS01', '22222222222'), -- Profa. Fernanda dá História na 1A
('1B', '2026-01-01', 'HIS01', '22222222222'); -- Profa. Fernanda também dá História na 1B

-- 3. Enturmando os Alunos (Para o Trigger de notas funcionar)
INSERT INTO tb_aluno_turma (fk_ra, fk_sigla_turma, fk_ano_letivo, data_entrada, situacao_aluno) VALUES 
(1, '1A', '2026-01-01', '2026-01-20', 'Ativo'),
(2, '1B', '2026-01-01', '2026-01-20', 'Ativo'),
(3, '1A', '2026-01-01', '2026-02-01', 'Ativo');


/* ==========================================================================
   NÍVEL 5: Avaliações e Notas (Com a modelagem corrigida)
   ========================================================================== */

-- 4. Criando as Avaliações Específicas por Disciplina e Turma
INSERT INTO tb_avaliacao (pk_data_avaliacao, tipo, pk_bimestre, fk_sigla_turma, fk_ano_letivo, fk_codigo_disciplina) VALUES 
('2026-04-10', 'Prova', '1º', '1A', '2026-01-01', 'MAT01'),    -- Prova de Matemática da 1A
('2026-04-12', 'Trabalho', '1º', '1A', '2026-01-01', 'HIS01'), -- Trabalho de História da 1A
('2026-04-15', 'Prova', '1º', '1B', '2026-01-01', 'HIS01');    -- Prova de História da 1B

-- 5. Lançando as Notas Finais
-- Aluna Ana (RA 1) fazendo avaliações da turma 1A
INSERT INTO tb_notas (fk_ra, fk_codigo_disciplina, fk_bimestre, fk_data_avaliacao, fk_sigla_turma, fk_ano_letivo, valor_nota) VALUES 
(1, 'MAT01', '1º', '2026-04-10', '1A', '2026-01-01', 8.50),
(1, 'HIS01', '1º', '2026-04-12', '1A', '2026-01-01', 9.00),
(3, 'MAT01', '1º', '2026-04-10', '1A', '2026-01-01', 5.50),
(3, 'HIS01', '1º', '2026-04-12', '1A', '2026-01-01', 6.00);

-- Aluno Lucas (RA 2) fazendo avaliação da turma 1B
INSERT INTO tb_notas (fk_ra, fk_codigo_disciplina, fk_bimestre, fk_data_avaliacao, fk_sigla_turma, fk_ano_letivo, valor_nota) VALUES 
(2, 'HIS01', '1º', '2026-04-15', '1B', '2026-01-01', 6.50);


/* ==========================================================================
   NÍVEL 6: Ocorrências e Eventos Diversos
   ========================================================================== */

INSERT INTO tb_ocorrencia_disciplinar (fk_ra, pk_data_ocorrencia, pk_hora_ocorrencia, tipo_ocorrencia, fk_cpf_emissor, descricao_motivo, data_inicio_suspensao, data_fim_suspensao) VALUES 
(2, '2026-03-05', '10:15:00', 'Advertência', '22222222222', 'Conversa paralela constante.', NULL, NULL);

INSERT INTO tb_frequencia (fk_ra, pk_data_aula, pk_horario_inicio, presenca, justificativa) VALUES 
(1, '2026-02-10', '07:00:00', TRUE, NULL);

/*
usar para fazer o teste de count (tem mais teste pra fazer, mas esse é o teste de matricula, pra ver se tem inconsistencia)
use SisGEsc;
SELECT COUNT(*) FROM tb_matricula;

e depois vai para o run_all_script_olap e roda o ultimo comando que ta la comentado
*/
