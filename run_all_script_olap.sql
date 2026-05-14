DROP DATABASE IF EXISTS dw_escolar;
CREATE DATABASE dw_escolar;
USE dw_escolar;

CREATE TABLE dim_aluno (
    sk_aluno INT AUTO_INCREMENT PRIMARY KEY NOT NULL,
    ra_aluno INT UNIQUE,
    nome_completo VARCHAR(80) NOT NULL,
    sexo ENUM('Masculino','Feminino','Outros') NOT NULL DEFAULT 'Outros',
    raca_cor ENUM('parda','preta','indigena','amarela','branca', 'nao declarada') NOT NULL DEFAULT 'nao declarada',
    bolsista BOOL DEFAULT FALSE,
    pcd BOOL DEFAULT FALSE,
    cpf CHAR(11) NOT NULL,
    dt_nasc DATE NOT NULL,
    bairro VARCHAR(50) NOT NULL,
    cidade VARCHAR(50) NOT NULL,
    estado CHAR(2) NOT NULL DEFAULT 'sp',
    status_matricula ENUM('Ativa','Trancada','Cancelada','Concluída') NOT NULL
); 

CREATE TABLE dim_colaborador (
    sk_colaborador INT AUTO_INCREMENT PRIMARY KEY NOT NULL,
    nome_colaborador VARCHAR(50) NOT NULL,
    cpf_colaborador CHAR(11) NOT NULL,
    data_nasc DATE NOT NULL, 
    raca_cor ENUM('parda','preta','indigena','amarela','branca', 'nao declarada') NOT NULL DEFAULT 'nao declarada', 
    sexo ENUM('Masculino','Feminino','Outros') NOT NULL DEFAULT 'Outros',
    tipo_contrato ENUM('CLT','Temporário','PJ','Estágio') NOT NULL DEFAULT 'CLT',
    cargo_colaborador VARCHAR(80) NOT NULL,
    pcd BOOL NOT NULL DEFAULT FALSE,
    colaborador_dependente BOOL NOT NULL DEFAULT FALSE,
    data_admissao DATE NOT NULL
);

CREATE TABLE dim_tempo (
    sk_tempo INT PRIMARY KEY NOT NULL,  ##pensei em usar o date, mas aparentemente é melhor para desempenho e considerado melhor para star scheme o int
    data_completa DATE NOT NULL,
    periodo ENUM('matutino','vespertino','noturno') DEFAULT 'matutino',
    ano INT NOT NULL,
    mes INT NOT NULL, 
    nome_mes ENUM('janeiro','fevereiro','marco','abril','maio','junho','julho','agosto','setembro','outubro','novembro','dezembro') NOT NULL, 
    trimestre INT NOT NULL,
    semestre INT NOT NULL,
    dia_semana INT NOT NULL,
    nome_dia_semana ENUM('domingo','segunda','terca','quarta','quinta','sexta','sabado') NOT NULL,
    feriado BOOL DEFAULT FALSE,
    nome_feriado VARCHAR(50) NULL,
    
    CONSTRAINT chk_mes_valido CHECK (mes >= 1 AND mes <= 12),
    CONSTRAINT chk_trimestre_valido CHECK (trimestre >= 1 AND trimestre <= 4),
    CONSTRAINT chk_semestre_valido CHECK (semestre >= 1 AND semestre <= 2),
    CONSTRAINT chk_dia_semana_valido CHECK (dia_semana >= 1 AND dia_semana <= 7)
);

CREATE TABLE dim_disciplina (
    sk_disciplina INT AUTO_INCREMENT PRIMARY KEY NOT NULL,
    pk_codigo_disciplina VARCHAR(5) NOT NULL,
    pk_ano_letivo INT NOT NULL,
    nome_disciplina VARCHAR(80) NOT NULL, 
    area_formacao VARCHAR(80) NOT NULL,
    sigla_turma CHAR(2) NOT NULL    
);
 
CREATE TABLE dim_unidade (
    sk_unidade INT AUTO_INCREMENT PRIMARY KEY NOT NULL,
    cnpj_unidade CHAR(14) NOT NULL,
    razao_social VARCHAR(150) NOT NULL,
    cidade_unidade VARCHAR(50) NOT NULL,
    bairro_unidade VARCHAR(50) NOT NULL
);

CREATE TABLE dim_justificativa ( ##bom para justificativas de por que chegou atraso, o do pq não foi
    sk_justificativa INT AUTO_INCREMENT PRIMARY KEY NOT NULL,
    descricao_justificativa VARCHAR(80) NOT NULL,
    categoria_justificativa ENUM('saude','familiar','administrativo','logistica','nao_justificado','academico','trabalho') NOT NULL, 
    origem_aplicacao ENUM('Aluno', 'Staff', 'Ambos') NOT NULL DEFAULT 'Ambos',
    abona_falta BOOLEAN NOT NULL DEFAULT FALSE
);


