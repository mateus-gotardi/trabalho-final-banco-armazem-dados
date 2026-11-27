-- ============================================================
-- Projeto 2o Bimestre · DW E-Commerce Olist (ELT)
-- ============================================================

DROP TABLE IF EXISTS fato_venda_item;
DROP TABLE IF EXISTS dim_tempo;
DROP TABLE IF EXISTS dim_produto;
DROP TABLE IF EXISTS dim_cliente;
DROP TABLE IF EXISTS dim_vendedor;

-- ---------- DIMENSÕES ----------
CREATE TABLE dim_tempo (
  sk_tempo      INT         PRIMARY KEY,
  data          DATE        NOT NULL UNIQUE,
  dia           TINYINT     NOT NULL,
  mes           TINYINT     NOT NULL,
  nome_mes      VARCHAR(15) NOT NULL,
  trimestre     TINYINT     NOT NULL,
  ano           SMALLINT    NOT NULL,
  dia_semana    VARCHAR(15) NOT NULL,
  fim_de_semana CHAR(3)     NOT NULL
) ENGINE=InnoDB;

CREATE TABLE dim_produto (
  sk_produto INT         AUTO_INCREMENT PRIMARY KEY,
  product_id VARCHAR(40) NOT NULL UNIQUE,
  categoria  VARCHAR(80) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE dim_cliente (
  sk_cliente  INT         AUTO_INCREMENT PRIMARY KEY,
  customer_id VARCHAR(40) NOT NULL UNIQUE,
  cidade      VARCHAR(80) NOT NULL,
  uf          CHAR(2)     NOT NULL,
  regiao      VARCHAR(15) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE dim_vendedor (
  sk_vendedor INT         AUTO_INCREMENT PRIMARY KEY,
  seller_id   VARCHAR(40) NOT NULL UNIQUE,
  cidade      VARCHAR(80) NOT NULL,
  uf          CHAR(2)     NOT NULL,
  regiao      VARCHAR(15) NOT NULL
) ENGINE=InnoDB;

-- ---------- TABELA FATO ----------
-- Grão: um item de produto vendido dentro de um pedido válido (não cancelado/indisponível)
CREATE TABLE fato_venda_item (
  order_id         VARCHAR(40)   NOT NULL,
  order_item_id    INT           NOT NULL,
  sk_tempo         INT           NOT NULL,
  sk_produto       INT           NOT NULL,
  sk_cliente       INT           NOT NULL,
  sk_vendedor      INT           NOT NULL,
  quantidade       INT           NOT NULL,
  valor_produto    DECIMAL(10,2) NOT NULL,
  valor_frete      DECIMAL(10,2) NOT NULL,
  valor_total_item DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (order_id, order_item_id),
  CONSTRAINT fk_fato_tempo    FOREIGN KEY (sk_tempo)    REFERENCES dim_tempo(sk_tempo),
  CONSTRAINT fk_fato_produto  FOREIGN KEY (sk_produto)  REFERENCES dim_produto(sk_produto),
  CONSTRAINT fk_fato_cliente  FOREIGN KEY (sk_cliente)  REFERENCES dim_cliente(sk_cliente),
  CONSTRAINT fk_fato_vendedor FOREIGN KEY (sk_vendedor) REFERENCES dim_vendedor(sk_vendedor)
) ENGINE=InnoDB;

-- ---------- CARGA DAS DIMENSÕES (T do ELT) ----------

-- 1. dim_tempo (datas distintas de compra dos pedidos válidos)
INSERT INTO dim_tempo (sk_tempo, data, dia, mes, nome_mes, trimestre, ano, dia_semana, fim_de_semana)
SELECT DISTINCT
  CAST(DATE_FORMAT(DATE(order_purchase_timestamp), '%Y%m%d') AS UNSIGNED),
  DATE(order_purchase_timestamp),
  DAY(order_purchase_timestamp),
  MONTH(order_purchase_timestamp),
  ELT(MONTH(order_purchase_timestamp), 'janeiro','fevereiro','março','abril','maio','junho',
      'julho','agosto','setembro','outubro','novembro','dezembro'),
  QUARTER(order_purchase_timestamp),
  YEAR(order_purchase_timestamp),
  ELT(DAYOFWEEK(order_purchase_timestamp), 'domingo','segunda','terça','quarta','quinta','sexta','sábado'),
  IF(DAYOFWEEK(order_purchase_timestamp) IN (1,7), 'sim', 'não')
FROM stg_olist_orders
WHERE order_purchase_timestamp IS NOT NULL
  AND order_status NOT IN ('canceled', 'unavailable');

-- 2. dim_produto (trata nulos e substitui '_' por espaço em maiúsculas)
INSERT INTO dim_produto (product_id, categoria)
SELECT DISTINCT
  TRIM(product_id),
  UPPER(REPLACE(COALESCE(NULLIF(TRIM(product_category_name), ''), 'SEM_CATEGORIA'), '_', ' '))
FROM stg_olist_products
WHERE product_id IS NOT NULL;

-- 3. dim_cliente (padroniza cidade em maiúsculas e deriva região a partir da UF)
INSERT INTO dim_cliente (customer_id, cidade, uf, regiao)
SELECT DISTINCT
  TRIM(customer_id),
  UPPER(TRIM(customer_city)),
  UPPER(TRIM(customer_state)),
  CASE
    WHEN UPPER(TRIM(customer_state)) IN ('SP','RJ','MG','ES') THEN 'Sudeste'
    WHEN UPPER(TRIM(customer_state)) IN ('PR','SC','RS') THEN 'Sul'
    WHEN UPPER(TRIM(customer_state)) IN ('DF','GO','MT','MS') THEN 'Centro-Oeste'
    WHEN UPPER(TRIM(customer_state)) IN ('BA','PE','CE','RN','PB','AL','SE','PI','MA') THEN 'Nordeste'
    ELSE 'Norte'
  END
FROM stg_olist_customers
WHERE customer_id IS NOT NULL;

-- 4. dim_vendedor (padroniza cidade em maiúsculas e deriva região a partir da UF)
INSERT INTO dim_vendedor (seller_id, cidade, uf, regiao)
SELECT DISTINCT
  TRIM(seller_id),
  UPPER(TRIM(seller_city)),
  UPPER(TRIM(seller_state)),
  CASE
    WHEN UPPER(TRIM(seller_state)) IN ('SP','RJ','MG','ES') THEN 'Sudeste'
    WHEN UPPER(TRIM(seller_state)) IN ('PR','SC','RS') THEN 'Sul'
    WHEN UPPER(TRIM(seller_state)) IN ('DF','GO','MT','MS') THEN 'Centro-Oeste'
    WHEN UPPER(TRIM(seller_state)) IN ('BA','PE','CE','RN','PB','AL','SE','PI','MA') THEN 'Nordeste'
    ELSE 'Norte'
  END
FROM stg_olist_sellers
WHERE seller_id IS NOT NULL;

-- ---------- CARGA DA TABELA FATO ----------
INSERT INTO fato_venda_item (
  order_id, order_item_id, sk_tempo, sk_produto, sk_cliente, sk_vendedor,
  quantidade, valor_produto, valor_frete, valor_total_item
)
SELECT
  TRIM(i.order_id),
  i.order_item_id,
  t.sk_tempo,
  dp.sk_produto,
  dc.sk_cliente,
  dv.sk_vendedor,
  1,
  i.price,
  i.freight_value,
  i.price + i.freight_value
FROM stg_olist_order_items i
  JOIN stg_olist_orders o ON TRIM(o.order_id) = TRIM(i.order_id)
  JOIN dim_tempo t        ON t.data = DATE(o.order_purchase_timestamp)
  JOIN dim_produto dp     ON dp.product_id = TRIM(i.product_id)
  JOIN dim_cliente dc     ON dc.customer_id = TRIM(o.customer_id)
  JOIN dim_vendedor dv    ON dv.seller_id = TRIM(i.seller_id)
WHERE o.order_status NOT IN ('canceled', 'unavailable');