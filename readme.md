# Data Warehouse de E-Commerce Brasileiro (Olist) — Projeto 2º Bimestre (P2)

**Disciplina:** Banco de Dados · FATEC Jundiaí · CST em Ciência de Dados (2026-2)  

**Aluno:** Mateus de Aguiar Gotardi

**Ambiente Hop Web:** Banco `etl_aluno18` (conta Google de Mateus Gotardi - mateus.gotardi@gmail.com)  

**Repositório:** https://github.com/mateus-gotardi/trabalho-final-banco-armazem-dados

**Data da extração/download:** 20/11/2026

---

## 1. Fonte de Dados e Extração

* **Base pública:** Brazilian E-Commerce Public Dataset by Olist  
* **Link oficial:** https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce  
* **Arquivos utilizados (5 CSVs):**
  1. `olist_orders_dataset.csv` — Cabeçalho dos pedidos (datas de compra/entrega e status).
  2. `olist_order_items_dataset.csv` — Itens vendidos por pedido, preços e valores de frete.
  3. `olist_products_dataset.csv` — Catálogo de produtos e categorias.
  4. `olist_customers_dataset.csv` — Localização (cidade e UF) dos clientes por pedido.
  5. `olist_sellers_dataset.csv` — Localização (cidade e UF) dos vendedores.

### Perfilamento Inicial dos Dados
* **Formato e codificação:** Arquivos CSV separados por vírgula (`,`), delimitador de texto por aspas duplas (`"`), codificação `UTF-8` e cabeçalho na primeira linha.
* **Datas e números:** Timestamps no formato `yyyy-MM-dd HH:mm:ss` e valores monetários com ponto decimal (`.`).
* **Tratamentos identificados:** Remoção de espaços em branco nas extremidades (`Trim type = both`), tratamento de categorias nulas/vazias e exclusão de pedidos cancelados ou indisponíveis (`canceled`, `unavailable`) na carga analítica. Dados pessoais sensíveis (como nomes ou documentos) não existem na base pública, atendendo aos princípios de minimização de dados (LGPD).

---

## 2. Modelagem Dimensional (Esquema Estrela)

* **Processo de negócio:** Venda de itens em pedidos de e-commerce.
* **Grão da tabela fato (`fato_venda_item`):** Cada linha representa **um item de produto vendido dentro de um pedido válido** (`order_id`, `order_item_id`).
* **Justificativa do modelo:** O esquema estrela foi adotado para evitar múltiplas junções normalizadas durante as consultas analíticas. A tabela fato concentra as chaves estrangeiras e as medidas aditivas (`quantidade`, `valor_produto`, `valor_frete`, `valor_total_item`), enquanto as quatro dimensões (`dim_tempo`, `dim_produto`, `dim_cliente` e `dim_vendedor`) utilizam chaves substitutas (`sk_*`) e armazenam os atributos descritivos e hierarquias pré-calculadas (como trimestre, fim de semana e macrorregião geográfica).

---

## 3. Passo a Passo para Reprodução

1. **Obtenção dos artefatos:** Clonar este repositório (ou baixar os arquivos versionados) e obter os 5 arquivos `.csv` diretamente no Kaggle pelo link oficial.
2. **Upload no Hop Web:** Acessar `rafaelgross.com.br/etl` com a conta Google, abrir **Meus arquivos** (`${PROJECT_HOME}`) e enviar os 5 arquivos `.csv` da Olist (`olist_orders_dataset.csv`, `olist_order_items_dataset.csv`, `olist_products_dataset.csv`, `olist_customers_dataset.csv` e `olist_sellers_dataset.csv`) junto com o script `elt_olist.sql`.
3. **Criação das tabelas de Staging:** No menu **Database** $\rightarrow$ `banco` $\rightarrow$ `etl_aluno[NN]` $\rightarrow$ **New SQL editor**, executar o script `cria tabelas stage.sql` para criar as 5 tabelas de staging (`stg_olist_orders`, `stg_olist_order_items`, `stg_olist_products`, `stg_olist_customers`, `stg_olist_sellers`).
4. **Execução das Pipelines de Staging (`.hpl`):** Cada pipeline lê o respectivo CSV via *CSV file input* (com `UTF-8`, separador `,`, aspas `"` e `Trim type = both`) e grava na tabela de staging correspondente via *Table output* com **Truncate table** ativado:
   * `stg_orders.hpl` $\rightarrow$ `stg_olist_orders`
   * `stg_order_itens.hpl` $\rightarrow$ `stg_olist_order_items`
   * `stg_products.hpl` $\rightarrow$ `stg_olist_products`
   * `stg_costumers.hpl` $\rightarrow$ `stg_olist_customers`
   * `stg_sellers.hpl` $\rightarrow$ `stg_olist_sellers`
