-- ============================================================
-- SCRIPTS SQL PARA USUÁRIOS E PERMISSÕES - SISTEMA BAR
-- Mínimo de 2 usuários (1 administrador + 1 com permissões limitadas)
-- ============================================================

-- ============================================================
-- PARTE 1: CRIAÇÃO DOS USUÁRIOS
-- ============================================================

-- Usuário 1: Administrador (acesso total)
-- Este usuário tem permissões completas no banco de dados

CREATE USER admin_bar WITH PASSWORD '2203' CREATEDB CREATEROLE;

-- Usuário 2: Usuário Operacional (permissões limitadas)
-- Este usuário pode apenas executar operações básicas no bar

CREATE USER usuario_operacional WITH PASSWORD 'senha_mari';

-- ============================================================
-- PARTE 2: CONFIGURAÇÃO DE PERMISSÕES - ADMINISTRADOR
-- ============================================================

-- O administrador recebe privilégios totais
GRANT ALL PRIVILEGES ON DATABASE monkey_bar TO admin_bar;
GRANT ALL PRIVILEGES ON SCHEMA public TO admin_bar;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO admin_bar;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO admin_bar;

-- ============================================================
-- PARTE 3: CONFIGURAÇÃO DE PERMISSÕES - USUÁRIO OPERACIONAL
-- ============================================================

-- Permissão de conexão ao banco de dados
GRANT CONNECT ON DATABASE monkey_bar TO usuario_operacional;

-- Permissão de uso do schema
GRANT USAGE ON SCHEMA public TO usuario_operacional;

-- Permissões específicas nas tabelas operacionais (SELECT, INSERT, UPDATE)
-- O usuário pode ler e modificar pedidos e itens de pedidos

GRANT SELECT, INSERT, UPDATE ON TABLE pedido TO usuario_operacional;
GRANT SELECT, INSERT, UPDATE ON TABLE item_pedido TO usuario_operacional;

-- Permissão de leitura apenas nas tabelas de referência
GRANT SELECT ON TABLE cliente TO usuario_operacional;
GRANT SELECT ON TABLE funcionario TO usuario_operacional;
GRANT SELECT ON TABLE garcom TO usuario_operacional;
GRANT SELECT ON TABLE bartender TO usuario_operacional;
GRANT SELECT ON TABLE produto TO usuario_operacional;
GRANT SELECT ON TABLE categoria TO usuario_operacional;
GRANT SELECT ON TABLE mesa TO usuario_operacional;

-- Permissão de uso de sequences (necessário para gerar IDs)
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO usuario_operacional;

-- Permissões para usar Views (acesso apenas leitura)
GRANT SELECT ON TABLE vw_resumo_vendas_diarias TO usuario_operacional;
GRANT SELECT ON TABLE vw_pedidos_detalhados TO usuario_operacional;
GRANT SELECT ON TABLE vw_produtos_mais_vendidos TO usuario_operacional;
GRANT SELECT ON TABLE vw_performance_funcionarios TO usuario_operacional;
GRANT SELECT ON TABLE vw_ocupacao_mesas TO usuario_operacional;
GRANT SELECT ON TABLE vw_analise_clientes TO usuario_operacional;

-- Permissões para executar Stored Procedures
GRANT EXECUTE ON PROCEDURE registrar_novo_pedido TO usuario_operacional;
GRANT EXECUTE ON PROCEDURE aplicar_desconto_pedido TO usuario_operacional;
GRANT EXECUTE ON PROCEDURE finalizar_pedido TO usuario_operacional;
GRANT EXECUTE ON PROCEDURE transferir_pedido_mesa TO usuario_operacional;

-- Permissões para executar Functions
GRANT EXECUTE ON FUNCTION calcular_consumo_medio_cliente TO usuario_operacional;
GRANT EXECUTE ON FUNCTION contar_funcionarios_por_tipo TO usuario_operacional;
GRANT EXECUTE ON FUNCTION calcular_receita_categoria TO usuario_operacional;
GRANT EXECUTE ON FUNCTION obter_tipo_funcionario TO usuario_operacional;
GRANT EXECUTE ON FUNCTION verificar_disponibilidade_mesa TO usuario_operacional;
GRANT EXECUTE ON FUNCTION calcular_total_itens_pedido TO usuario_operacional;

-- Negar acesso a tabelas de auditoria e tabelas sensíveis
REVOKE ALL ON TABLE auditoria_pedido FROM usuario_operacional;

-- ============================================================
-- PARTE 4: VERIFICAR PERMISSÕES ATRIBUÍDAS
-- ============================================================

-- Script para verificar permissões do admin_bar
-- Descomente a linha abaixo para visualizar:
-- SELECT * FROM information_schema.role_table_grants WHERE grantee = 'admin_bar';

-- Script para verificar permissões do usuario_operacional
-- Descomente a linha abaixo para visualizar:
-- SELECT * FROM information_schema.role_table_grants WHERE grantee = 'usuario_operacional';

