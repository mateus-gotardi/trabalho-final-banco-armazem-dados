DROP TABLE IF EXISTS stg_olist_orders;
DROP TABLE IF EXISTS stg_olist_order_items;
DROP TABLE IF EXISTS stg_olist_products;
DROP TABLE IF EXISTS stg_olist_customers;
DROP TABLE IF EXISTS stg_olist_sellers;

CREATE TABLE stg_olist_orders (
  order_id VARCHAR(40),
  customer_id VARCHAR(40),
  order_status VARCHAR(25),
  order_purchase_timestamp DATETIME,
  order_approved_at DATETIME,
  order_delivered_carrier_date DATETIME,
  order_delivered_customer_date DATETIME,
  order_estimated_delivery_date DATETIME
) ENGINE=InnoDB;

CREATE TABLE stg_olist_order_items (
  order_id VARCHAR(40),
  order_item_id INT,
  product_id VARCHAR(40),
  seller_id VARCHAR(40),
  shipping_limit_date DATETIME,
  price DECIMAL(10,2),
  freight_value DECIMAL(10,2)
) ENGINE=InnoDB;

CREATE TABLE stg_olist_products (
  product_id VARCHAR(40),
  product_category_name VARCHAR(80),
  product_name_lenght INT,
  product_description_lenght INT,
  product_photos_qty INT,
  product_weight_g INT,
  product_length_cm INT,
  product_height_cm INT,
  product_width_cm INT
) ENGINE=InnoDB;

CREATE TABLE stg_olist_customers (
  customer_id VARCHAR(40),
  customer_unique_id VARCHAR(40),
  customer_zip_code_prefix VARCHAR(10),
  customer_city VARCHAR(80),
  customer_state CHAR(2)
) ENGINE=InnoDB;

CREATE TABLE stg_olist_sellers (
  seller_id VARCHAR(40),
  seller_zip_code_prefix VARCHAR(10),
  seller_city VARCHAR(80),
  seller_state CHAR(2)
) ENGINE=InnoDB;