5. **Transformação e Carga do DW (`elt_olist.sql`):** O script SQL recria as tabelas dimensionais e a fato com chaves primárias e estrangeiras ativas, padroniza strings (`UPPER`, `TRIM`, substituição de `_` por espaço), converte categorias nulas em `'SEM CATEGORIA'`, deriva a macrorregião brasileira a partir da UF, gera a dimensão calendário e substitui as chaves naturais pelas chaves substitutas (`sk_*`) na `fato_venda_item`.
6. **Orquestração via Workflow (`workflow-etl.hwf`):** Executar o workflow completo (`Start` $\rightarrow$ 5 pipelines de staging $\rightarrow$ ação `SQL` executando `${PROJECT_HOME}/elt_olist.sql` $\rightarrow$ `Success`).
7. **Conferência e Análise (`analise_olist.sql`):** Executar as consultas de auditoria de contagem e as 5 perguntas de negócio no editor de SQL.
   
---

## 4. Conferência de Carga (Origem vs. Destino)

A consulta de conferência comprovou integridade total entre os itens de pedidos válidos na staging e os registros carregados na tabela fato, sem perda de linhas:

| Métrica | Quantidade |
| :--- | :---: |
| `itens_validos_origem` (staging sem `canceled`/`unavailable`) | **112.101** |
| `itens_destino` (`fato_venda_item`) | **112.101** |
| `total_dias` (`dim_tempo`) | **614** |
| `total_produtos` (`dim_produto`) | **32.951** |
| `total_clientes` (`dim_cliente`) | **99.441** |
| `total_vendedores` (`dim_vendedor`) | **3.095** |

---

## 5. Dicionário de Dados do Data Warehouse

### `dim_tempo` (Dimensão Calendário)
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `sk_tempo` | `INT` | `PK` | Chave substituta da data no formato `AAAAMMDD` (ex: `20180514`). |
| `data` | `DATE` | `NOT NULL, UNIQUE` | Data completa da compra do pedido. |
| `dia` | `TINYINT` | `NOT NULL` | Dia do mês (`1` a `31`). |
| `mes` | `TINYINT` | `NOT NULL` | Número do mês (`1` a `12`). |
| `nome_mes` | `VARCHAR(15)` | `NOT NULL` | Nome do mês por extenso em português. |
| `trimestre` | `TINYINT` | `NOT NULL` | Trimestre do ano (`1` a `4`). |
| `ano` | `SMALLINT` | `NOT NULL` | Ano da compra (`2016`, `2017`, `2018`). |
| `dia_semana` | `VARCHAR(15)` | `NOT NULL` | Dia da semana por extenso (`domingo` a `sábado`). |
| `fim_de_semana` | `CHAR(3)` | `NOT NULL` | Indicador derivado: `'sim'` (sábado/domingo) ou `'não'` (dias úteis). |

### `dim_produto` (Dimensão Produto)
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `sk_produto` | `INT` | `PK (AUTO_INCREMENT)` | Chave substituta do produto no DW. |
| `product_id` | `VARCHAR(40)` | `NOT NULL, UNIQUE` | Identificador natural do produto na base Olist. |
| `categoria` | `VARCHAR(80)` | `NOT NULL` | Categoria padronizada em maiúsculas sem `_` (nulos convertidos para `'SEM CATEGORIA'`). |

### `dim_cliente` (Dimensão Cliente)
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `sk_cliente` | `INT` | `PK (AUTO_INCREMENT)` | Chave substituta do registro de cliente por pedido no DW. |
| `customer_id` | `VARCHAR(40)` | `NOT NULL, UNIQUE` | Identificador natural do cliente associado ao pedido. |
| `cidade` | `VARCHAR(80)` | `NOT NULL` | Município do cliente padronizado em maiúsculas. |
| `uf` | `CHAR(2)` | `NOT NULL` | Sigla da Unidade Federativa do cliente. |
| `regiao` | `VARCHAR(15)` | `NOT NULL` | Macrorregião brasileira derivada da UF (`Sudeste`, `Sul`, `Nordeste`, `Centro-Oeste`, `Norte`). |

