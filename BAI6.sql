
DROP PROCEDURE IF EXISTS ProcessEquipmentPurchase;

DELIMITER //
CREATE PROCEDURE ProcessEquipmentPurchase(p_patient_id INT, p_product_id INT, p_amount INT )
BEGIN
	
    -- KHAI BAO BIEN LOCAL
    DECLARE v_product_price DECIMAL(18,2);
	DECLARE v_product_stock INT;
    DECLARE v_total_money DECIMAL(18,2);
    DECLARE v_wallet_status VARCHAR(20);
    DECLARE v_wallet_balance DECIMAL(18,2);

    
    -- BAT LOI CAC TRUONG HOP MAT DIEN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
		ROLLBACK;
        SELECT 'Hệ thống gặp sự cố! Đã hoàn tác toàn bộ giao dịch.' AS System_Message;
    END;
    
    -- GIÁ SP và sl tồn kho
    SELECT price, stock INTO v_product_price, v_product_stock 
    FROM products 
    WHERE product_id = p_product_id;
    
    -- trạng thái ví
    SELECT status, balance INTO v_wallet_status, v_wallet_balance
    FROM wallets 
    WHERE patient_id = p_patient_id;
    
    -- số tiền phải trả
    SET v_total_money = v_product_price * p_amount;
    
    -- BAT DAU TRANSACTION
    START TRANSACTION;
    
    -- Out of stock
    IF p_amount > v_product_stock THEN
		ROLLBACK;
		SELECT 'Thất bại: Kho không đủ sản phẩm.' AS System_Message;
	-- Insufficient funds
	ELSEIF v_total_money > v_wallet_balance THEN
		ROLLBACK;
		SELECT 'Thất bại: Số dư ví không đủ.' AS System_Message;
	-- Locked Account
	ELSEIF v_wallet_status = 'Inactive' THEN
		ROLLBACK;
		SELECT 'Thất bại: ví hiện tại đang bị khóa.' AS System_Message;
	ELSE
        -- KHI MỌI THỨ HỢP LỆ -> THỰC THI GIAO DỊCH
        -- Trừ tồn kho
        UPDATE products
        SET stock = stock - p_amount 
        WHERE product_id = p_product_id;
        -- Trừ tiền ví
        UPDATE wallets 
        SET balance = balance - v_total_money
        WHERE patient_id = p_patient_id;
        
        COMMIT;
        SELECT  'Thành công: Đã xử lý đơn hàng' AS System_Message;
    END IF;
END //
DELIMITER ;

-- Kịch bản 1: Mua hàng hợp lệ (Kho đủ, ví đủ, ví đang Active)
CALL ProcessEquipmentPurchase(1, 1, 2);
-- Kết quả hiển thị trên màn hình: "Thành công: Đã xử lý đơn hàng"

-- Kịch bản 2: Lỗi Out of stock (Mua 500 cái trong khi kho chỉ còn 10)
CALL ProcessEquipmentPurchase(2, 2, 500);
-- Kết quả hiển thị trên màn hình: "Thất bại: Kho không đủ sản phẩm."

-- Kịch bản 3: Lỗi Insufficient funds (Ví có 500k nhưng đòi mua máy 5 triệu)
CALL ProcessEquipmentPurchase(3, 1, 1);
-- Kết quả hiển thị trên màn hình: "Thất bại: Số dư ví không đủ."

-- Kịch bản 4: Lỗi Locked Account (Ví đang bị khóa do nợ xấu)
CALL ProcessEquipmentPurchase(1, 2, 1);
-- Kết quả hiển thị trên màn hình: "Thất bại: Ví đang bị khóa."