CREATE TABLE fato_financeiro ( ##OU mensalidade não sei na verdade
    sk_fato INT AUTO_INCREMENT PRIMARY KEY NOT NULL,
    fk_aluno INT NOT NULL,
    fk_tempo INT NOT NULL,
    fk_unidade INT NOT NULL,
    status_recebimento ENUM('pago','aberto','inadimplente') NOT NULL,
    valor_completo DECIMAL(10,2) NOT NULL DEFAULT 0,
    valor_final DECIMAL(10,2) NOT NULL DEFAULT 0,
    valor_desconto DECIMAL(10,2) GENERATED ALWAYS AS (valor_completo - valor_final) STORED, 
    
    FOREIGN KEY (fk_aluno) REFERENCES dim_aluno (sk_aluno) ON DELETE RESTRICT,
    FOREIGN KEY (fk_tempo) REFERENCES dim_tempo (sk_tempo) ON DELETE RESTRICT,
    FOREIGN KEY (fk_unidade) REFERENCES dim_unidade (sk_unidade) ON DELETE RESTRICT
);

CREATE TABLE fato_assiduidade ( ##ou fato_presenca
    sk_fato INT AUTO_INCREMENT PRIMARY KEY NOT NULL,
    fk_aluno INT NOT NULL,
    fk_tempo INT NOT NULL,
    fk_disciplina INT NOT NULL,
    fk_unidade INT NOT NULL,
    fk_colaborador INT NOT NULL,   ##saber quem deu presenca ou falta
    fk_justificativa INT NOT NULL, 
    presenca BOOL NOT NULL DEFAULT 0,  ##isso aqui é bom pra contabilizar mais facil, por que true eh 1 e false eh 0 se ta presente 2 dias 1 + 1 = 2 presenca
    ausencia BOOL NOT NULL DEFAULT 0,  ## mesma coisa faltou 1 + 1 =2 falta
    
    FOREIGN KEY (fk_aluno) REFERENCES dim_aluno (sk_aluno) ON DELETE RESTRICT,
    FOREIGN KEY (fk_tempo) REFERENCES dim_tempo (sk_tempo) ON DELETE RESTRICT,
    FOREIGN KEY (fk_disciplina) REFERENCES dim_disciplina (sk_disciplina) ON DELETE RESTRICT,
    FOREIGN KEY (fk_unidade) REFERENCES dim_unidade (sk_unidade) ON DELETE RESTRICT,
    FOREIGN KEY (fk_colaborador) REFERENCES dim_colaborador (sk_colaborador) ON DELETE RESTRICT,
    FOREIGN KEY (fk_justificativa) REFERENCES dim_justificativa (sk_justificativa) ON DELETE RESTRICT,
    
    CONSTRAINT chk_presenca CHECK (presenca + ausencia <= 1) #isso aqui soma a presenca e a ausencia, se o professor colocar os 2 por engano, a soma sera 2, que é maior que 1 entao vai dar erro de insert
);

CREATE TABLE fato_desempenho (
    sk_fato INT AUTO_INCREMENT PRIMARY KEY NOT NULL,
    fk_aluno INT NOT NULL,
    fk_tempo INT NOT NULL,
    fk_disciplina INT NOT NULL,
    fk_colaborador INT NOT NULL,
    nota_obtida DECIMAL(4,2) NOT NULL,
    nota_maxima_avaliacao DECIMAL(4,2) NOT NULL, ##bom pra gente pegar qual o aproveitamento do aluno
    peso_avaliacao INT NOT NULL, ##determina a importancia da avaliação, na unicid, o teste do black board nao tem o mesmo peso que uma A1
    
    FOREIGN KEY (fk_aluno) REFERENCES dim_aluno (sk_aluno) ON DELETE RESTRICT,
    FOREIGN KEY (fk_tempo) REFERENCES dim_tempo (sk_tempo) ON DELETE RESTRICT,
    FOREIGN KEY (fk_disciplina) REFERENCES dim_disciplina (sk_disciplina) ON DELETE RESTRICT,
    FOREIGN KEY (fk_colaborador) REFERENCES dim_colaborador (sk_colaborador) ON DELETE RESTRICT
);