### `dim_vendedor` (Dimensão Vendedor)
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `sk_vendedor` | `INT` | `PK (AUTO_INCREMENT)` | Chave substituta do vendedor no DW. |
| `seller_id` | `VARCHAR(40)` | `NOT NULL, UNIQUE` | Identificador natural do vendedor na base Olist. |
| `cidade` | `VARCHAR(80)` | `NOT NULL` | Município de origem do vendedor padronizado em maiúsculas. |
| `uf` | `CHAR(2)` | `NOT NULL` | Sigla da Unidade Federativa do vendedor. |
| `regiao` | `VARCHAR(15)` | `NOT NULL` | Macrorregião brasileira derivada da UF do vendedor. |

### `fato_venda_item` (Tabela Fato)
| Coluna | Tipo | Chave / Restrição | Descrição |
| :--- | :--- | :--- | :--- |
| `order_id` | `VARCHAR(40)` | `PK` | Identificador do pedido (dimensão degenerada integrante do grão). |
| `order_item_id` | `INT` | `PK` | Sequencial do item dentro do pedido (integrante do grão). |
| `sk_tempo` | `INT` | `FK` $\rightarrow$ `dim_tempo` | Referência à data da compra. |
| `sk_produto` | `INT` | `FK` $\rightarrow$ `dim_produto` | Referência ao produto vendido. |
| `sk_cliente` | `INT` | `FK` $\rightarrow$ `dim_cliente` | Referência ao cliente comprador. |
| `sk_vendedor` | `INT` | `FK` $\rightarrow$ `dim_vendedor` | Referência ao vendedor responsável pelo item. |
| `quantidade` | `INT` | `NOT NULL` | Medida aditiva: quantidade de unidades do item (`1` por linha no grão da Olist). |
| `valor_produto` | `DECIMAL(10,2)` | `NOT NULL` | Medida aditiva: preço unitário/do item sem frete (R$). |
| `valor_frete` | `DECIMAL(10,2)` | `NOT NULL` | Medida aditiva: valor do frete cobrado pelo item (R$). |
| `valor_total_item` | `DECIMAL(10,2)` | `NOT NULL` | Medida aditiva calculada no ELT: `valor_produto + valor_frete` (R$). |

---

## 6. Perguntas de Negócio e Interpretação dos Resultados

### Pergunta 1 · Faturamento por categoria de produto por ano (Top 10)
* **Resultado principal:** Em 2018, a categoria **BELEZA SAUDE** liderou o faturamento com **R$ 770.002,81** (5.924 itens), seguida por **RELOGIOS PRESENTES** com **R$ 708.305,95** (3.695 itens) e **CAMA MESA BANHO** com **R$ 537.514,13** (5.873 itens). Em 2017, **CAMA MESA BANHO** liderava com **R$ 497.970,94**, seguida por **RELOGIOS PRESENTES** (R$ 486.519,02) e **BELEZA SAUDE** (R$ 481.142,73).
* **Interpretação:** Observa-se forte crescimento de receita entre 2017 e 2018 nas cinco principais categorias, destacando-se **BELEZA SAUDE** (salto de 60% no faturamento) e **RELOGIOS PRESENTES**, que gera alta receita mesmo com volume menor de itens devido ao ticket médio elevado. Vale ressaltar que o recorte de 2018 abrange apenas até agosto/setembro na base Olist, o que torna esse crescimento ainda mais expressivo.

### Pergunta 2 · Quantidade de itens e receita total por UF e região do cliente
* **Resultado principal:** A região **Sudeste** concentra a maior parte das compras, liderada por **SP** (**47.153 itens** e **R$ 5.878.132,06** em receita com frete), **RJ** (14.509 itens; R$ 2.115.667,56) e **MG** (13.071 itens; R$ 1.843.074,43). Em seguida aparecem os estados do **Sul** (**RS** com 6.211 itens, **PR** com 5.719 e **SC** com 4.161) e **BA** (3.785 itens), enquanto estados do Norte como **RR** (51 itens) e **AP** (82 itens) têm participação residual.
* **Interpretação:** São Paulo sozinho responde por cerca de 42% de todos os itens vendidos no marketplace, e os três maiores estados do Sudeste somam mais de 66% do volume nacional. Além disso, nota-se que o peso do frete eleva proporcionalmente a receita bruta nos estados mais distantes do eixo Sudeste-Sul.

