-- DW E-Commerce Olist - Projeto P2
-- Gerado por rafaelgross.com.br/modelagem em 27/11/2026, 18:40:08
-- Dialeto: MySQL / MariaDB

CREATE TABLE `dim_tempo` (
  `sk_tempo` INT NOT NULL,
  `data` DATE NOT NULL UNIQUE,
  `dia` TINYINT NOT NULL,
  `mes` TINYINT NOT NULL,
  `nome_mes` VARCHAR(15) NOT NULL,
  `trimestre` TINYINT NOT NULL,
  `ano` SMALLINT NOT NULL,
  `dia_semana` VARCHAR(15) NOT NULL,
  `fim_de_semana` CHAR(3) NOT NULL,
  PRIMARY KEY (`sk_tempo`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `dim_produto` (
  `sk_produto` INT NOT NULL,
  `product_id` VARCHAR(40) NOT NULL UNIQUE,
  `categoria` VARCHAR(80) NOT NULL,
  PRIMARY KEY (`sk_produto`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `dim_cliente` (
  `sk_cliente` INT NOT NULL,
  `customer_id` VARCHAR(40) NOT NULL UNIQUE,
  `cidade` VARCHAR(80) NOT NULL,
  `uf` CHAR(2) NOT NULL,
  `regiao` VARCHAR(15) NOT NULL,
  PRIMARY KEY (`sk_cliente`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `dim_vendedor` (
  `sk_vendedor` INT NOT NULL,
  `seller_id` VARCHAR(40) NOT NULL UNIQUE,
  `cidade` VARCHAR(80) NOT NULL,
  `uf` CHAR(2) NOT NULL,
  `regiao` VARCHAR(15) NOT NULL,
  PRIMARY KEY (`sk_vendedor`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE `fato_venda_item` (
  `order_id` VARCHAR(40) NOT NULL,
  `order_item_id` INT NOT NULL,
  `sk_tempo` INT NOT NULL,
  `sk_produto` INT NOT NULL,
  `sk_cliente` INT NOT NULL,
  `sk_vendedor` INT NOT NULL,
  `quantidade` INT NOT NULL,
  `valor_produto` DECIMAL(10,2) NOT NULL,
  `valor_frete` DECIMAL(10,2) NOT NULL,
  `valor_total_item` DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (`order_id`, `order_item_id`),
  CONSTRAINT `fk_fato_venda_item_sk_tempo` FOREIGN KEY (`sk_tempo`) REFERENCES `dim_tempo` (`sk_tempo`),
  CONSTRAINT `fk_fato_venda_item_sk_produto` FOREIGN KEY (`sk_produto`) REFERENCES `dim_produto` (`sk_produto`),
  CONSTRAINT `fk_fato_venda_item_sk_cliente` FOREIGN KEY (`sk_cliente`) REFERENCES `dim_cliente` (`sk_cliente`),
  CONSTRAINT `fk_fato_venda_item_sk_vendedor` FOREIGN KEY (`sk_vendedor`) REFERENCES `dim_vendedor` (`sk_vendedor`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
