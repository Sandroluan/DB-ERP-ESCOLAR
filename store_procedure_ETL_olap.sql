USE dw_escolar;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_etl_carga_completa $$

CREATE PROCEDURE sp_etl_carga_completa()
BEGIN
    -- 1. DESATIVAR VERIFICAÇÕES PARA LIMPEZA
    SET FOREIGN_KEY_CHECKS = 0;
    TRUNCATE TABLE fato_desempenho;
    TRUNCATE TABLE dim_aluno;
    SET FOREIGN_KEY_CHECKS = 1;

    -- 2. CARGA DA DIM_ALUNO (Com tratamento rigoroso de NULL)
    INSERT INTO dim_aluno (
        ra_aluno, 
        nome_completo, 
        sexo, 
        raca_cor, 
        cpf, 
        dt_nasc, 
        bairro, 
        cidade, 
        estado,
        status_matricula
    )
    SELECT 
        m.pk_ra, 
        CONCAT(p.nome, ' ', IFNULL(p.sobrenome, '')), -- Trata sobrenome nulo
        IFNULL(p.sexo, 'Outros'), 
        'nao declarada', 
        p.pk_cpf, 
        p.data_nasc, 
        IFNULL(e.bairro, 'Nao Informado'), -- CURA PARA O ERRO 1048
        IFNULL(e.cidade, 'Nao Informado'), -- CURA PARA O ERRO 1048
        IFNULL(e.estado, 'SP'),             -- Garante o estado padrão
        IFNULL(m.status_matricula, 'Ativa')
    FROM SisGEsc.tb_matricula m
    INNER JOIN SisGEsc.tb_pessoa p ON m.fk_cpf = p.pk_cpf
    LEFT JOIN SisGEsc.tb_endereco e ON p.pk_cpf = e.fk_cpf;

    -- 3. CARGA DA FATO_DESEMPENHO (Exemplo de tratamento)
    INSERT INTO fato_desempenho (
        fk_aluno, 
        fk_tempo, 
        fk_disciplina, 
        fk_colaborador, 
        nota_obtida, 
        nota_maxima_avaliacao, 
        peso_avaliacao
    )
    SELECT 
        da.sk_aluno,
        CAST(DATE_FORMAT(IFNULL(n.fk_data_avaliacao, CURDATE()), '%Y%m%d') AS UNSIGNED),
        dd.sk_disciplina,
        dc.sk_colaborador,
        IFNULL(n.valor_nota, 0),
        10.00,
        1
    FROM SisGEsc.tb_notas n
    INNER JOIN dw_escolar.dim_aluno da ON n.fk_ra = da.ra_aluno
    INNER JOIN dw_escolar.dim_disciplina dd ON n.fk_codigo_disciplina = dd.pk_codigo_disciplina
    INNER JOIN dw_escolar.dim_colaborador dc ON dc.cpf_colaborador IS NOT NULL -- Filtro de segurança
    LIMIT 1000; -- Opcional: limite para teste inicial

    SELECT 'ETL Finalizado com Sucesso!' AS Resultado;
END$$

DELIMITER ;


CALL sp_etl_carga_completa();