-- ============================================================
-- SCRIPTS SQL PARA CONSULTAS - SISTEMA BAR
-- Mínimo de 5 consultas com múltiplos JOINs
-- ============================================================

-- CONSULTA 1: Produtos mais vendidos por categoria
-- Retorna os produtos mais vendidos com análise de receita total
-- Utiliza JOINs: produto, categoria, item_pedido

SELECT
    p.nome AS produto,
    c.nome AS categoria,
    SUM(ip.quantidade) AS total_vendido,
    SUM(ip.quantidade * ip.preco_unitario) AS receita_total
FROM produto p
JOIN categoria c ON p.id_categoria = c.id
JOIN item_pedido ip ON p.id = ip.id_produto
GROUP BY p.nome, c.nome
ORDER BY total_vendido DESC, receita_total DESC;

-- ============================================================

-- CONSULTA 2: Performance dos funcionários por especialização
-- Análise completa de vendas e pedidos atendidos por cada funcionário
-- Utiliza JOINs: funcionario, garcom, bartender, pedido

SELECT
    f.nome AS funcionario,
    CASE
        WHEN g.id_funcionario IS NOT NULL THEN 'Garçom'
        WHEN b.id_funcionario IS NOT NULL THEN 'Bartender'
        ELSE 'Funcionário Geral'
    END AS tipo,
    COALESCE(g.experiencia, 0) AS experiencia,
    COALESCE(b.especialidade, 'N/A') AS especialidade,
    COUNT(p.id) AS pedidos_atendidos,
    COALESCE(SUM(p.valor_total), 0) AS vendas_total
FROM funcionario f
LEFT JOIN garcom g ON f.id = g.id_funcionario
LEFT JOIN bartender b ON f.id = b.id_funcionario
LEFT JOIN pedido p ON f.id = p.id_funcionario
GROUP BY f.id, f.nome, g.id_funcionario, b.id_funcionario, g.experiencia, b.especialidade
ORDER BY vendas_total DESC;

-- ============================================================

-- CONSULTA 3: Relatório de vendas por período (últimos 30 dias)
-- Análise temporal de vendas com identificação de períodos
-- Utiliza JOINs: pedido

SELECT
    DATE(p.data_hora) AS data_venda,
    COUNT(p.id) AS qtd_pedidos,
    COUNT(DISTINCT p.id_cliente) AS clientes_unicos,
    SUM(p.valor_total) AS total_vendas,
    ROUND(AVG(p.valor_total), 2) AS ticket_medio
FROM pedido p
WHERE p.data_hora >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY DATE(p.data_hora)
ORDER BY data_venda DESC;

-- ============================================================

-- CONSULTA 4: Análise de ocupação e eficiência das mesas
-- Avalia a performance de cada mesa em termos de receita e utilização
-- Utiliza JOINs: mesa, pedido (LEFT JOIN)

SELECT
    m.numero AS mesa,
    m.capacidade,
    COUNT(p.id) AS pedidos_recebidos,
    COALESCE(SUM(p.valor_total), 0) AS receita_mesa,
    CASE
        WHEN COUNT(p.id) > 0 THEN ROUND(SUM(p.valor_total) / COUNT(p.id), 2)
        ELSE 0
    END AS ticket_medio_mesa,
    ROUND(COUNT(p.id)::numeric / m.capacidade, 2) AS eficiencia_por_lugar
FROM mesa m
LEFT JOIN pedido p ON m.numero = p.numero_mesa
GROUP BY m.numero, m.capacidade
ORDER BY receita_mesa DESC;

-- ============================================================

-- CONSULTA 5: Análise de consumo por categoria e cliente
-- Retorna a análise de consumo de cada categoria com identificação de clientes
-- Utiliza JOINs: categoria, produto, item_pedido, pedido, cliente

SELECT
    c.nome AS categoria,
    COUNT(DISTINCT cl.id) AS clientes_consumiram,
    COUNT(DISTINCT p.id) AS produtos_categoria,
    SUM(ip.quantidade) AS itens_vendidos,
    SUM(ip.quantidade * ip.preco_unitario) AS receita_categoria,
    ROUND(AVG(ip.preco_unitario), 2) AS preco_medio
FROM categoria c
JOIN produto p ON c.id = p.id_categoria
JOIN item_pedido ip ON p.id = ip.id_produto
JOIN pedido pe ON ip.id_pedido = pe.id
JOIN cliente cl ON pe.id_cliente = cl.id
GROUP BY c.id, c.nome
ORDER BY receita_categoria DESC;

-- ============================================================

-- CONSULTA 6 (EXTRA): Ranking de clientes por frequência e consumo
-- Identifica os clientes mais frequentes e maiores consumidores
-- Utiliza JOINs: cliente, pedido

SELECT
    c.id,
    c.nome AS cliente,
    COUNT(p.id) AS frequencia_pedidos,
    ROUND(AVG(p.valor_total), 2) AS consumo_medio,
    SUM(p.valor_total) AS consumo_total,
    RANK() OVER (ORDER BY SUM(p.valor_total) DESC) AS ranking_consumo
FROM cliente c
JOIN pedido p ON c.id = p.id_cliente
GROUP BY c.id, c.nome
ORDER BY ranking_consumo ASC;

-- ============================================================

-- CONSULTA 7 (EXTRA): Produtos de cada pedido com detalhes completos
-- Exibe todos os itens de cada pedido com informações consolidadas
-- Utiliza JOINs: pedido, item_pedido, produto, cliente, funcionario

SELECT
    p.id AS pedido_id,
    COALESCE(c.nome, 'Sem Cliente') AS cliente,
    f.nome AS funcionario,
    pr.nome AS produto,
    pr.preco AS preco_tabela,
    ip.quantidade,
    ip.preco_unitario,
    (ip.quantidade * ip.preco_unitario) AS subtotal_item,
    p.data_hora
FROM pedido p
LEFT JOIN cliente c ON p.id_cliente = c.id
JOIN funcionario f ON p.id_funcionario = f.id
JOIN item_pedido ip ON p.id = ip.id_pedido
JOIN produto pr ON ip.id_produto = pr.id
ORDER BY p.id DESC, pr.nome;