### Pergunta 3 · Valor médio e total de frete por categoria (categorias com $\ge$ 100 itens)
* **Resultado principal:** As categorias com maior frete médio são **PCS** (**R$ 48,45** de média em 203 itens), **ELETRODOMESTICOS 2** (**R$ 44,28** em 235 itens) e linhas de mobiliário como **MOVEIS QUARTO** (**R$ 42,50**), **MOVEIS COZINHA AREA DE SERVICO JANTAR E JARDIM** (**R$ 42,42**) e **MOVEIS ESCRITORIO** (**R$ 40,53**, somando **R$ 68.492,32** em frete total).
* **Interpretação:** Produtos volumosos, pesados ou de maior valor agregado (computadores, eletrodomésticos e móveis) pressionam o custo logístico unitário, exigindo fretes médios acima de R$ 40,00. Para categorias de alto giro como **MOVEIS ESCRITORIO** (1.690 itens) e **MALAS ACESSORIOS** (1.088 itens), políticas de subsídio ou centros de distribuição regionais podem reduzir o abandono de carrinho.

### Pergunta 4 · Faturamento e volume de pedidos por dia da semana
* **Resultado principal:** Os dias úteis concentram o maior movimento, liderados por **segunda-feira** (**15.978 pedidos** e **R$ 2.209.954,95**), **terça-feira** (**15.758 pedidos**; R$ 2.163.486,32) e **quarta-feira** (**15.350 pedidos**; R$ 2.099.718,06), caindo gradualmente até **sexta-feira** (13.948 pedidos). No fim de semana, o volume recua para **11.831 pedidos no domingo** (R$ 1.576.807,68) e **10.763 pedidos no sábado** (R$ 1.496.661,79).
* **Interpretação:** Diferente do varejo físico tradicional, o e-commerce analisado tem pico de conversão no início da semana útil (segunda a quarta-feira) e queda de aproximadamente 30% aos sábados em relação às segundas. Campanhas promocionais e disparos de e-mail marketing tendem a ter maior retorno no início da semana, enquanto ações de estímulo específicas podem ser testadas para reativar as vendas de sábado.

### Pergunta 5 · Volume de vendas por estado do vendedor por trimestre
* **Resultado principal:** Vendedores localizados em **SP** dominam amplamente a oferta em todos os trimestres, atingindo o pico de faturamento no **2º trimestre de 2018** (**R$ 1.880.559,33** em 16.747 itens) e no **1º trimestre de 2018** (**R$ 1.813.973,86** em 17.227 itens), após forte escalada ao longo de 2017 (de R$ 424.306,19 no 1º tri para R$ 1.512.281,47 no 4º tri). Fora de São Paulo, destacam-se **PR** (R$ 312.712,77 no 1º tri/2018), **RJ** (R$ 204.654,68 no 2º tri/2018) e **MG** (R$ 191.629,33 no 2º tri/2018).
* **Interpretação:** A base de vendedores é fortemente centralizada no estado de São Paulo, o que explica o encarecimento do frete para compradores das regiões Norte e Nordeste identificado nas Perguntas 2 e 3. A expansão contínua trimestre a trimestre até o 2º trimestre de 2018 evidencia a maturação da plataforma, mas aponta oportunidade estratégica para atrair lojistas locais em outros estados.

---

## 7. Checklist de Artefatos no Repositório

* [x] `readme.md` (documentação completa com passo a passo, dicionário de dados, interpretações e declaração de IA)
* [x] `modelos/dw_olist.json`, `modelos/modelo_estrela.sql` e `modelos/sobre.md` (modelagem dimensional gerada em `rafaelgross.com.br/modelagem`)
* [x] `cria tabelas stage.sql` (DDL de criação das tabelas de staging)
* [x] Pipelines de staging: `stg_orders.hpl`, `stg_order_itens.hpl`, `stg_products.hpl`, `stg_costumers.hpl`, `stg_sellers.hpl`
* [x] Script ELT: `elt_olist.sql`
* [x] Workflow orquestrador: `workflow-etl.hwf`
* [x] Script de análise: `analise_olist.sql`
* [x] Pasta `evidencias/` contendo:
  * Diagramas: `DER dw-e-commerce-olist.png` e `MER dw-e-commerce-olist.png`
  * Execução do workflow e logs: `workflow-success.png`, `workflow.log` e logs das pipelines (`stg_costumers.log`, `stg_order_itens.log`, `stg_orders.log`, `stg_products.log`, `stg_sellers.log`)
  * Auditoria e resultados SQL: `Tabelas.png`, `Conferência contagem.png` e `Pergunta 1.png` a `Pergunta 5.png`
  
---

## 8. Declaração de Uso de Inteligência Artificial

Ferramenta de inteligência artificial (Gemini) foi utilizada como apoio na estruturação da modelagem dimensional, na revisão da sintaxe das consultas SQL de transformação e análise, e na organização da documentação técnica deste projeto.