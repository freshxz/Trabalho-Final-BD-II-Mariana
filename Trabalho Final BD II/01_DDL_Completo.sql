-- ============================================================
-- PROJETO DE BANCO DE DADOS - SISTEMA BAR
-- Sistema de Gerenciamento: Bar & Petiscaria Monkey
-- ============================================================

-- PARTE 1: CRIAÇÃO DOS DOMÍNIOS
-- ============================================================

CREATE DOMAIN codigo_id AS INTEGER CHECK (VALUE > 0);
CREATE DOMAIN valor_monetario AS DECIMAL(10,2) CHECK (VALUE >= 0);
CREATE DOMAIN telefone_br AS VARCHAR(15);

-- PARTE 2: CRIAÇÃO DAS TABELAS
-- ============================================================

-- Tabela FUNCIONARIO (entidade pai da especialização)
CREATE TABLE funcionario (
    id codigo_id PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    salario valor_monetario NOT NULL,
    telefone telefone_br
);

-- Especializações de FUNCIONARIO
CREATE TABLE garcom (
    id_funcionario codigo_id PRIMARY KEY,
    experiencia INTEGER CHECK (experiencia >= 0),
    FOREIGN KEY (id_funcionario) REFERENCES funcionario(id) ON DELETE CASCADE
);

CREATE TABLE bartender (
    id_funcionario codigo_id PRIMARY KEY,
    especialidade VARCHAR(50) NOT NULL,
    FOREIGN KEY (id_funcionario) REFERENCES funcionario(id) ON DELETE CASCADE
);

-- Tabela CLIENTE
CREATE TABLE cliente (
    id codigo_id PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    telefone telefone_br
);

-- Tabela CATEGORIA
CREATE TABLE categoria (
    id codigo_id PRIMARY KEY,
    nome VARCHAR(50) NOT NULL UNIQUE
);

-- Tabela PRODUTO
CREATE TABLE produto (
    id codigo_id PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    preco valor_monetario NOT NULL,
    id_categoria codigo_id NOT NULL,
    FOREIGN KEY (id_categoria) REFERENCES categoria(id)
);

-- Tabela MESA
CREATE TABLE mesa (
    numero INTEGER PRIMARY KEY CHECK (numero > 0),
    capacidade INTEGER NOT NULL CHECK (capacidade > 0)
);

-- Tabela PEDIDO
CREATE TABLE pedido (
    id codigo_id PRIMARY KEY,
    data_hora TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    valor_total valor_monetario DEFAULT 0,
    id_cliente codigo_id,
    id_funcionario codigo_id NOT NULL,
    numero_mesa INTEGER,
    FOREIGN KEY (id_cliente) REFERENCES cliente(id),
    FOREIGN KEY (id_funcionario) REFERENCES funcionario(id),
    FOREIGN KEY (numero_mesa) REFERENCES mesa(numero)
);

-- Tabela ITEM_PEDIDO (relacionamento N:N entre PEDIDO e PRODUTO)
CREATE TABLE item_pedido (
    id_pedido codigo_id,
    id_produto codigo_id,
    quantidade INTEGER NOT NULL CHECK (quantidade > 0),
    preco_unitario valor_monetario NOT NULL,
    PRIMARY KEY (id_pedido, id_produto),
    FOREIGN KEY (id_pedido) REFERENCES pedido(id) ON DELETE CASCADE,
    FOREIGN KEY (id_produto) REFERENCES produto(id)
);

-- PARTE 3: TRIGGERS E FUNCTIONS PARA CÁLCULO AUTOMÁTICO
-- ============================================================

-- Function para calcular o valor total do pedido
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

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger para atualizar total quando item é inserido ou atualizado
CREATE TRIGGER trigger_calcular_total
    AFTER INSERT OR UPDATE ON item_pedido
    FOR EACH ROW
    EXECUTE FUNCTION calcular_total_pedido();

-- Function para validar limite de itens
CREATE OR REPLACE FUNCTION validar_limite_itens_pedido()
RETURNS TRIGGER AS $$
DECLARE
    v_total_itens INTEGER;
BEGIN
    SELECT COUNT(DISTINCT id_produto)
    INTO v_total_itens
    FROM item_pedido
    WHERE id_pedido = NEW.id_pedido;

    IF v_total_itens >= 20 AND NOT EXISTS (
        SELECT 1 FROM item_pedido
        WHERE id_pedido = NEW.id_pedido AND id_produto = NEW.id_produto
    ) THEN
        RAISE EXCEPTION 'Limite de 20 produtos diferentes por pedido atingido';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger para validar limite de itens
CREATE TRIGGER trigger_validar_limite_itens
    BEFORE INSERT ON item_pedido
    FOR EACH ROW
    EXECUTE FUNCTION validar_limite_itens_pedido();

-- PARTE 4: DADOS DE EXEMPLO
-- ============================================================

-- Inserir categorias
INSERT INTO categoria (id, nome) VALUES
(1, 'Bebidas'),
(2, 'Petiscos'),
(3, 'Pratos Principais');

-- Inserir produtos
INSERT INTO produto (id, nome, preco, id_categoria) VALUES
(1, 'Cerveja Pilsen', 8.00, 1),
(2, 'Refrigerante Lata', 5.00, 1),
(3, 'Água Mineral', 3.00, 1),
(4, 'Batata Frita', 15.00, 2),
(5, 'Porção de Coxinha', 18.00, 2),
(6, 'Hambúrguer Artesanal', 25.00, 3),
(7, 'Caipirinha', 12.00, 1);

-- Inserir funcionários
INSERT INTO funcionario (id, nome, salario, telefone) VALUES
(1, 'João Silva', 2000.00, '11999999999'),
(2, 'Maria Santos', 2200.00, '11888888888'),
(3, 'Carlos Oliveira', 1800.00, '11777777777');

-- Inserir especializações
INSERT INTO garcom (id_funcionario, experiencia) VALUES
(1, 3),
(3, 1);

INSERT INTO bartender (id_funcionario, especialidade) VALUES
(2, 'Drinks e Coquetéis');

-- Inserir clientes
INSERT INTO cliente (id, nome, telefone) VALUES
(1, 'Pedro Costa', '11666666666'),
(2, 'Ana Ferreira', '11555555555'),
(3, 'Roberto Lima', '11444444444');

-- Inserir mesas
INSERT INTO mesa (numero, capacidade) VALUES
(1, 4),
(2, 2),
(3, 6),
(4, 4);

-- Inserir pedidos
INSERT INTO pedido (id, id_cliente, id_funcionario, numero_mesa) VALUES
(1, 1, 1, 1),
(2, 2, 2, 2),
(3, 3, 1, 3);

-- Inserir itens dos pedidos
INSERT INTO item_pedido (id_pedido, id_produto, quantidade, preco_unitario) VALUES
(1, 1, 2, 8.00),   -- 2 cervejas
(1, 4, 1, 15.00),  -- 1 batata frita
(2, 7, 1, 12.00),  -- 1 caipirinha
(2, 5, 1, 18.00),  -- 1 porção coxinha
(3, 6, 2, 25.00),  -- 2 hambúrgueres
(3, 2, 3, 5.00);   -- 3 refrigerantes
