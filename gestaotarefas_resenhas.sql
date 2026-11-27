Tabelas


CREATE TABLE colaboradores (
    id_colaborador SERIAL PRIMARY KEY,
    nome VARCHAR(150) not null,
    email VARCHAR(100) not null UNIQUE,
    senha VARCHAR(100) not null,
    ativo BOOLEAN not null DEFAULT TRUE,
    data_cadastro TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE categorias (
    id_categoria SERIAL PRIMARY KEY,
    nome VARCHAR(100) not null UNIQUE 
);

CREATE TABLE tarefas (
    id_tarefa SERIAL PRIMARY KEY,
    id_colaborador INT not null REFERENCES colaboradores(id_colaborador),
    id_categoria INT not null REFERENCES categorias(id_categoria),
    titulo VARCHAR(150) not null,
    descricao VARCHAR(250),
    data_agendamento date not null,
    status VARCHAR(30) not null DEFAULT 'Pendente'
    CHECK (status in (
    'Pendente', 'Em Andamento', 'Concluida', 'Cancelada')),
    data_criacao TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE historico_tarefas (
    id_historico SERIAL PRIMARY KEY,
    id_tarefa INT not null REFERENCES tarefas(id_tarefa) ON DELETE CASCADE,
    observacao VARCHAR(250) not null,
    data_alteracao TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


Inserts


INSERT INTO colaboradores (nome, email, senha, ativo) VALUES
('Lucas Martins', 'lucas@empresa.com', 'lucas123', TRUE),
('Ana Beatriz', 'ana@empresa.com', 'ana456', TRUE),
('Pedro Henrique', 'pedro@empresa.com', 'pedro789', TRUE);

INSERT INTO categorias (nome) VALUES
('Desenvolvimento'),
('Organizacao'),
('Analise de Projetos');

INSERT INTO tarefas (id_colaborador, id_categoria, titulo, descricao, data_agendamento, status) VALUES
(1, 1, 'Desenvolver Sistema', 'Criar a estrutura inicial do sistema da empresa.', CURRENT_DATE + 3, 'Em Andamento'),
(2, 2, 'Organizar Documentos', 'Separar e organizar os documentos dos projetos.', CURRENT_DATE + 1, 'Pendente'),
(3, 3, 'Analisar Relatorio', 'Verificar os resultados do ultimo projeto.', CURRENT_DATE + 7, 'Pendente');


Views


CREATE OR REPLACE VIEW vw_painel_principal AS
SELECT
    t.id_tarefa,
    c.nome AS colaborador,
    t.titulo AS tarefa,
    cat.nome AS categoria,
    t.data_agendamento AS prazo_entrega,
    t.status
FROM tarefas t
INNER JOIN colaboradores c
ON t.id_colaborador = c.id_colaborador
INNER JOIN categorias cat
ON t.id_categoria = cat.id_categoria;

-

CREATE OR REPLACE VIEW vw_cronograma_prazos AS
SELECT
    t.id_tarefa,
    t.titulo AS tarefa,
    c.nome AS responsavel,
    t.data_agendamento,
    t.status,
    (t.data_agendamento - CURRENT_DATE) AS dias_restantes
FROM tarefas t
INNER JOIN colaboradores c
ON t.id_colaborador = c.id_colaborador
ORDER BY t.data_agendamento ASC;


Triggers

CREATE OR REPLACE FUNCTION fn_validar_tarefa()
RETURNS TRIGGER AS $$
DECLARE
    v_ativo BOOLEAN;
BEGIN
SELECT ativo
INTO v_ativo
FROM colaboradores
WHERE id_colaborador = NEW.id_colaborador;

IF NOT FOUND OR v_ativo = FALSE THEN
    RAISE EXCEPTION 'Não é possível cadastrar tarefa para colaborador inativo ou inexistente.';
END IF;

    NEW.data_criacao := CURRENT_TIMESTAMP;
RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validar_tarefa
BEFORE INSERT ON tarefas
FOR EACH ROW
EXECUTE FUNCTION fn_validar_tarefa();


Função


CREATE OR REPLACE FUNCTION fn_buscar_colaboradores(p_termo TEXT)
RETURNS TABLE (
    id_colaborador INT,
    nome VARCHAR(100),
    email VARCHAR(100),
    ativo BOOLEAN
)
LANGUAGE plpgsql
AS $$
BEGIN
RETURN QUERY
SELECT
    c.id_colaborador,
    c.nome,
    c.email,
    c.ativo
FROM colaboradores c
WHERE c.nome ILIKE '%' || p_termo || '%'
OR c.email ILIKE '%' || p_termo || '%';
END; $$;


-


CREATE OR REPLACE FUNCTION fn_registrar_historico()
RETURNS TRIGGER AS $$
BEGIN

INSERT INTO historico_tarefas (
    id_tarefa,
    observacao
)
VALUES (
    NEW.id_tarefa,
    'Tarefa cadastrada com status: ' || NEW.status
);
RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_historico_tarefa
AFTER INSERT ON tarefas
FOR EACH ROW
EXECUTE FUNCTION fn_registrar_historico();


Testes


SELECT * FROM fn_buscar_colaboradores('Ana');
SELECT * FROM fn_buscar_colaboradores('lucas@empresa.com');
SELECT * FROM vw_painel_principal;
SELECT * FROM vw_cronograma_prazos ORDER BY data_agendamento ASC;
SELECT * FROM historico_tarefas;
SELECT * FROM colaboradores;
SELECT * FROM categorias;
SELECT * FROM tarefas;
