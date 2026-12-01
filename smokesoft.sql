-- ============================================================================
-- SMOKESOFT - BASE DE DATOS RELACIONAL (MySQL 8.0+)
-- Proyecto Formativo SENA - Tecnólogo en Análisis y Desarrollo de Software (ADSO)
-- Ficha: 3402435 | Bogotá D.C.
-- Autores: Alisson Nicolle Garnica Rodríguez & Juan David Rojas Penagos
-- ============================================================================

DROP DATABASE IF EXISTS smokesoft_db;
CREATE DATABASE smokesoft_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE smokesoft_db;

-- ----------------------------------------------------------------------------
-- 1. ROLES Y USUARIOS (Control de acceso y autenticación)
-- ----------------------------------------------------------------------------
CREATE TABLE roles (
    id_rol TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre_rol VARCHAR(40) NOT NULL UNIQUE,
    descripcion VARCHAR(180) NULL,
    creado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE usuarios (
    id_usuario INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_rol TINYINT UNSIGNED NOT NULL,
    nombre_completo VARCHAR(120) NOT NULL,
    username VARCHAR(50) NOT NULL UNIQUE,
    correo VARCHAR(120) NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    activo TINYINT(1) NOT NULL DEFAULT 1,
    ultimo_acceso DATETIME NULL,
    creado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_usuarios_rol FOREIGN KEY (id_rol)
        REFERENCES roles(id_rol)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 2. CATEGORÍAS, PROVEEDORES Y PRODUCTOS (Inventario y alertas de stock)
-- ----------------------------------------------------------------------------
CREATE TABLE categorias (
    id_categoria INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre_categoria VARCHAR(80) NOT NULL UNIQUE,
    descripcion VARCHAR(200) NULL,
    activo TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE proveedores (
    id_proveedor INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nit VARCHAR(25) NOT NULL UNIQUE,
    razon_social VARCHAR(140) NOT NULL,
    contacto_nombre VARCHAR(100) NULL,
    telefono VARCHAR(30) NULL,
    correo VARCHAR(120) NULL,
    direccion VARCHAR(180) NULL,
    activo TINYINT(1) NOT NULL DEFAULT 1,
    creado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE productos (
    id_producto INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_categoria INT UNSIGNED NOT NULL,
    codigo_sku VARCHAR(40) NOT NULL UNIQUE,
    nombre_producto VARCHAR(130) NOT NULL,
    unidad_medida VARCHAR(25) NOT NULL DEFAULT 'unidad',
    precio_compra DECIMAL(12,2) NOT NULL CHECK (precio_compra >= 0),
    precio_venta DECIMAL(12,2) NOT NULL CHECK (precio_venta >= 0),
    stock_actual INT NOT NULL DEFAULT 0 CHECK (stock_actual >= 0),
    stock_minimo INT UNSIGNED NOT NULL DEFAULT 5,
    activo TINYINT(1) NOT NULL DEFAULT 1,
    creado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_productos_categoria FOREIGN KEY (id_categoria)
        REFERENCES categorias(id_categoria)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    INDEX idx_productos_nombre (nombre_producto),
    INDEX idx_productos_stock (stock_actual, stock_minimo)
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 3. CLIENTES Y CARTERA / FIADOS (Cuentas por cobrar y abonos)
-- ----------------------------------------------------------------------------
CREATE TABLE clientes (
    id_cliente INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    documento VARCHAR(30) NULL UNIQUE,
    nombre_cliente VARCHAR(120) NOT NULL,
    telefono VARCHAR(30) NULL,
    direccion VARCHAR(180) NULL,
    limite_credito DECIMAL(12,2) NOT NULL DEFAULT 100000.00 CHECK (limite_credito >= 0),
    saldo_pendiente DECIMAL(12,2) NOT NULL DEFAULT 0.00 CHECK (saldo_pendiente >= 0),
    estado_credito ENUM('ACTIVO', 'BLOQUEADO', 'SIN_CUPO') NOT NULL DEFAULT 'ACTIVO',
    creado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_clientes_nombre (nombre_cliente),
    INDEX idx_clientes_saldo (saldo_pendiente)
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 4. COMPRAS A PROVEEDORES (Entradas de mercancía)
-- ----------------------------------------------------------------------------
CREATE TABLE compras (
    id_compra INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_proveedor INT UNSIGNED NOT NULL,
    id_usuario INT UNSIGNED NOT NULL,
    numero_soporte VARCHAR(50) NULL,
    fecha_compra DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    subtotal DECIMAL(12,2) NOT NULL DEFAULT 0.00 CHECK (subtotal >= 0),
    impuestos DECIMAL(12,2) NOT NULL DEFAULT 0.00 CHECK (impuestos >= 0),
    total_compra DECIMAL(12,2) NOT NULL DEFAULT 0.00 CHECK (total_compra >= 0),
    estado ENUM('REGISTRADA', 'ANULADA') NOT NULL DEFAULT 'REGISTRADA',
    observaciones VARCHAR(255) NULL,
    CONSTRAINT fk_compras_proveedor FOREIGN KEY (id_proveedor)
        REFERENCES proveedores(id_proveedor)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_compras_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuarios(id_usuario)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    INDEX idx_compras_fecha (fecha_compra)
) ENGINE=InnoDB;

CREATE TABLE detalle_compras (
    id_detalle_compra INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_compra INT UNSIGNED NOT NULL,
    id_producto INT UNSIGNED NOT NULL,
    cantidad INT UNSIGNED NOT NULL CHECK (cantidad > 0),
    costo_unitario DECIMAL(12,2) NOT NULL CHECK (costo_unitario >= 0),
    subtotal_linea DECIMAL(12,2) NOT NULL CHECK (subtotal_linea >= 0),
    CONSTRAINT fk_det_compras_compra FOREIGN KEY (id_compra)
        REFERENCES compras(id_compra)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_det_compras_producto FOREIGN KEY (id_producto)
        REFERENCES productos(id_producto)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 5. VENTAS, DETALLE, ABONOS DE FIADOS Y KARDEX DE INVENTARIO
-- ----------------------------------------------------------------------------
CREATE TABLE ventas (
    id_venta INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT UNSIGNED NOT NULL,
    id_cliente INT UNSIGNED NULL,
    codigo_factura VARCHAR(40) NOT NULL UNIQUE,
    fecha_venta DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo_pago ENUM('CONTADO', 'FIADO') NOT NULL DEFAULT 'CONTADO',
    metodo_pago ENUM('EFECTIVO', 'TRANSFERENCIA', 'MIXTO', 'CREDITO_FIADO') NOT NULL DEFAULT 'EFECTIVO',
    subtotal DECIMAL(12,2) NOT NULL DEFAULT 0.00 CHECK (subtotal >= 0),
    descuento DECIMAL(12,2) NOT NULL DEFAULT 0.00 CHECK (descuento >= 0),
    total_venta DECIMAL(12,2) NOT NULL DEFAULT 0.00 CHECK (total_venta >= 0),
    monto_pagado DECIMAL(12,2) NOT NULL DEFAULT 0.00 CHECK (monto_pagado >= 0),
    saldo_fiado DECIMAL(12,2) NOT NULL DEFAULT 0.00 CHECK (saldo_fiado >= 0),
    estado ENUM('COMPLETADA', 'PENDIENTE_COBRO', 'PAGADA', 'ANULADA') NOT NULL DEFAULT 'COMPLETADA',
    CONSTRAINT fk_ventas_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuarios(id_usuario)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_ventas_cliente FOREIGN KEY (id_cliente)
        REFERENCES clientes(id_cliente)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    INDEX idx_ventas_fecha (fecha_venta),
    INDEX idx_ventas_tipo_pago (tipo_pago, estado)
) ENGINE=InnoDB;

CREATE TABLE detalle_ventas (
    id_detalle_venta INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_venta INT UNSIGNED NOT NULL,
    id_producto INT UNSIGNED NOT NULL,
    cantidad INT UNSIGNED NOT NULL CHECK (cantidad > 0),
    precio_unitario DECIMAL(12,2) NOT NULL CHECK (precio_unitario >= 0),
    subtotal_linea DECIMAL(12,2) NOT NULL CHECK (subtotal_linea >= 0),
    CONSTRAINT fk_det_ventas_venta FOREIGN KEY (id_venta)
        REFERENCES ventas(id_venta)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT fk_det_ventas_producto FOREIGN KEY (id_producto)
        REFERENCES productos(id_producto)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE abonos_fiados (
    id_abono INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_cliente INT UNSIGNED NOT NULL,
    id_venta INT UNSIGNED NULL,
    id_usuario INT UNSIGNED NOT NULL,
    fecha_abono DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    monto_abono DECIMAL(12,2) NOT NULL CHECK (monto_abono > 0),
    metodo_pago ENUM('EFECTIVO', 'TRANSFERENCIA') NOT NULL DEFAULT 'EFECTIVO',
    nota VARCHAR(200) NULL,
    CONSTRAINT fk_abonos_cliente FOREIGN KEY (id_cliente)
        REFERENCES clientes(id_cliente)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_abonos_venta FOREIGN KEY (id_venta)
        REFERENCES ventas(id_venta)
        ON UPDATE CASCADE
        ON DELETE SET NULL,
    CONSTRAINT fk_abonos_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuarios(id_usuario)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    INDEX idx_abonos_fecha (fecha_abono)
) ENGINE=InnoDB;

CREATE TABLE movimientos_inventario (
    id_movimiento BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_producto INT UNSIGNED NOT NULL,
    id_usuario INT UNSIGNED NOT NULL,
    tipo_movimiento ENUM('ENTRADA_COMPRA', 'SALIDA_VENTA', 'AJUSTE_POSITIVO', 'AJUSTE_NEGATIVO', 'DEVOLUCION') NOT NULL,
    cantidad INT NOT NULL CHECK (cantidad <> 0),
    stock_anterior INT NOT NULL,
    stock_nuevo INT NOT NULL,
    referencia_tipo ENUM('COMPRA', 'VENTA', 'AJUSTE_MANUAL') NOT NULL,
    id_referencia INT UNSIGNED NULL,
    observacion VARCHAR(220) NULL,
    fecha_movimiento DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_mov_inv_producto FOREIGN KEY (id_producto)
        REFERENCES productos(id_producto)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_mov_inv_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuarios(id_usuario)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    INDEX idx_mov_inv_producto_fecha (id_producto, fecha_movimiento)
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 6. CAJA / FLUJO DE EFECTIVO Y AUDITORÍA DE BACKUPS
-- ----------------------------------------------------------------------------
CREATE TABLE movimientos_caja (
    id_mov_caja BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT UNSIGNED NOT NULL,
    fecha_movimiento DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo_movimiento ENUM('INGRESO_VENTA', 'INGRESO_ABONO', 'EGRESO_COMPRA', 'EGRESO_GASTO', 'APERTURA_CAJA') NOT NULL,
    metodo_pago ENUM('EFECTIVO', 'TRANSFERENCIA') NOT NULL DEFAULT 'EFECTIVO',
    monto DECIMAL(12,2) NOT NULL CHECK (monto > 0),
    referencia VARCHAR(80) NULL,
    descripcion VARCHAR(220) NULL,
    CONSTRAINT fk_mov_caja_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuarios(id_usuario)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    INDEX idx_mov_caja_fecha (fecha_movimiento, tipo_movimiento)
) ENGINE=InnoDB;

CREATE TABLE registro_backups (
    id_backup INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT UNSIGNED NOT NULL,
    nombre_archivo VARCHAR(160) NOT NULL,
    tamano_kb BIGINT UNSIGNED NULL,
    estado ENUM('EXITOSO', 'FALLIDO') NOT NULL DEFAULT 'EXITOSO',
    generado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_backups_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuarios(id_usuario)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================================
-- 7. TRIGGERS PARA AUTOMATIZACIÓN EN TIEMPO REAL (Kardex, Stock y Cartera)
-- ============================================================================
DELIMITER //

CREATE TRIGGER trg_after_insert_detalle_venta
AFTER INSERT ON detalle_ventas
FOR EACH ROW
BEGIN
    DECLARE v_stock_actual INT;
    DECLARE v_id_usuario INT;

    SELECT stock_actual INTO v_stock_actual
    FROM productos
    WHERE id_producto = NEW.id_producto
    FOR UPDATE;

    IF v_stock_actual < NEW.cantidad THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Stock insuficiente para completar la venta del producto seleccionado.';
    END IF;

    SELECT id_usuario INTO v_id_usuario
    FROM ventas
    WHERE id_venta = NEW.id_venta;

    UPDATE productos
    SET stock_actual = stock_actual - NEW.cantidad
    WHERE id_producto = NEW.id_producto;

    INSERT INTO movimientos_inventario (
        id_producto, id_usuario, tipo_movimiento, cantidad,
        stock_anterior, stock_nuevo, referencia_tipo, id_referencia, observacion
    ) VALUES (
        NEW.id_producto, v_id_usuario, 'SALIDA_VENTA', NEW.cantidad,
        v_stock_actual, v_stock_actual - NEW.cantidad, 'VENTA', NEW.id_venta,
        CONCAT('Salida automática por venta #', NEW.id_venta)
    );
END//

CREATE TRIGGER trg_after_insert_detalle_compra
AFTER INSERT ON detalle_compras
FOR EACH ROW
BEGIN
    DECLARE v_stock_actual INT;
    DECLARE v_id_usuario INT;

    SELECT stock_actual INTO v_stock_actual
    FROM productos
    WHERE id_producto = NEW.id_producto
    FOR UPDATE;

    SELECT id_usuario INTO v_id_usuario
    FROM compras
    WHERE id_compra = NEW.id_compra;

    UPDATE productos
    SET stock_actual = stock_actual + NEW.cantidad,
        precio_compra = NEW.costo_unitario
    WHERE id_producto = NEW.id_producto;

    INSERT INTO movimientos_inventario (
        id_producto, id_usuario, tipo_movimiento, cantidad,
        stock_anterior, stock_nuevo, referencia_tipo, id_referencia, observacion
    ) VALUES (
        NEW.id_producto, v_id_usuario, 'ENTRADA_COMPRA', NEW.cantidad,
        v_stock_actual, v_stock_actual + NEW.cantidad, 'COMPRA', NEW.id_compra,
        CONCAT('Entrada automática por compra #', NEW.id_compra)
    );
END//

CREATE TRIGGER trg_after_insert_abono_fiado
AFTER INSERT ON abonos_fiados
FOR EACH ROW
BEGIN
    DECLARE v_saldo_actual DECIMAL(12,2);

    SELECT saldo_pendiente INTO v_saldo_actual
    FROM clientes
    WHERE id_cliente = NEW.id_cliente
    FOR UPDATE;

    IF NEW.monto_abono > v_saldo_actual THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El monto del abono supera el saldo pendiente del cliente.';
    END IF;

    UPDATE clientes
    SET saldo_pendiente = saldo_pendiente - NEW.monto_abono
    WHERE id_cliente = NEW.id_cliente;

    INSERT INTO movimientos_caja (
        id_usuario, tipo_movimiento, metodo_pago, monto, referencia, descripcion
    ) VALUES (
        NEW.id_usuario, 'INGRESO_ABONO', NEW.metodo_pago, NEW.monto_abono,
        CONCAT('ABONO-', NEW.id_abono),
        CONCAT('Abono a cuenta fiada cliente ID ', NEW.id_cliente)
    );
END//

DELIMITER ;

-- ============================================================================
-- 8. VISTAS GERENCIALES PARA REPORTES Y DASHBOARD
-- ============================================================================
CREATE OR REPLACE VIEW vw_alertas_stock_bajo AS
SELECT
    p.id_producto,
    p.codigo_sku,
    p.nombre_producto,
    c.nombre_categoria,
    p.stock_actual,
    p.stock_minimo,
    (p.stock_minimo - p.stock_actual) AS unidades_faltantes,
    p.precio_compra,
    p.precio_venta,
    CASE
        WHEN p.stock_actual = 0 THEN 'AGOTADO'
        WHEN p.stock_actual <= p.stock_minimo THEN 'STOCK_BAJO'
        ELSE 'NORMAL'
    END AS estado_stock
FROM productos p
INNER JOIN categorias c ON p.id_categoria = c.id_categoria
WHERE p.activo = 1 AND p.stock_actual <= p.stock_minimo;

CREATE OR REPLACE VIEW vw_resumen_cartera_fiados AS
SELECT
    cl.id_cliente,
    cl.documento,
    cl.nombre_cliente,
    cl.telefono,
    cl.limite_credito,
    cl.saldo_pendiente,
    (cl.limite_credito - cl.saldo_pendiente) AS cupo_disponible,
    cl.estado_credito,
    COUNT(DISTINCT v.id_venta) AS ventas_fiadas_registradas,
    COALESCE(MAX(a.fecha_abono), NULL) AS ultimo_abono
FROM clientes cl
LEFT JOIN ventas v ON v.id_cliente = cl.id_cliente AND v.tipo_pago = 'FIADO' AND v.estado <> 'ANULADA'
LEFT JOIN abonos_fiados a ON a.id_cliente = cl.id_cliente
GROUP BY
    cl.id_cliente, cl.documento, cl.nombre_cliente, cl.telefono,
    cl.limite_credito, cl.saldo_pendiente, cl.estado_credito;

CREATE OR REPLACE VIEW vw_resumen_financiero_diario AS
SELECT
    DATE(fecha_movimiento) AS fecha,
    SUM(CASE WHEN tipo_movimiento IN ('INGRESO_VENTA', 'INGRESO_ABONO', 'APERTURA_CAJA') THEN monto ELSE 0 END) AS total_ingresos,
    SUM(CASE WHEN tipo_movimiento IN ('EGRESO_COMPRA', 'EGRESO_GASTO') THEN monto ELSE 0 END) AS total_egresos,
    SUM(CASE WHEN tipo_movimiento IN ('INGRESO_VENTA', 'INGRESO_ABONO', 'APERTURA_CAJA') THEN monto ELSE -monto END) AS flujo_neto_caja
FROM movimientos_caja
GROUP BY DATE(fecha_movimiento);

-- ============================================================================
-- 9. DATOS SEMILLA DE PRUEBA (Listos para demostración)
-- ============================================================================
INSERT INTO roles (nombre_rol, descripcion) VALUES
('Administrador', 'Acceso completo a inventario, compras, ventas, reportes, usuarios y backups.'),
('Vendedor', 'Acceso a punto de venta, consulta de stock, registro de clientes y abonos.');

INSERT INTO usuarios (id_rol, nombre_completo, username, correo, password_hash) VALUES
(1, 'Juan David Rojas Penagos', 'jdrojas', 'juandavid@smokesoft.local', '$2y$10$ejemploHashSeguroSmokeSoftAdmin2026'),
(1, 'Alisson Nicolle Garnica Rodríguez', 'agarnica', 'alisson@smokesoft.local', '$2y$10$ejemploHashSeguroSmokeSoftCoord2026'),
(2, 'Cajero Turno Día', 'vendedor01', 'ventas@smokesoft.local', '$2y$10$ejemploHashSeguroSmokeSoftVend2026');

INSERT INTO categorias (nombre_categoria, descripcion) VALUES
('Cigarrillos y Tabaco', 'Cajetillas, tabaco de liar y accesorios de fumador'),
('Bebidas y Refrescos', 'Bebidas frías, energizantes y agua'),
('Snacks y Dulcería', 'Mecato, galletas, chicles y confitería'),
('Encendedores y Papelería', 'Encendedores, filtros, papel y artículos varios');

INSERT INTO proveedores (nit, razon_social, contacto_nombre, telefono, correo, direccion) VALUES
('900123456-1', 'Distribuidora Central del Sur S.A.S.', 'Carlos Mendoza', '3104567890', 'pedidos@distsur.com.co', 'Cra 30 # 12-45, Bogotá'),
('860045892-3', 'Bebidas y Snacks La Sabana Ltda.', 'Marcela Rojas', '3207891234', 'ventas@lasabana.com.co', 'Av. Boyacá # 45-18, Bogotá');

INSERT INTO productos (id_categoria, codigo_sku, nombre_producto, unidad_medida, precio_compra, precio_venta, stock_actual, stock_minimo) VALUES
(1, 'SMK-001', 'Cigarrillos Cajetilla x20', 'cajetilla', 6200.00, 8500.00, 34, 10),
(1, 'SMK-002', 'Tabaco Orgánico 30g', 'bolsa', 18000.00, 26000.00, 4, 6),
(2, 'BEB-003', 'Bebida Energizante 250ml', 'lata', 2800.00, 4500.00, 22, 8),
(3, 'SNK-004', 'Snack Papas Onduladas 105g', 'paquete', 2200.00, 3800.00, 18, 6),
(4, 'ENC-005', 'Encendedor Clásico', 'unidad', 1500.00, 3000.00, 40, 12);

INSERT INTO clientes (documento, nombre_cliente, telefono, direccion, limite_credito, saldo_pendiente, estado_credito) VALUES
('1012345678', 'Andrés Felipe Castro', '3152349876', 'Marsella, Bogotá', 120000.00, 25000.00, 'ACTIVO'),
('1023456789', 'Valentina Moreno', '3186543210', 'Kennedy, Bogotá', 80000.00, 23500.00, 'ACTIVO'),
('1034567890', 'Diego Alejandro Ruiz', '3009876543', 'Fontibón, Bogotá', 60000.00, 0.00, 'ACTIVO');

INSERT INTO movimientos_caja (id_usuario, tipo_movimiento, metodo_pago, monto, referencia, descripcion) VALUES
(1, 'APERTURA_CAJA', 'EFECTIVO', 91500.00, 'AP-001', 'Base inicial de caja SmokeSoft');

INSERT INTO ventas (id_usuario, id_cliente, codigo_factura, tipo_pago, metodo_pago, subtotal, descuento, total_venta, monto_pagado, saldo_fiado, estado) VALUES
(1, NULL, 'FAC-0001', 'CONTADO', 'EFECTIVO', 33500.00, 0.00, 33500.00, 33500.00, 0.00, 'COMPLETADA');

INSERT INTO detalle_ventas (id_venta, id_producto, cantidad, precio_unitario, subtotal_linea) VALUES
(1, 1, 3, 8500.00, 25500.00),
(1, 3, 1, 4500.00, 4500.00),
(1, 4, 1, 3500.00, 3500.00);

INSERT INTO movimientos_caja (id_usuario, tipo_movimiento, metodo_pago, monto, referencia, descripcion) VALUES
(1, 'INGRESO_VENTA', 'EFECTIVO', 33500.00, 'FAC-0001', 'Ingreso por venta de contado FAC-0001');
