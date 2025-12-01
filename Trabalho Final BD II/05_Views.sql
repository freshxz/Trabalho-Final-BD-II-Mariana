-- ============================================================
-- SCRIPTS SQL PARA VIEWS - SISTEMA BAR
-- Mínimo de 2 Views
-- ============================================================

-- ============================================================
-- VIEW 1: Resumo de Vendas Diárias
-- ============================================================

-- Descrição: Fornece um resumo consolidado das vendas do dia,
-- incluindo quantidade de pedidos, clientes únicos, total de vendas e ticket médio.

CREATE OR REPLACE VIEW vw_resumo_vendas_diarias AS
SELECT
    DATE(p.data_hora) AS data_venda,
    COUNT(p.id) AS total_pedidos,
    COUNT(DISTINCT p.id_cliente) AS total_clientes_unicos,
    SUM(p.valor_total) AS total_vendas,
    ROUND(AVG(p.valor_total), 2) AS ticket_medio,
    ROUND(SUM(p.valor_total) / COUNT(p.id), 2) AS lucro_por_pedido
FROM pedido p
GROUP BY DATE(p.data_hora)
ORDER BY data_venda DESC;

-- Exemplo de uso:
-- SELECT * FROM vw_resumo_vendas_diarias;
-- SELECT * FROM vw_resumo_vendas_diarias WHERE data_venda = CURRENT_DATE;

-- ============================================================
-- VIEW 2: Detalhes de Pedidos com Nomes Formatados
-- ============================================================

-- Descrição: Exibe todos os pedidos com informações detalhadas
-- incluindo nome do cliente, funcionário responsável, mesa e valor total formatado.

CREATE OR REPLACE VIEW vw_pedidos_detalhados AS
SELECT
    p.id AS id_pedido,
    COALESCE(c.nome, 'Sem Cliente Registrado') AS cliente,
    f.nome AS funcionario_responsavel,
    p.numero_mesa AS mesa,
    p.data_hora AS data_hora_pedido,
    CONCAT('R$ ', TO_CHAR(p.valor_total, '999.99')) AS valor_total_formatado,
    COUNT(DISTINCT ip.id_produto) AS total_itens_pedido,
    (SELECT COUNT(DISTINCT id_produto)
     FROM item_pedido WHERE id_pedido = p.id) AS quantidade_produtos_diferentes
FROM pedido p
LEFT JOIN cliente c ON p.id_cliente = c.id
JOIN funcionario f ON p.id_funcionario = f.id
LEFT JOIN item_pedido ip ON p.id = ip.id_pedido
GROUP BY p.id, c.nome, f.nome, p.numero_mesa, p.data_hora, p.valor_total
ORDER BY p.data_hora DESC;

-- Exemplo de uso:
-- SELECT * FROM vw_pedidos_detalhados;
-- SELECT * FROM vw_pedidos_detalhados WHERE data_hora_pedido::date = CURRENT_DATE;

-- ============================================================
-- VIEW 3 (EXTRA): Produtos Mais Vendidos
-- ============================================================

-- Descrição: Lista os produtos ordenados por quantidade vendida,
-- incluindo categoria e receita gerada.

CREATE OR REPLACE VIEW vw_produtos_mais_vendidos AS
SELECT
    p.id,
    p.nome AS produto,
    c.nome AS categoria,
    SUM(ip.quantidade) AS total_vendido,
    ROUND(AVG(ip.preco_unitario), 2) AS preco_medio,
    SUM(ip.quantidade * ip.preco_unitario) AS receita_total,
    RANK() OVER (PARTITION BY c.id ORDER BY SUM(ip.quantidade) DESC) AS ranking_na_categoria
FROM produto p
JOIN categoria c ON p.id_categoria = c.id
JOIN item_pedido ip ON p.id = ip.id_produto
GROUP BY p.id, p.nome, c.id, c.nome
ORDER BY total_vendido DESC;

-- Exemplo de uso:
-- SELECT * FROM vw_produtos_mais_vendidos;
-- SELECT * FROM vw_produtos_mais_vendidos WHERE categoria = 'Bebidas';

-- ============================================================
-- VIEW 4 (EXTRA): Performance de Funcionários
-- ============================================================

-- Descrição: Exibe a performance de cada funcionário com suas
-- especialidades, número de pedidos atendidos e vendas totais.

