-- ============================================================
-- SCRIPTS SQL PARA FUNCTIONS - SISTEMA BAR
-- Mínimo de 2 Functions
-- ============================================================

-- ============================================================
-- FUNCTION 1: Calcular Consumo Médio por Cliente
-- ============================================================

-- Descrição: Retorna o consumo médio de um cliente em todas as suas compras.
-- Parâmetros de entrada:
--   p_id_cliente: ID do cliente
-- Valor de saída: DECIMAL(10,2) - Consumo médio em reais

CREATE OR REPLACE FUNCTION calcular_consumo_medio_cliente(p_id_cliente INTEGER)
RETURNS DECIMAL(10,2)
LANGUAGE plpgsql
AS $$
DECLARE
    v_consumo_medio valor_monetario;
BEGIN
    SELECT COALESCE(AVG(valor_total), 0)
    INTO v_consumo_medio
    FROM pedido
    WHERE id_cliente = p_id_cliente;

    RETURN v_consumo_medio;
END;
$$;

-- Exemplo de uso:
-- SELECT id, nome, calcular_consumo_medio_cliente(id) AS consumo_medio
-- FROM cliente
-- ORDER BY consumo_medio DESC;

-- ============================================================
-- FUNCTION 2: Contar Funcionários por Tipo de Especialização
-- ============================================================

-- Descrição: Retorna a quantidade de funcionários de uma determinada especialização.
-- Parâmetros de entrada:
--   p_tipo_especialista: 'garcom' ou 'bartender'
-- Valor de saída: INTEGER - Quantidade de funcionários

CREATE OR REPLACE FUNCTION contar_funcionarios_por_tipo(p_tipo_especialista VARCHAR)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_quantidade INTEGER := 0;
BEGIN
    CASE LOWER(p_tipo_especialista)
        WHEN 'garcom' THEN
            SELECT COUNT(*)
            INTO v_quantidade
            FROM garcom;
        WHEN 'bartender' THEN
            SELECT COUNT(*)
            INTO v_quantidade
            FROM bartender;
        ELSE
            RAISE EXCEPTION 'Tipo de especialização inválido: %. Use "garcom" ou "bartender"',
                p_tipo_especialista;
    END CASE;

    RETURN v_quantidade;
END;
$$;

-- Exemplo de uso:
-- SELECT 'Garçom' AS tipo, contar_funcionarios_por_tipo('garcom') AS quantidade
-- UNION ALL
-- SELECT 'Bartender' AS tipo, contar_funcionarios_por_tipo('bartender') AS quantidade;

-- ============================================================
-- FUNCTION 3 (EXTRA): Calcular Receita Total por Categoria
-- ============================================================

-- Descrição: Retorna a receita total de uma categoria específica.
-- Parâmetros de entrada:
--   p_id_categoria: ID da categoria
-- Valor de saída: DECIMAL(10,2) - Receita total em reais

CREATE OR REPLACE FUNCTION calcular_receita_categoria(p_id_categoria INTEGER)
RETURNS DECIMAL(10,2)
LANGUAGE plpgsql
AS $$
DECLARE
    v_receita valor_monetario;
BEGIN
    SELECT COALESCE(SUM(ip.quantidade * ip.preco_unitario), 0)
    INTO v_receita
    FROM item_pedido ip
    JOIN produto p ON ip.id_produto = p.id
    WHERE p.id_categoria = p_id_categoria;

    RETURN v_receita;
END;
$$;

-- Exemplo de uso:
-- SELECT c.id, c.nome, calcular_receita_categoria(c.id) AS receita
-- FROM categoria c
-- ORDER BY receita DESC;

-- ============================================================
-- FUNCTION 4 (EXTRA): Obter Nome da Especialização do Funcionário
-- ============================================================

-- Descrição: Retorna o tipo de especialização de um funcionário.
-- Parâmetros de entrada:
--   p_id_funcionario: ID do funcionário
-- Valor de saída: VARCHAR - Tipo de especialização ou 'Geral'

CREATE OR REPLACE FUNCTION obter_tipo_funcionario(p_id_funcionario INTEGER)
RETURNS VARCHAR
LANGUAGE plpgsql
AS $$
DECLARE
    v_tipo VARCHAR;
BEGIN
    IF EXISTS (SELECT 1 FROM garcom WHERE id_funcionario = p_id_funcionario) THEN
        v_tipo := 'Garçom';
    ELSIF EXISTS (SELECT 1 FROM bartender WHERE id_funcionario = p_id_funcionario) THEN
        v_tipo := 'Bartender';
    ELSE
        v_tipo := 'Funcionário Geral';
    END IF;

    RETURN v_tipo;
END;
$$;

-- Exemplo de uso:
-- SELECT f.id, f.nome, obter_tipo_funcionario(f.id) AS tipo
-- FROM funcionario f;

-- ============================================================
-- FUNCTION 5 (EXTRA): Verificar Disponibilidade de Mesa
-- ============================================================

-- Descrição: Verifica se uma mesa pode acomodar um número específico de pessoas.
-- Parâmetros de entrada:
--   p_numero_mesa: Número da mesa
--   p_quantidade_pessoas: Quantidade de pessoas
-- Valor de saída: BOOLEAN - true se cabe, false caso contrário

CREATE OR REPLACE FUNCTION verificar_disponibilidade_mesa(
    p_numero_mesa INTEGER,
    p_quantidade_pessoas INTEGER
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_capacidade INTEGER;
BEGIN
    SELECT capacidade
    INTO v_capacidade
    FROM mesa
    WHERE numero = p_numero_mesa;

    IF v_capacidade IS NULL THEN
        RAISE EXCEPTION 'Mesa número % não existe', p_numero_mesa;
    END IF;

    RETURN p_quantidade_pessoas <= v_capacidade;
END;
$$;

-- Exemplo de uso:
-- SELECT numero, capacidade,
--        CASE WHEN verificar_disponibilidade_mesa(numero, 4) THEN 'Pode' ELSE 'Não cabe' END AS para_4_pessoas
-- FROM mesa;

-- ============================================================
-- FUNCTION 6 (EXTRA): Calcular Total de Itens em um Pedido
-- ============================================================

-- Descrição: Retorna a quantidade total de itens (produtos) em um pedido.
-- Parâmetros de entrada:
--   p_id_pedido: ID do pedido
-- Valor de saída: INTEGER - Quantidade total de itens

CREATE OR REPLACE FUNCTION calcular_total_itens_pedido(p_id_pedido INTEGER)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_total INTEGER;
BEGIN
    SELECT COALESCE(SUM(quantidade), 0)
    INTO v_total
    FROM item_pedido
    WHERE id_pedido = p_id_pedido;

    IF v_total IS NULL THEN
        v_total := 0;
    END IF;

    RETURN v_total;
END;
$$;

-- Exemplo de uso:
-- SELECT id, numero_mesa, calcular_total_itens_pedido(id) AS total_itens
-- FROM pedido;