CREATE TABLE fato_comportamento (
    sk_fato INT AUTO_INCREMENT PRIMARY KEY NOT NULL,
    fk_aluno INT NOT NULL,
    fk_tempo INT NOT NULL,
    fk_colaborador INT NOT NULL,
    fk_disciplina INT NOT NULL,
    gravidade_infracao INT NOT NULL, 
    dias_suspensos INT NOT NULL DEFAULT 0,
    
    FOREIGN KEY (fk_aluno) REFERENCES dim_aluno (sk_aluno) ON DELETE RESTRICT,
    FOREIGN KEY (fk_tempo) REFERENCES dim_tempo (sk_tempo) ON DELETE RESTRICT,
    FOREIGN KEY (fk_colaborador) REFERENCES dim_colaborador (sk_colaborador) ON DELETE RESTRICT,
    FOREIGN KEY (fk_disciplina) REFERENCES dim_disciplina (sk_disciplina) ON DELETE RESTRICT,
    
    CONSTRAINT chk_gravidade_infracao CHECK (gravidade_infracao >= 1 AND gravidade_infracao <= 5) ## nao deixa colocar < 1 ou > 5, 1 eh leve 5 eh muito grave
);

CREATE TABLE fato_rh_ponto (
    sk_fato INT AUTO_INCREMENT PRIMARY KEY NOT NULL,
    fk_tempo INT NOT NULL,
    fk_colaborador INT NOT NULL,
    fk_justificativa INT NOT NULL,
    minutos_trabalhados INT NOT NULL DEFAULT 0,    
    
    FOREIGN KEY (fk_tempo) REFERENCES dim_tempo (sk_tempo) ON DELETE RESTRICT,
    FOREIGN KEY (fk_colaborador) REFERENCES dim_colaborador (sk_colaborador) ON DELETE RESTRICT,
    FOREIGN KEY (fk_justificativa) REFERENCES dim_justificativa (sk_justificativa) ON DELETE RESTRICT
);

##este trigger usa o year(curdate()) ele pega o ano do sistema, para pegar qual o ano letivo
##usado tambem para nao conseguirem colocar um ano maior que o ano atual e menor que o ano de 1990 (hipoteticamente o ano que a escola foi inaugurada)
DELIMITER //

CREATE TRIGGER trg_validar_ano_letivo
BEFORE INSERT ON dim_disciplina
FOR EACH ROW
BEGIN
    DECLARE ano_atual INT;
    SET ano_atual = YEAR(CURDATE());
    IF NEW.pk_ano_letivo < 1990 OR NEW.pk_ano_letivo > ano_atual THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Erro: O ano_letivo deve estar entre 1990 e o ano presente.';
    END IF;
END;
//

DELIMITER ;

USE dw_escolar;

/* ==========================================================================
   CARGA DAS DIMENSÕES (A Fundação do DW)
   ========================================================================== */

-- 1. DIM_UNIDADE (Como o OLTP não tinha, criamos a Sede padrão)
INSERT INTO dim_unidade (sk_unidade, cnpj_unidade, razao_social, cidade_unidade, bairro_unidade) VALUES 
(1, '12345678000100', 'Colégio Central Sede', 'São Paulo', 'Centro');

-- 2. DIM_TEMPO (Apenas os dias em que ocorreram os Fatos no seu script OLTP)
INSERT INTO dim_tempo (sk_tempo, data_completa, periodo, ano, mes, nome_mes, trimestre, semestre, dia_semana, nome_dia_semana, feriado, nome_feriado) VALUES 
(20260210, '2026-02-10', 'matutino', 2026, 2, 'fevereiro', 1, 1, 3, 'terca', FALSE, NULL), -- Mensalidade e Frequencia
(20260305, '2026-03-05', 'matutino', 2026, 3, 'marco', 1, 1, 5, 'quinta', FALSE, NULL),     -- Ocorrência Disciplinar
(20260410, '2026-04-10', 'matutino', 2026, 4, 'abril', 2, 1, 6, 'sexta', FALSE, NULL),       -- Prova MAT01
(20260412, '2026-04-12', 'matutino', 2026, 4, 'abril', 2, 1, 1, 'domingo', FALSE, NULL),     -- Trabalho HIS01
(20260415, '2026-04-15', 'matutino', 2026, 4, 'abril', 2, 1, 4, 'quarta', FALSE, NULL);      -- Prova HIS01

-- 3. DIM_ALUNO (Cruzando dados Pessoais com a Matrícula e Endereços default)
INSERT INTO dim_aluno (sk_aluno, ra_aluno, nome_completo, sexo, raca_cor, bolsista, pcd, cpf, dt_nasc, bairro, cidade, estado, status_matricula) VALUES 
(1, 1, 'Ana Beatriz', 'Feminino', 'nao declarada', FALSE, FALSE, '33333333333', '2010-08-25', 'Centro', 'São Paulo', 'SP', 'Ativa'),
(2, 2, 'Lucas Mendes', 'Masculino', 'nao declarada', FALSE, FALSE, '44444444444', '2009-12-10', 'Centro', 'São Paulo', 'SP', 'Ativa'),
(3, 3, 'Julia Costa', 'Feminino', 'nao declarada', FALSE, FALSE, '55555555555', '2011-03-05', 'Centro', 'São Paulo', 'SP', 'Trancada');

