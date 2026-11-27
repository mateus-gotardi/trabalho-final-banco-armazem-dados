-- ============================================================
-- CONFERÊNCIA DE CONTAGENS (Origem válida vs. Destino)
-- ============================================================
SELECT
  (SELECT COUNT(*)
   FROM stg_olist_order_items i
   JOIN stg_olist_orders o ON TRIM(o.order_id) = TRIM(i.order_id)
   WHERE o.order_status NOT IN ('canceled', 'unavailable')) AS itens_validos_origem,
  (SELECT COUNT(*) FROM fato_venda_item) AS itens_destino,
  (SELECT COUNT(*) FROM dim_tempo)       AS total_dias,
  (SELECT COUNT(*) FROM dim_produto)     AS total_produtos,
  (SELECT COUNT(*) FROM dim_cliente)     AS total_clientes,
  (SELECT COUNT(*) FROM dim_vendedor)    AS total_vendedores;

-- ============================================================
-- PERGUNTA 1: Faturamento por categoria de produto por ano (Top 10)
-- ============================================================
SELECT t.ano,
       p.categoria,
       SUM(f.quantidade)    AS itens_vendidos,
       SUM(f.valor_produto) AS faturamento_produtos
FROM fato_venda_item f
  JOIN dim_produto p ON p.sk_produto = f.sk_produto
  JOIN dim_tempo t   ON t.sk_tempo   = f.sk_tempo
GROUP BY t.ano, p.categoria
ORDER BY faturamento_produtos DESC
LIMIT 10;

-- ============================================================
-- PERGUNTA 2: Quantidade de itens e faturamento por UF e região do cliente
-- ============================================================
SELECT c.regiao,
       c.uf,
       SUM(f.quantidade)       AS itens_vendidos,
       SUM(f.valor_total_item) AS receita_total_com_frete
FROM fato_venda_item f
  JOIN dim_cliente c ON c.sk_cliente = f.sk_cliente
GROUP BY c.regiao, c.uf
ORDER BY itens_vendidos DESC;

-- ============================================================
-- PERGUNTA 3: Valor médio e total de frete por categoria (Top 10 maiores fretes médios)
-- ============================================================
SELECT p.categoria,
       COUNT(*)                    AS total_itens,
       ROUND(AVG(f.valor_frete), 2) AS frete_medio,
       SUM(f.valor_frete)          AS frete_total
FROM fato_venda_item f
  JOIN dim_produto p ON p.sk_produto = f.sk_produto
GROUP BY p.categoria
HAVING COUNT(*) >= 100
ORDER BY frete_medio DESC
LIMIT 10;

-- ============================================================
-- PERGUNTA 4: Faturamento e volume de pedidos por dia da semana
-- ============================================================
SELECT t.dia_semana,
       t.fim_de_semana,
       COUNT(DISTINCT f.order_id) AS total_pedidos,
       SUM(f.valor_produto)       AS faturamento_produtos
FROM fato_venda_item f
  JOIN dim_tempo t ON t.sk_tempo = f.sk_tempo
GROUP BY t.dia_semana, t.fim_de_semana
ORDER BY faturamento_produtos DESC;

-- ============================================================
-- PERGUNTA 5: Volume de vendas por estado do vendedor por trimestre
-- ============================================================
SELECT v.uf AS uf_vendedor,
       t.ano,
       t.trimestre,
       SUM(f.quantidade)    AS itens_vendidos,
       SUM(f.valor_produto) AS faturamento_vendedor
FROM fato_venda_item f
  JOIN dim_vendedor v ON v.sk_vendedor = f.sk_vendedor
  JOIN dim_tempo t    ON t.sk_tempo    = f.sk_tempo
GROUP BY v.uf, t.ano, t.trimestre
ORDER BY faturamento_vendedor DESC
LIMIT 15;