CREATE TABLE jogadores (
    id_jogador SERIAL PRIMARY KEY,
    nome VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    senha VARCHAR(50) NOT NULL,
    status VARCHAR(15) NOT NULL DEFAULT 'Ativo',
    CHECK (status IN ('Ativo', 'Inativo', 'Banido'))
);


CREATE TABLE modalidades (
    id_modalidade SERIAL PRIMARY KEY,
    categoria VARCHAR(40) NOT NULL UNIQUE
);


CREATE TABLE jogos (
    id_jogo SERIAL PRIMARY KEY,
    id_modalidade INT NOT NULL REFERENCES modalidades(id_modalidade),
    nome_jogo VARCHAR(80) NOT NULL UNIQUE
);


CREATE TABLE torneios (
    id_torneio SERIAL PRIMARY KEY,
    nome_torneio VARCHAR(100) NOT NULL,
    id_jogo INT NOT NULL REFERENCES jogos(id_jogo),
    data_inicio DATE NOT NULL,
    data_fim DATE NOT NULL,
    status VARCHAR(25) NOT NULL DEFAULT 'Inscricoes Abertas',
    CHECK (data_fim >= data_inicio),
    CHECK (status IN ('Inscricoes Abertas', 'Em Andamento', 'Finalizado', 'Cancelado'))
);


CREATE TABLE inscricoes (
    id_inscricao SERIAL PRIMARY KEY,
    id_jogador INT NOT NULL REFERENCES jogadores(id_jogador),
    id_torneio INT NOT NULL REFERENCES torneios(id_torneio),
    data_inscricao TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(15) NOT NULL DEFAULT 'Confirmada',
    CHECK (status IN ('Confirmada', 'Pendente', 'Cancelada')),
    UNIQUE (id_jogador, id_torneio)
);


CREATE TABLE partidas (
    id_partida SERIAL PRIMARY KEY,
    id_torneio INT NOT NULL REFERENCES torneios(id_torneio),
    id_jogador_responsavel INT NOT NULL REFERENCES jogadores(id_jogador),
    titulo_partida VARCHAR(100) NOT NULL,
    data_agendamento TIMESTAMP NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Agendada',
    data_criacao TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (status IN ('Agendada', 'Em Andamento', 'Finalizada', 'Cancelada'))
);


CREATE TABLE historico_partidas (
    id_historico SERIAL PRIMARY KEY,
    id_partida INT NOT NULL REFERENCES partidas(id_partida),
    descricao VARCHAR(150) NOT NULL,
    data_registro TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);


INSERT INTO jogadores (nome, email, senha, status) VALUES
('Joao Silva', 'joao@email.com', 'senha123', 'Ativo'),
('Ana Santos', 'ana@email.com', 'senha456', 'Ativo'),
('Lucas Pereira', 'lucas@email.com', 'senha789', 'Ativo');


INSERT INTO modalidades (categoria) VALUES
('FPS'),
('MOBA'),
('Esportes');


INSERT INTO jogos (id_modalidade, nome_jogo) VALUES
(1, 'Valorant'),
(2, 'League of Legends'),
(3, 'Rocket League');


INSERT INTO torneios (nome_torneio, id_jogo, data_inicio, data_fim) VALUES
('Campeonato de Valorant', 1, '2026-12-05', '2026-12-15'),
('Liga de League of Legends', 2, '2026-12-10', '2026-12-20'),
('Copa Rocket League', 3, '2026-12-15', '2026-12-25');


INSERT INTO inscricoes (id_jogador, id_torneio, status) VALUES
(1, 1, 'Confirmada'),
(2, 2, 'Confirmada'),
(3, 3, 'Pendente');


CREATE OR REPLACE FUNCTION fn_buscar_jogadores(p_termo VARCHAR)
RETURNS TABLE (
    id_jogador INT,
    nome VARCHAR(50),
    email VARCHAR(100),
    status VARCHAR(15)
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        j.id_jogador,
        j.nome,
        j.email,
        j.status
    FROM jogadores j
    WHERE j.nome ILIKE '%' || p_termo || '%'
    OR j.email ILIKE '%' || p_termo || '%';
END;
$$;


CREATE OR REPLACE FUNCTION fn_validar_partida()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM jogadores
        WHERE id_jogador = NEW.id_jogador_responsavel
        AND status = 'Ativo'
    ) THEN
        RAISE EXCEPTION 'Jogador nao esta ativo';
    END IF;

    NEW.data_criacao = CURRENT_TIMESTAMP;

    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_validar_partida
BEFORE INSERT ON partidas
FOR EACH ROW
EXECUTE FUNCTION fn_validar_partida();


CREATE OR REPLACE FUNCTION fn_registrar_historico()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO historico_partidas (id_partida, descricao)
    VALUES (NEW.id_partida, 'Partida cadastrada');

    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_registrar_historico
AFTER INSERT ON partidas
FOR EACH ROW
EXECUTE FUNCTION fn_registrar_historico();


INSERT INTO partidas (
    id_torneio,
    id_jogador_responsavel,
    titulo_partida,
    data_agendamento,
    status
) VALUES
(1, 1, 'Joao x Time Alpha', '2026-12-05 15:00:00', 'Agendada'),
(2, 2, 'Ana x Time Bravo', '2026-12-10 17:00:00', 'Agendada'),
(3, 3, 'Lucas x Time Gamma', '2026-12-15 14:00:00', 'Agendada');


CREATE VIEW vw_painel_principal AS
SELECT
    jogadores.nome,
    partidas.titulo_partida,
    jogos.nome_jogo,
    modalidades.categoria,
    partidas.data_agendamento,
    partidas.status
FROM partidas
INNER JOIN jogadores
ON partidas.id_jogador_responsavel = jogadores.id_jogador
INNER JOIN torneios
ON partidas.id_torneio = torneios.id_torneio
INNER JOIN jogos
ON torneios.id_jogo = jogos.id_jogo
INNER JOIN modalidades
ON jogos.id_modalidade = modalidades.id_modalidade;


CREATE VIEW vw_cronograma_partidas AS
SELECT
    partidas.id_partida,
    partidas.titulo_partida,
    partidas.data_agendamento,
    partidas.status,
    partidas.data_agendamento::DATE - CURRENT_DATE AS dias_restantes,
    jogadores.nome
FROM partidas
INNER JOIN jogadores
ON partidas.id_jogador_responsavel = jogadores.id_jogador
ORDER BY partidas.data_agendamento ASC;