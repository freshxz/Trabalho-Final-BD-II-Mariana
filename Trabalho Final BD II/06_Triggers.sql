-- ============================================================
-- SCRIPTS SQL PARA TRIGGERS - SISTEMA BAR
-- Mínimo de 1 Trigger
-- ============================================================

-- ============================================================
-- TRIGGER 1: Calcular Valor Total do Pedido (Já Existente)
-- ============================================================

-- Descrição: Atualiza automaticamente o valor total de um pedido
-- quando um item é inserido ou atualizado na tabela item_pedido.
-- Utiliza uma function que calcula a soma de todos os itens do pedido.

CREATE OR REPLACE FUNCTION calcular_total_pedido()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE pedido
    SET valor_total = (
        SELECT COALESCE(SUM(quantidade * preco_unitario), 0)
        FROM item_pedido
        WHERE id_pedido = NEW.id_pedido
    )
    WHERE id = NEW.id_pedido;

    RAISE NOTICE 'Valor total do pedido % atualizado', NEW.id_pedido;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger para atualizar total quando item é inserido ou atualizado
CREATE TRIGGER trigger_calcular_total
    AFTER INSERT OR UPDATE ON item_pedido
    FOR EACH ROW
    EXECUTE FUNCTION calcular_total_pedido();

-- Exemplo de uso (testando):
-- INSERT INTO item_pedido (id_pedido, id_produto, quantidade, preco_unitario)
-- VALUES (1, 1, 1, 8.00);
-- SELECT valor_total FROM pedido WHERE id = 1;

-- ============================================================
-- TRIGGER 2: Validar Limite de Itens por Pedido
-- ============================================================

-- Descrição: Impede que um pedido tenha mais de 20 itens diferentes,
-- mantendo a operacionalidade do sistema. Lança exceção se o limite for atingido.

CREATE OR REPLACE FUNCTION validar_limite_itens_pedido()
RETURNS TRIGGER AS $$
DECLARE
    v_total_itens INTEGER;
BEGIN
    -- Conta quantos produtos diferentes já existem no pedido
    SELECT COUNT(DISTINCT id_produto)
    INTO v_total_itens
    FROM item_pedido
    WHERE id_pedido = NEW.id_pedido;

    -- Se o novo item ultrapassaria o limite
    IF v_total_itens >= 20 AND NOT EXISTS (
        SELECT 1 FROM item_pedido
        WHERE id_pedido = NEW.id_pedido AND id_produto = NEW.id_produto
    ) THEN
        RAISE EXCEPTION 'Limite de 20 produtos diferentes por pedido atingido. Pedido: %', NEW.id_pedido;
    END IF;

    RAISE NOTICE 'Item % adicionado ao pedido %. Total de itens: %',
        NEW.id_produto, NEW.id_pedido, v_total_itens + 1;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_validar_limite_itens
    BEFORE INSERT ON item_pedido
    FOR EACH ROW
    EXECUTE FUNCTION validar_limite_itens_pedido();

-- Exemplo de uso (testando):
-- INSERT INTO item_pedido (id_pedido, id_produto, quantidade, preco_unitario)
-- VALUES (2, 2, 1, 5.00);

-- ============================================================
-- TRIGGER 3 (EXTRA): Registrar Auditoria de Alterações de Pedido
-- ============================================================

-- Descrição: Mantém um registro de todas as alterações feitas na tabela pedido,
-- criando um log de auditoria com data, hora, usuário e tipo de operação.

-- Tabela de auditoria (executar antes do trigger)
CREATE TABLE IF NOT EXISTS auditoria_pedido (
    id_auditoria SERIAL PRIMARY KEY,
    id_pedido INTEGER,
    operacao VARCHAR(10),
    valor_anterior DECIMAL(10,2),
    valor_novo DECIMAL(10,2),
    data_hora_operacao TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    usuario_operacao VARCHAR(100),
    descricao TEXT
);