-- 4. DIM_COLABORADOR (Cruzando Pessoa, Contrato e Professor)
INSERT INTO dim_colaborador (sk_colaborador, nome_colaborador, cpf_colaborador, data_nasc, raca_cor, sexo, tipo_contrato, cargo_colaborador, pcd, colaborador_dependente, data_admissao) VALUES 
(1, 'Carlos Silveira', '11111111111', '1985-04-12', 'nao declarada', 'Masculino', 'CLT', 'Professor de Exatas', FALSE, FALSE, '2020-02-01'),
(2, 'Fernanda Lima', '22222222222', '1990-07-22', 'nao declarada', 'Feminino', 'PJ', 'Professora de Humanas', FALSE, FALSE, '2023-01-15');

-- 5. DIM_DISCIPLINA (Achatar a união de Turma + Disciplina para criar o "Grão" correto)
INSERT INTO dim_disciplina (sk_disciplina, pk_codigo_disciplina, nome_disciplina, area_formacao, sigla_turma, pk_ano_letivo) VALUES 
(1, 'MAT01', 'Matemática', 'Exatas', '1A', 2026),
(2, 'HIS01', 'História', 'Humanas', '1A', 2026),
(3, 'HIS01', 'História', 'Humanas', '1B', 2026);

-- 6. DIM_JUSTIFICATIVA (Os padrões que você sugeriu anteriormente)
INSERT INTO dim_justificativa (sk_justificativa, descricao_justificativa, categoria_justificativa, origem_aplicacao, abona_falta) VALUES 
(1, 'Presente / Sem Justificativa', 'nao_justificado', 'Ambos', FALSE),
(2, 'Atestado Médico', 'saude', 'Ambos', TRUE),
(3, 'Problema de Transporte', 'logistica', 'Ambos', FALSE);


/* ==========================================================================
   CARGA DAS TABELAS FATO (Os Eventos Numéricos)
   ========================================================================== */

-- 1. FATO FINANCEIRO (Mensalidade da Ana do dia 10/02/2026)
-- O valor_desconto é gerado automaticamente pelo banco!
INSERT INTO fato_financeiro (fk_aluno, fk_tempo, fk_unidade, status_recebimento, valor_completo, valor_final) VALUES 
(1, 20260210, 1, 'pago', 1200.00, 1100.00); 

-- 2. FATO DESEMPENHO (Notas das avaliações lançadas)
-- Assumindo nota máxima 10 e peso 1 como padrão para os cálculos do BI
INSERT INTO fato_desempenho (fk_aluno, fk_tempo, fk_disciplina, fk_colaborador, nota_obtida, nota_maxima_avaliacao, peso_avaliacao) VALUES 
(1, 20260410, 1, 1, 8.50, 10.00, 1), -- Ana em MAT01 (1A) com Carlos
(1, 20260412, 2, 2, 9.00, 10.00, 1), -- Ana em HIS01 (1A) com Fernanda
(3, 20260410, 1, 1, 5.50, 10.00, 1), -- Julia em MAT01 (1A) com Carlos
(3, 20260412, 2, 2, 6.00, 10.00, 1), -- Julia em HIS01 (1A) com Fernanda
(2, 20260415, 3, 2, 6.50, 10.00, 1); -- Lucas em HIS01 (1B) com Fernanda

-- 3. FATO ASSIDUIDADE (Presença da Ana no dia 10/02/2026)
INSERT INTO fato_assiduidade (fk_aluno, fk_tempo, fk_disciplina, fk_unidade, fk_colaborador, fk_justificativa, presenca, ausencia) VALUES 
(1, 20260210, 1, 1, 1, 1, 1, 0); -- Presença registrada com o sk_justificativa 1 (Padrão)

-- 4. FATO COMPORTAMENTO (Ocorrência do Lucas no dia 05/03/2026)
-- Advertência foi mapeada como Gravidade 2 (em uma escala de 1 a 5)
INSERT INTO fato_comportamento (fk_aluno, fk_tempo, fk_colaborador, fk_disciplina, gravidade_infracao, dias_suspensos) VALUES 
(2, 20260305, 2, 3, 2, 0); -- Lucas levou advertência da prof Fernanda (HIS01 1B) sem suspensão (0 dias)

/*
use dw_escolar;
SELECT COUNT(*) FROM dim_aluno;
*/
