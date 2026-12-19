-- Banco do SportCar. Executado pelo MySQL na primeira vez que o container sobe.

SET NAMES utf8mb4;

CREATE TABLE usuarios (
  id INT NOT NULL AUTO_INCREMENT,
  nome VARCHAR(100) NOT NULL,
  email VARCHAR(150) NOT NULL,
  criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_usuarios_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE carros (
  id INT NOT NULL AUTO_INCREMENT,
  fabricante VARCHAR(100) NOT NULL,
  nome VARCHAR(150) NOT NULL,
  descricao TEXT NOT NULL,
  ano INT DEFAULT NULL,
  potencia INT DEFAULT NULL,
  cilindrada VARCHAR(50) DEFAULT NULL,
  preco DECIMAL(12,2) DEFAULT NULL,
  imagem1 VARCHAR(255) DEFAULT NULL,
  imagem2 VARCHAR(255) DEFAULT NULL,
  imagem3 VARCHAR(255) DEFAULT NULL,
  criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE comentarios (
  id INT NOT NULL AUTO_INCREMENT,
  carro_id INT NOT NULL,
  usuario_id INT NOT NULL,
  nome VARCHAR(100) NOT NULL,
  email VARCHAR(150) NOT NULL,
  conteudo TEXT NOT NULL,
  criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_comentarios_carro (carro_id),
  CONSTRAINT fk_comentarios_carros FOREIGN KEY (carro_id) REFERENCES carros (id) ON DELETE CASCADE,
  CONSTRAINT fk_comentarios_usuarios FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE favoritos (
  id INT NOT NULL AUTO_INCREMENT,
  carro_id INT NOT NULL,
  usuario_id INT NOT NULL,
  criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_favoritos_carro_usuario (carro_id, usuario_id),
  CONSTRAINT fk_favoritos_carros FOREIGN KEY (carro_id) REFERENCES carros (id) ON DELETE CASCADE,
  CONSTRAINT fk_favoritos_usuarios FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Carros de exemplo. As imagens ficam no serviço de arquivos.
INSERT INTO carros (fabricante, nome, descricao, ano, potencia, cilindrada, preco, imagem1, imagem2) VALUES
('Rolls-Royce', 'Boat Tail', 'Conversível sob encomenda, inspirado em iates clássicos.', 2021, 563, '6749', 150000000.00, 'rolls_boat_tail_1.jpg', 'rolls_boat_tail_2.jpg'),
('Maybach', 'Exelero', 'Cupê único, feito como protótipo de alto desempenho.', 2005, 700, '5908', 40000000.00, 'maybach_exelero_1.jpg', 'maybach_exelero_2.jpg'),
('Mercedes-Benz', 'AMG S 63 E Performance', 'Sedã de luxo híbrido com motor V8 biturbo.', 2024, 802, '3982', 2300000.00, 'mercedes_amg_s63_1.jpg', 'mercedes_amg_s63_2.jpg'),
('Audi', 'R8 V10 Performance', 'Superesportivo com motor V10 central.', 2023, 620, '5204', 1500000.00, 'audi_r8_1.jpg', 'audi_r8_2.jpg'),
('Audi', 'TT RS', 'Cupê compacto com motor de 5 cilindros.', 2023, 400, '2480', 650000.00, 'audi_tt_rs_1.jpg', 'audi_tt_rs_2.jpg');

-- Contas que aparecem no diálogo "Escolha uma conta".
INSERT INTO usuarios (nome, email) VALUES
('Ana Souza', 'ana@sportcar.com'),
('Bruno Lima', 'bruno@sportcar.com'),
('Carla Mendes', 'carla@sportcar.com');