CREATE OR REPLACE FUNCTION auditar_alteracao_pedido()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO auditoria_pedido (id_pedido, operacao, valor_novo, usuario_operacao, descricao)
        VALUES (NEW.id, 'INSERT', NEW.valor_total, CURRENT_USER,
                'Novo pedido criado - Cliente: ' || COALESCE(NEW.id_cliente::text, 'NULL') ||
                ' - Mesa: ' || COALESCE(NEW.numero_mesa::text, 'NULL'));
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO auditoria_pedido (id_pedido, operacao, valor_anterior, valor_novo, usuario_operacao, descricao)
        VALUES (NEW.id, 'UPDATE', OLD.valor_total, NEW.valor_total, CURRENT_USER,
                'Pedido atualizado');
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO auditoria_pedido (id_pedido, operacao, valor_anterior, usuario_operacao, descricao)
        VALUES (OLD.id, 'DELETE', OLD.valor_total, CURRENT_USER,
                'Pedido deletado');
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_auditoria_pedido
    AFTER INSERT OR UPDATE OR DELETE ON pedido
    FOR EACH ROW
    EXECUTE FUNCTION auditar_alteracao_pedido();

-- Exemplo de uso (testando):
-- UPDATE pedido SET valor_total = 100.00 WHERE id = 1;
-- SELECT * FROM auditoria_pedido;

-- ============================================================
-- TRIGGER 4 (EXTRA): Validar Quantidade Positiva em Item
-- ============================================================

-- Descrição: Garante que a quantidade de um item nunca seja negativa
-- ou zero quando inserida ou atualizada.

CREATE OR REPLACE FUNCTION validar_quantidade_item()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.quantidade <= 0 THEN
        RAISE EXCEPTION 'Quantidade do item deve ser maior que zero. Quantidade fornecida: %', NEW.quantidade;
    END IF;

    IF NEW.preco_unitario < 0 THEN
        RAISE EXCEPTION 'Preço unitário não pode ser negativo. Preço: R$ %.2f', NEW.preco_unitario;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_validar_quantidade
    BEFORE INSERT OR UPDATE ON item_pedido
    FOR EACH ROW
    EXECUTE FUNCTION validar_quantidade_item();

-- Exemplo de uso (testando - isso gerará erro):
-- INSERT INTO item_pedido (id_pedido, id_produto, quantidade, preco_unitario)
-- VALUES (1, 1, 0, 8.00);  -- Vai dar erro: quantidade deve ser > 0

-- ============================================================
-- TRIGGER 5 (EXTRA): Atualizar Timestamp de Modificação
-- ============================================================

-- Descrição: Atualiza um campo de timestamp sempre que um pedido é modificado.
-- (Requer adicionar coluna updated_at na tabela pedido)

-- Antes, adicione esta coluna:
-- ALTER TABLE pedido ADD COLUMN updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP;

CREATE OR REPLACE FUNCTION atualizar_timestamp_pedido()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_atualizar_timestamp
    BEFORE UPDATE ON pedido
    FOR EACH ROW
    EXECUTE FUNCTION atualizar_timestamp_pedido();

-- ============================================================
-- TRIGGER 6 (EXTRA): Impedir Atualização de Pedido Finalizado
-- ============================================================

-- Descrição: Impede que um pedido marcado como finalizado seja modificado.
-- (Requer adicionar coluna status na tabela pedido)

-- Antes, adicione esta coluna:
-- ALTER TABLE pedido ADD COLUMN status VARCHAR(20) DEFAULT 'aberto';

CREATE OR REPLACE FUNCTION prevenir_atualizacao_pedido_finalizado()
RETURNS TRIGGER AS $$
BEGIN
    -- Verificar se o status é 'finalizado'
    IF (SELECT status FROM pedido WHERE id = NEW.id) = 'finalizado' THEN
        RAISE EXCEPTION 'Não é possível modificar um pedido finalizado. ID do pedido: %', NEW.id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_prevenir_atualizacao_finalizado
    BEFORE UPDATE ON pedido
    FOR EACH ROW
    EXECUTE FUNCTION prevenir_atualizacao_pedido_finalizado();

-- ============================================================
-- VIEWS PARA MONITORAR TRIGGERS
-- ============================================================

-- View para consultar o histórico de auditoria
CREATE OR REPLACE VIEW vw_auditoria_pedidos AS
SELECT
    id_auditoria,
    id_pedido,
    operacao,
    valor_anterior,
    valor_novo,
    data_hora_operacao,
    usuario_operacao,
    descricao
FROM auditoria_pedido
ORDER BY data_hora_operacao DESC;


