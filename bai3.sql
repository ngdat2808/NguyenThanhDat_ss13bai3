USE rikkeiclinicdb;

CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT,
    old_price DECIMAL(18,2),
    new_price DECIMAL(18,2),
    change_status VARCHAR(100),
    amount_difference DECIMAL(18,2),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


DROP TRIGGER IF EXISTS trg_price_tracking;

DELIMITER $$

CREATE TRIGGER trg_price_tracking
BEFORE UPDATE ON medicines
FOR EACH ROW
BEGIN

    DECLARE v_status VARCHAR(100);
    DECLARE v_difference DECIMAL(18,2);

    -- Chặn giá không hợp lệ
    IF NEW.price <= 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';

    END IF;

    -- Chỉ ghi log khi giá thay đổi
    IF OLD.price <> NEW.price THEN

        -- Tính tiền chênh lệch
        SET v_difference = ABS(NEW.price - OLD.price);

        -- Xác định trạng thái
        SET v_status =
            CASE
                WHEN NEW.price > OLD.price THEN 'TĂNG GIÁ'
                ELSE 'GIẢM GIÁ'
            END;

        -- Ghi dữ liệu vào bảng log
        INSERT INTO Price_Changes_Log (
            medicine_id,
            old_price,
            new_price,
            change_status,
            amount_difference
        )
        VALUES (
            OLD.medicine_id,
            OLD.price,
            NEW.price,
            v_status,
            v_difference
        );

    END IF;

END$$

DELIMITER ;

-- KIỂM TRA DỮ LIỆU BAN ĐẦU

SELECT * FROM medicines;
-- TEST TĂNG GIÁ

UPDATE medicines
SET price = 60000
WHERE medicine_id = 1;

-- TEST  GIẢM GIÁ

UPDATE medicines
SET price = 2000
WHERE medicine_id = 2;

-- TEST  KHÔNG SINH LOG

UPDATE medicines
SET stock = 10
WHERE medicine_id = 2;

-- TEST  GIÁ KHÔNG HỢP LỆ
UPDATE medicines
SET price = -1000
WHERE medicine_id = 2;

-- XEM KẾT QUẢ LOG
SELECT * FROM Price_Changes_Log;