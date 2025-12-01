-- ============================================================
-- SCRIPTS SQL PARA STORED PROCEDURES - SISTEMA BAR
-- Mínimo de 2 Stored Procedures
-- ============================================================

-- ============================================================
-- STORED PROCEDURE 1: Registrar Novo Pedido
-- ============================================================

-- Descrição: Registra um novo pedido para um cliente em uma mesa específica.
-- Parâmetros:
--   p_id_cliente (IN): ID do cliente (pode ser NULL)
--   p_id_funcionario (IN): ID do funcionário atendente (obrigatório)
--   p_numero_mesa (IN): Número da mesa (obrigatório)
--   p_id_pedido (OUT): ID do pedido criado
-- Retorno: ID do novo pedido ou exceção em caso de erro

CREATE OR REPLACE PROCEDURE registrar_novo_pedido(
    p_id_cliente IN INTEGER,
    p_id_funcionario IN INTEGER,
    p_numero_mesa IN INTEGER,
    p_id_pedido OUT INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Valida se o funcionário existe
    IF NOT EXISTS (SELECT 1 FROM funcionario WHERE id = p_id_funcionario) THEN
        RAISE EXCEPTION 'Erro: Funcionário com ID % não encontrado', p_id_funcionario;
    END IF;

    -- Valida se a mesa existe
    IF NOT EXISTS (SELECT 1 FROM mesa WHERE numero = p_numero_mesa) THEN
        RAISE EXCEPTION 'Erro: Mesa número % não encontrada', p_numero_mesa;
    END IF;

    -- Valida se o cliente existe (se informado)
    IF p_id_cliente IS NOT NULL AND NOT EXISTS (SELECT 1 FROM cliente WHERE id = p_id_cliente) THEN
        RAISE EXCEPTION 'Erro: Cliente com ID % não encontrado', p_id_cliente;
    END IF;

    -- Insere o pedido
    INSERT INTO pedido (id_cliente, id_funcionario, numero_mesa, data_hora, valor_total)
    VALUES (p_id_cliente, p_id_funcionario, p_numero_mesa, CURRENT_TIMESTAMP, 0)
    RETURNING id INTO p_id_pedido;

    RAISE NOTICE 'Sucesso: Pedido % registrado com sucesso. Funcionário: %, Mesa: %',
        p_id_pedido, p_id_funcionario, p_numero_mesa;

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Erro ao registrar pedido: %', SQLERRM;
        p_id_pedido := NULL;
END;
$$;

-- Exemplo de uso:
-- DO $$
-- DECLARE
--     v_novo_pedido INTEGER;
-- BEGIN
--     CALL registrar_novo_pedido(1, 1, 1, v_novo_pedido);
--     RAISE NOTICE 'Pedido criado: %', v_novo_pedido;
-- END;
-- $$;

-- ============================================================
-- STORED PROCEDURE 2: Aplicar Desconto em Pedido
-- ============================================================

-- Descrição: Aplica um desconto percentual a um pedido específico,
-- recalculando o valor total do pedido.
-- Parâmetros:
--   p_id_pedido (IN): ID do pedido a sofrer desconto (obrigatório)
--   p_percentual_desconto (IN): Percentual de desconto (0-100)
-- Retorno: Exceção em caso de erro, mensagem de sucesso via RAISE NOTICE

CREATE OR REPLACE PROCEDURE aplicar_desconto_pedido(
    p_id_pedido IN INTEGER,
    p_percentual_desconto IN DECIMAL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_valor_original valor_monetario;
    v_valor_desconto valor_monetario;
    v_valor_final valor_monetario;
BEGIN
    -- Valida se o pedido existe
    IF NOT EXISTS (SELECT 1 FROM pedido WHERE id = p_id_pedido) THEN
        RAISE EXCEPTION 'Erro: Pedido com ID % não encontrado', p_id_pedido;
    END IF;

    -- Valida o percentual de desconto
    IF p_percentual_desconto < 0 OR p_percentual_desconto > 100 THEN
        RAISE EXCEPTION 'Erro: Percentual de desconto deve estar entre 0 e 100';
    END IF;

    -- Obtém o valor original do pedido
    SELECT valor_total INTO v_valor_original FROM pedido WHERE id = p_id_pedido;

    -- Calcula o desconto
    v_valor_desconto := v_valor_original * (p_percentual_desconto / 100);
    v_valor_final := v_valor_original - v_valor_desconto;

    -- Atualiza o valor total do pedido
    UPDATE pedido
    SET valor_total = v_valor_final
    WHERE id = p_id_pedido;

    RAISE NOTICE 'Sucesso: Desconto de %.2f%% aplicado ao pedido %. '
                 'Valor reduzido de R$ %.2f para R$ %.2f. Economia: R$ %.2f',
        p_percentual_desconto, p_id_pedido, v_valor_original, v_valor_final, v_valor_desconto;

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Erro ao aplicar desconto: %', SQLERRM;
END;
$$;

-- Exemplo de uso:
-- CALL aplicar_desconto_pedido(1, 10);

-- ============================================================
-- STORED PROCEDURE 3 (EXTRA): Finalizar Pedido
-- ============================================================

-- Descrição: Finaliza um pedido, calculando valores finais e registrando a conclusão.
-- Parâmetros:
--   p_id_pedido (IN): ID do pedido a finalizar
-- Retorno: Mensagens de status via RAISE NOTICE

CREATE OR REPLACE PROCEDURE finalizar_pedido(p_id_pedido IN INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    v_valor_final valor_monetario;
    v_qtd_itens INTEGER;
BEGIN
    -- Valida se o pedido existe
    IF NOT EXISTS (SELECT 1 FROM pedido WHERE id = p_id_pedido) THEN
        RAISE EXCEPTION 'Erro: Pedido com ID % não encontrado', p_id_pedido;
    END IF;

    -- Obtém informações do pedido
    SELECT valor_total INTO v_valor_final FROM pedido WHERE id = p_id_pedido;
    SELECT COUNT(*) INTO v_qtd_itens FROM item_pedido WHERE id_pedido = p_id_pedido;

    -- Valida se o pedido tem itens
    IF v_qtd_itens = 0 THEN
        RAISE EXCEPTION 'Erro: Pedido % não possui itens', p_id_pedido;
    END IF;

    RAISE NOTICE 'Pedido % Finalizado:', p_id_pedido;
    RAISE NOTICE '  - Total de itens: %', v_qtd_itens;
    RAISE NOTICE '  - Valor final: R$ %.2f', v_valor_final;
    RAISE NOTICE '  - Data/Hora: %', (SELECT data_hora FROM pedido WHERE id = p_id_pedido);

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Erro ao finalizar pedido: %', SQLERRM;
END;
$$;

-- Exemplo de uso:
-- CALL finalizar_pedido(1);

-- ============================================================
-- STORED PROCEDURE 4 (EXTRA): Transferir Pedido de Mesa
-- ============================================================

-- Descrição: Transfere um pedido de uma mesa para outra.
-- Parâmetros:
--   p_id_pedido (IN): ID do pedido a transferir
--   p_numero_mesa_nova (IN): Número da nova mesa

CREATE OR REPLACE PROCEDURE transferir_pedido_mesa(
    p_id_pedido IN INTEGER,
    p_numero_mesa_nova IN INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_numero_mesa_antiga INTEGER;
BEGIN
    -- Valida se o pedido existe
    IF NOT EXISTS (SELECT 1 FROM pedido WHERE id = p_id_pedido) THEN
        RAISE EXCEPTION 'Erro: Pedido com ID % não encontrado', p_id_pedido;
    END IF;

    -- Valida se a nova mesa existe
    IF NOT EXISTS (SELECT 1 FROM mesa WHERE numero = p_numero_mesa_nova) THEN
        RAISE EXCEPTION 'Erro: Mesa número % não encontrada', p_numero_mesa_nova;
    END IF;

    -- Obtém número da mesa antiga
    SELECT numero_mesa INTO v_numero_mesa_antiga FROM pedido WHERE id = p_id_pedido;

    -- Valida se é a mesma mesa
    IF v_numero_mesa_antiga = p_numero_mesa_nova THEN
        RAISE EXCEPTION 'Erro: Pedido já está na mesa solicitada';
    END IF;

    -- Transfere o pedido
    UPDATE pedido
    SET numero_mesa = p_numero_mesa_nova
    WHERE id = p_id_pedido;

    RAISE NOTICE 'Sucesso: Pedido % transferido de Mesa % para Mesa %',
        p_id_pedido, v_numero_mesa_antiga, p_numero_mesa_nova;

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Erro ao transferir pedido: %', SQLERRM;
END;
$$;

-- Exemplo de uso:
-- CALL transferir_pedido_mesa(1, 3);