-- ============================================================
-- PARTE 5: CRIAR USUÁRIO ADICIONAL DE RELATÓRIOS (OPCIONAL)
-- ============================================================

-- Usuário 3: Analista de Relatórios (permissões de leitura apenas)
-- Este usuário pode apenas ler dados via Views e Consultas

CREATE USER analista_relatorios WITH PASSWORD 'senha_relatorios_789';

-- Permissões para o analista de relatórios
GRANT CONNECT ON DATABASE monkey_bar TO analista_relatorios;
GRANT USAGE ON SCHEMA public TO analista_relatorios;

-- Acesso de leitura apenas em todas as tabelas
GRANT SELECT ON TABLE pedido TO analista_relatorios;
GRANT SELECT ON TABLE item_pedido TO analista_relatorios;
GRANT SELECT ON TABLE cliente TO analista_relatorios;
GRANT SELECT ON TABLE funcionario TO analista_relatorios;
GRANT SELECT ON TABLE garcom TO analista_relatorios;
GRANT SELECT ON TABLE bartender TO analista_relatorios;
GRANT SELECT ON TABLE produto TO analista_relatorios;
GRANT SELECT ON TABLE categoria TO analista_relatorios;
GRANT SELECT ON TABLE mesa TO analista_relatorios;
GRANT SELECT ON TABLE auditoria_pedido TO analista_relatorios;

-- Acesso total às Views
GRANT SELECT ON TABLE vw_resumo_vendas_diarias TO analista_relatorios;
GRANT SELECT ON TABLE vw_pedidos_detalhados TO analista_relatorios;
GRANT SELECT ON TABLE vw_produtos_mais_vendidos TO analista_relatorios;
GRANT SELECT ON TABLE vw_performance_funcionarios TO analista_relatorios;
GRANT SELECT ON TABLE vw_ocupacao_mesas TO analista_relatorios;
GRANT SELECT ON TABLE vw_analise_clientes TO analista_relatorios;
GRANT SELECT ON TABLE vw_auditoria_pedidos TO analista_relatorios;

-- Acesso apenas leitura a Functions
GRANT EXECUTE ON FUNCTION calcular_consumo_medio_cliente TO analista_relatorios;
GRANT EXECUTE ON FUNCTION contar_funcionarios_por_tipo TO analista_relatorios;
GRANT EXECUTE ON FUNCTION calcular_receita_categoria TO analista_relatorios;
GRANT EXECUTE ON FUNCTION obter_tipo_funcionario TO analista_relatorios;
GRANT EXECUTE ON FUNCTION calcular_total_itens_pedido TO analista_relatorios;

-- ============================================================
-- PARTE 6: TESTES DE CONEXÃO
-- ============================================================

-- Script para testar conexão como admin_bar:
-- psql -U admin_bar -d monkey_bar
-- Se solicitado, informe a senha: senha_super_segura_123

-- Script para testar conexão como usuario_operacional:
-- psql -U usuario_operacional -d monkey_bar
-- Se solicitado, informe a senha: senha_segura_456

-- Script para testar conexão como analista_relatorios:
-- psql -U analista_relatorios -d monkey_bar
-- Se solicitado, informe a senha: senha_relatorios_789

-- ============================================================
-- PARTE 7: REVOGAR PERMISSÕES (DESTRUIÇÃO - USE COM CUIDADO!)
-- ============================================================

-- Caso precise revogar todas as permissões:
-- REVOKE ALL PRIVILEGES ON DATABASE monkey_bar FROM admin_bar;
-- REVOKE ALL PRIVILEGES ON SCHEMA public FROM admin_bar;
-- REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA public FROM admin_bar;

-- Para deletar usuários (apenas se necessário):
-- DROP USER admin_bar;
-- DROP USER usuario_operacional;
-- DROP USER analista_relatorios;

-- ============================================================
-- RESUMO DE PERMISSÕES
-- ============================================================

-- ADMIN_BAR:
-- ✓ Acesso total a todas as tabelas, views, procedures e functions
-- ✓ Pode criar e deletar objetos do banco
-- ✓ Pode gerenciar usuários e permissões
-- ✓ Acesso ao histórico de auditoria

-- USUARIO_OPERACIONAL:
-- ✓ Pode inserir e atualizar pedidos
-- ✓ Pode inserir itens de pedido
-- ✓ Pode ler dados de clientes, funcionários, produtos, mesas
-- ✓ Pode usar stored procedures de operação
-- ✓ Pode usar functions de consulta
-- ✓ Pode acessar todas as views
-- ✗ Não pode deletar dados
-- ✗ Não pode criar objetos
-- ✗ Não pode ver histórico de auditoria

-- ANALISTA_RELATORIOS:
-- ✓ Pode ler todos os dados
-- ✓ Pode acessar todas as views
-- ✓ Pode usar functions de consulta
-- ✓ Pode ver histórico de auditoria
-- ✗ Não pode inserir ou modificar dados
-- ✗ Não pode executar procedures
-- ✗ Não pode criar ou deletar objetos
