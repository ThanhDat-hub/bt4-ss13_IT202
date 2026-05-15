-- Phần A: Phân tích kỹ thuật

-- Cần tạo 2 Trigger:
-- 1. BEFORE INSERT: kiểm tra khi thêm lịch mới
-- 2. BEFORE UPDATE: kiểm tra khi dời lịch hoặc cập nhật lịch

-- Điều kiện kiểm tra trùng lịch:
-- - Cùng doctor_id
-- - Cùng appointment_date
-- - status khác 'Cancelled'

-- Ngoại lệ 1:
-- Các lịch có status = 'Cancelled' được xem là khung giờ trống.

-- Ngoại lệ 2:
-- Khi UPDATE, phải loại bỏ chính bản ghi đang cập nhật:
-- appointment_id <> OLD.appointment_id

-- Phần B: Triển khai mã nguồn

-- Xóa trigger cũ nếu tồn tại
DROP TRIGGER IF EXISTS trg_prevent_double_booking_insert;
DROP TRIGGER IF EXISTS trg_prevent_double_booking_update;

DELIMITER //

-- Trigger kiểm tra khi INSERT
CREATE TRIGGER trg_prevent_double_booking_insert
BEFORE INSERT
ON Appointments
FOR EACH ROW
BEGIN

    IF EXISTS (
        SELECT 1
        FROM Appointments
        WHERE doctor_id = NEW.doctor_id
        AND appointment_date = NEW.appointment_date
        AND status <> 'Cancelled'
    ) THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Bac si da co lich hen vao khung gio nay';

    END IF;

END //

-- Trigger kiểm tra khi UPDATE
CREATE TRIGGER trg_prevent_double_booking_update
BEFORE UPDATE
ON Appointments
FOR EACH ROW
BEGIN

    IF EXISTS (
        SELECT 1
        FROM Appointments
        WHERE doctor_id = NEW.doctor_id
        AND appointment_date = NEW.appointment_date
        AND status <> 'Cancelled'
        AND appointment_id <> OLD.appointment_id
    ) THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Bac si da co lich hen vao khung gio nay';

    END IF;

END //

DELIMITER ;

-- Phần C: Kiểm thử nghiệm thu

-- 1. Lịch mới ở khung giờ trống -> Thành công
INSERT INTO Appointments(
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
)
VALUES(
    200,
    1,
    101,
    '2027-08-10 14:00:00',
    'Pending'
);

-- 2. Lịch mới trùng giờ với ca Pending -> Bị chặn
INSERT INTO Appointments(
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
)
VALUES(
    201,
    2,
    101,
    '2026-06-10 08:30:00',
    'Pending'
);

-- 3. Lịch mới trùng giờ với ca Cancelled -> Thành công
INSERT INTO Appointments(
    appointment_id,
    patient_id,
    doctor_id,
    appointment_date,
    status
)
VALUES(
    202,
    1,
    101,
    '2026-05-02 10:00:00',
    'Pending'
);

-- 4. Cập nhật trạng thái Pending -> Completed -> Thành công
UPDATE Appointments
SET status = 'Completed'
WHERE appointment_id = 104;