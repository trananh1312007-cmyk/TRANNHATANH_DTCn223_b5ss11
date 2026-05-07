CREATE DATABASE hospital_management;

USE hospital_management;

CREATE TABLE departments (
    dept_id INT PRIMARY KEY AUTO_INCREMENT,
    dept_name VARCHAR(100)
);

CREATE TABLE beds (
    bed_id INT PRIMARY KEY AUTO_INCREMENT,
    dept_id INT,
    bed_status VARCHAR(20),
    CONSTRAINT fk_beds_departments
    FOREIGN KEY (dept_id)
    REFERENCES departments(dept_id)
);

CREATE TABLE patients (
    patient_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100),
    patient_status VARCHAR(20),
    current_bed_id INT,
    CONSTRAINT fk_patients_beds
    FOREIGN KEY (current_bed_id)
    REFERENCES beds(bed_id)
);

INSERT INTO departments(dept_name)
VALUES
('Cardiology'),
('Neurology'),
('Emergency');

INSERT INTO beds(dept_id, bed_status)
VALUES
(1, 'occupied'),
(1, 'available'),
(2, 'available'),
(2, 'occupied'),
(3, 'occupied');

INSERT INTO patients(full_name, patient_status, current_bed_id)
VALUES
('Nguyen Van A', 'Active', 1),
('Tran Thi B', 'Completed', 4),
('Le Van C', 'Active', 5);

-- =========================================
-- PROCEDURE PHỤ:
-- TÌM GIƯỜNG TRỐNG
-- =========================================

DELIMITER $$

CREATE PROCEDURE sp_find_available_bed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN

    SELECT bed_id
    INTO p_bed_id
    FROM beds
    WHERE dept_id = p_dept_id
    AND bed_status = 'available'
    LIMIT 1;

END $$

DELIMITER ;

-- =========================================
-- PROCEDURE MASTER:
-- CHUYỂN GIƯỜNG BỆNH NHÂN
-- =========================================

DELIMITER $$

CREATE PROCEDURE sp_transfer_patient_bed(
    IN p_patient_id INT,
    IN p_target_dept_id INT,
    OUT p_new_bed_id INT,
    OUT p_message VARCHAR(255)
)
BEGIN

    DECLARE v_patient_status VARCHAR(20);

    DECLARE v_old_bed_id INT;

    DECLARE v_dept_count INT;

    DECLARE v_dept_name VARCHAR(100);

    -- =========================================
    -- KIỂM TRA KHOA CÓ TỒN TẠI KHÔNG
    -- =========================================

    SELECT COUNT(*)
    INTO v_dept_count
    FROM departments
    WHERE dept_id = p_target_dept_id;

    IF v_dept_count = 0 THEN

        SET p_new_bed_id = NULL;

        SET p_message = 'Tu choi: Dept_ID khong ton tai';

    ELSE

        -- =========================================
        -- LẤY TÊN KHOA
        -- =========================================

        SELECT dept_name
        INTO v_dept_name
        FROM departments
        WHERE dept_id = p_target_dept_id;

        -- =========================================
        -- LẤY THÔNG TIN BỆNH NHÂN
        -- =========================================

        SELECT patient_status, current_bed_id
        INTO v_patient_status, v_old_bed_id
        FROM patients
        WHERE patient_id = p_patient_id;

        -- =========================================
        -- BẪY BỆNH NHÂN ĐÃ XUẤT VIỆN
        -- =========================================

        IF v_patient_status = 'Completed' THEN

            SET p_new_bed_id = NULL;

            SET p_message = 'Tu choi: Benh nhan da xuat vien';

        ELSE

            -- =========================================
            -- GỌI PROCEDURE PHỤ
            -- =========================================

            CALL sp_find_available_bed(
                p_target_dept_id,
                p_new_bed_id
            );

            -- =========================================
            -- BẪY HẾT GIƯỜNG
            -- =========================================

            IF p_new_bed_id IS NULL THEN

                SET p_message = CONCAT(
                    'Tu choi: Khoa ',
                    v_dept_name,
                    ' da het giuong'
                );

            ELSE

                START TRANSACTION;

                -- =========================================
                -- GIẢI PHÓNG GIƯỜNG CŨ
                -- =========================================

                UPDATE beds
                SET bed_status = 'available'
                WHERE bed_id = v_old_bed_id;

                -- =========================================
                -- KHÓA GIƯỜNG MỚI
                -- =========================================

                UPDATE beds
                SET bed_status = 'occupied'
                WHERE bed_id = p_new_bed_id;

                -- =========================================
                -- CẬP NHẬT GIƯỜNG MỚI CHO BỆNH NHÂN
                -- =========================================

                UPDATE patients
                SET current_bed_id = p_new_bed_id
                WHERE patient_id = p_patient_id;

                COMMIT;

                SET p_message = 'Chuyen giuong thanh cong';

            END IF;

        END IF;

    END IF;

END $$

DELIMITER ;

-- =========================================
-- TEST 1:
-- CHUYỂN KHOA THÀNH CÔNG
-- =========================================

CALL sp_transfer_patient_bed(
    1,
    2,
    @new_bed,
    @msg
);

SELECT @new_bed, @msg;

-- =========================================
-- TEST 2:
-- HẾT GIƯỜNG TRỐNG
-- KHOA 3 KHÔNG CÒN GIƯỜNG AVAILABLE
-- =========================================

CALL sp_transfer_patient_bed(
    1,
    3,
    @new_bed,
    @msg
);

SELECT @new_bed, @msg;

-- =========================================
-- TEST 3:
-- BỆNH NHÂN ĐÃ XUẤT VIỆN
-- =========================================

CALL sp_transfer_patient_bed(
    2,
    1,
    @new_bed,
    @msg
);

SELECT @new_bed, @msg;

-- =========================================
-- TEST 4:
-- Dept_ID KHÔNG TỒN TẠI
-- =========================================

CALL sp_transfer_patient_bed(
    1,
    999,
    @new_bed,
    @msg
);

SELECT @new_bed, @msg;