CREATE OR REPLACE VIEW vw_performance_funcionarios AS
SELECT
    f.id,
    f.nome AS funcionario,
    CASE
        WHEN g.id_funcionario IS NOT NULL THEN 'Garçom'
        WHEN b.id_funcionario IS NOT NULL THEN 'Bartender'
        ELSE 'Funcionário Geral'
    END AS tipo,
    COALESCE(g.experiencia, 0) AS experiencia_anos,
    COALESCE(b.especialidade, 'N/A') AS especialidade,
    COALESCE(f.salario, 0) AS salario,
    COUNT(DISTINCT p.id) AS total_pedidos,
    COALESCE(SUM(p.valor_total), 0) AS vendas_total,
    ROUND(COALESCE(AVG(p.valor_total), 0), 2) AS ticket_medio_funcionario,
    ROUND(COALESCE(SUM(p.valor_total), 0) / NULLIF(COUNT(DISTINCT p.id), 0), 2) AS lucro_por_pedido
FROM funcionario f
LEFT JOIN garcom g ON f.id = g.id_funcionario
LEFT JOIN bartender b ON f.id = b.id_funcionario
LEFT JOIN pedido p ON f.id = p.id_funcionario
GROUP BY f.id, f.nome, g.id_funcionario, b.id_funcionario, f.salario, 
         g.experiencia, b.especialidade
ORDER BY vendas_total DESC;

-- Exemplo de uso:
-- SELECT * FROM vw_performance_funcionarios;
-- SELECT * FROM vw_performance_funcionarios WHERE tipo = 'Garçom';

-- ============================================================
-- VIEW 5 (EXTRA): Ocupação das Mesas
-- ============================================================

-- Descrição: Mostra a ocupação e performance de cada mesa,
-- incluindo capacidade, número de pedidos e receita gerada.

CREATE OR REPLACE VIEW vw_ocupacao_mesas AS
SELECT
    m.numero AS mesa,
    m.capacidade,
    COUNT(DISTINCT p.id) AS total_pedidos,
    COUNT(DISTINCT p.id_cliente) AS clientes_diferentes,
    COALESCE(SUM(p.valor_total), 0) AS receita_mesa,
    ROUND(COALESCE(AVG(p.valor_total), 0), 2) AS ticket_medio_mesa,
    ROUND(COALESCE(COUNT(p.id)::numeric / m.capacidade, 0), 2) AS eficiencia,
    CASE
        WHEN COUNT(p.id) = 0 THEN 'Sem uso'
        WHEN ROUND(COUNT(p.id)::numeric / m.capacidade, 2) < 0.5 THEN 'Baixa ocupação'
        WHEN ROUND(COUNT(p.id)::numeric / m.capacidade, 2) < 1.0 THEN 'Média ocupação'
        ELSE 'Alta ocupação'
    END AS status_ocupacao
FROM mesa m
LEFT JOIN pedido p ON m.numero = p.numero_mesa
GROUP BY m.numero, m.capacidade
ORDER BY receita_mesa DESC;

-- Exemplo de uso:
-- SELECT * FROM vw_ocupacao_mesas;
-- SELECT * FROM vw_ocupacao_mesas WHERE status_ocupacao = 'Alta ocupação';

-- ============================================================
-- VIEW 6 (EXTRA): Análise de Clientes
-- ============================================================

-- Descrição: Fornece análise de comportamento dos clientes,
-- incluindo frequência de visitas, consumo total e ticket médio.

CREATE OR REPLACE VIEW vw_analise_clientes AS
SELECT
    c.id,
    c.nome AS cliente,
    COUNT(DISTINCT p.id) AS frequencia_visitas,
    COALESCE(SUM(p.valor_total), 0) AS consumo_total,
    ROUND(COALESCE(AVG(p.valor_total), 0), 2) AS ticket_medio_cliente,
    MAX(p.data_hora) AS ultima_visita,
    RANK() OVER (ORDER BY SUM(p.valor_total) DESC) AS ranking_consumo
FROM cliente c
LEFT JOIN pedido p ON c.id = p.id_cliente
GROUP BY c.id, c.nome
ORDER BY consumo_total DESC;

-- Exemplo de uso:
-- SELECT * FROM vw_analise_clientes;
-- SELECT * FROM vw_analise_clientes WHERE frequencia_visitas > 2;
