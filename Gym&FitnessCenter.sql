
-- PART 1: CREATE DATABASE AND TABLES 
CREATE DATABASE IF NOT EXISTS gym_fitness;
USE gym_fitness;

CREATE TABLE Member (
    Member_ID  INT AUTO_INCREMENT PRIMARY KEY,
    First_Name VARCHAR(50)  NOT NULL,
    Last_Name  VARCHAR(50)  NOT NULL,
    Email      VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE Member_Phone (
    Member_ID INT NOT NULL,
    Phone     CHAR(10) NOT NULL,
    PRIMARY KEY (Member_ID, Phone),
    CONSTRAINT fk_phone_member FOREIGN KEY (Member_ID)
        REFERENCES Member (Member_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_member_phone CHECK (Phone REGEXP '^[0-9]{10}$')
);

CREATE TABLE Gym_Branch (
    Branch_ID    INT AUTO_INCREMENT PRIMARY KEY,
    Branch_Name  VARCHAR(100) NOT NULL UNIQUE,
    Address      VARCHAR(255) NOT NULL,
    Opening_Time TIME NOT NULL,
    Closing_Time TIME NOT NULL,
    CONSTRAINT chk_branch_hours CHECK (Opening_Time < Closing_Time)
);

CREATE TABLE Trainer (
    Trainer_ID       INT AUTO_INCREMENT PRIMARY KEY,
    First_Name       VARCHAR(50)  NOT NULL,
    Last_Name        VARCHAR(50)  NOT NULL,
    Phone            CHAR(10)     NOT NULL,
    Specialization   VARCHAR(100) NOT NULL,
    Experience_Years TINYINT UNSIGNED NOT NULL DEFAULT 0,
    Branch_ID        INT NOT NULL,
    CONSTRAINT fk_trainer_branch FOREIGN KEY (Branch_ID)
        REFERENCES Gym_Branch (Branch_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_trainer_phone CHECK (Phone REGEXP '^[0-9]{10}$'),
    CONSTRAINT chk_trainer_exp   CHECK (Experience_Years >= 0)
);

CREATE TABLE Membership (
    Membership_ID INT AUTO_INCREMENT PRIMARY KEY,
    Member_ID     INT NOT NULL UNIQUE,          -- UNIQUE keeps "Has" one-to-one
    Plan_Name     VARCHAR(50)   NOT NULL,
    Fee           DECIMAL(10,2) NOT NULL,
    Status        VARCHAR(10)   NOT NULL DEFAULT 'Active',
    Start_Date    DATE NOT NULL,
    End_Date      DATE NOT NULL,
    -- derived attribute: calculated by MySQL, never typed in
    Duration_Days INT GENERATED ALWAYS AS (DATEDIFF(End_Date, Start_Date)) VIRTUAL,
    CONSTRAINT fk_membership_member FOREIGN KEY (Member_ID)
        REFERENCES Member (Member_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_membership_fee CHECK (Fee >= 0),
    CONSTRAINT chk_membership_status
        CHECK (Status IN ('Active', 'Expired', 'Frozen', 'Cancelled')),
    CONSTRAINT chk_membership_dates CHECK (End_Date >= Start_Date)
);

CREATE TABLE Payment (
    Payment_ID    INT AUTO_INCREMENT PRIMARY KEY,
    Membership_ID INT NOT NULL,                 -- the member is reached via Membership
    Amount        DECIMAL(10,2) NOT NULL,
    Payment_Date  DATE NOT NULL,
    Status        VARCHAR(10) NOT NULL DEFAULT 'Pending',
    CONSTRAINT fk_payment_membership FOREIGN KEY (Membership_ID)
        REFERENCES Membership (Membership_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_payment_amount CHECK (Amount > 0),
    CONSTRAINT chk_payment_status
        CHECK (Status IN ('Pending', 'Completed', 'Failed'))
);

CREATE TABLE Workout_Plan (
    Plan_ID          INT AUTO_INCREMENT PRIMARY KEY,
    Plan_Name        VARCHAR(100) NOT NULL,
    Goal_Type        VARCHAR(50)  NOT NULL,
    Difficulty_Level VARCHAR(12)  NOT NULL,
    Duration_Weeks   SMALLINT     NOT NULL,
    Trainer_ID       INT NOT NULL,
    CONSTRAINT fk_plan_trainer FOREIGN KEY (Trainer_ID)
        REFERENCES Trainer (Trainer_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_plan_level
        CHECK (Difficulty_Level IN ('Beginner', 'Intermediate', 'Advanced')),
    CONSTRAINT chk_plan_weeks CHECK (Duration_Weeks > 0)
);

CREATE TABLE Exercise (
    Exercise_ID        INT AUTO_INCREMENT PRIMARY KEY,
    Exercise_Name      VARCHAR(100) NOT NULL UNIQUE,
    Instructions       TEXT,
    Equipment_Required VARCHAR(100)
);

-- "Follows" relationship (Member M:N Workout_Plan)
CREATE TABLE Member_Workout_Plan (
    Member_ID  INT NOT NULL,
    Plan_ID    INT NOT NULL,
    Start_Date DATE NOT NULL,
    End_Date   DATE,
    Status     VARCHAR(10) NOT NULL DEFAULT 'Active',
    PRIMARY KEY (Member_ID, Plan_ID, Start_Date),
    CONSTRAINT fk_mwp_member FOREIGN KEY (Member_ID)
        REFERENCES Member (Member_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_mwp_plan FOREIGN KEY (Plan_ID)
        REFERENCES Workout_Plan (Plan_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_mwp_dates CHECK (End_Date IS NULL OR End_Date >= Start_Date),
    CONSTRAINT chk_mwp_status
        CHECK (Status IN ('Active', 'Completed', 'Paused', 'Cancelled'))
);

-- "Contains" relationship (Workout_Plan M:N Exercise)
CREATE TABLE Plan_Exercise (
    Plan_ID      INT NOT NULL,
    Exercise_ID  INT NOT NULL,
    Sets         SMALLINT NOT NULL,
    Repetitions  SMALLINT NOT NULL,
    Rest_Seconds SMALLINT NOT NULL DEFAULT 60,
    PRIMARY KEY (Plan_ID, Exercise_ID),
    CONSTRAINT fk_pe_plan FOREIGN KEY (Plan_ID)
        REFERENCES Workout_Plan (Plan_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_pe_exercise FOREIGN KEY (Exercise_ID)
        REFERENCES Exercise (Exercise_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_pe_sets CHECK (Sets > 0),
    CONSTRAINT chk_pe_reps CHECK (Repetitions > 0),
    CONSTRAINT chk_pe_rest CHECK (Rest_Seconds >= 0)
);

-- weak entity: key is Member_ID + Attendance_Date
CREATE TABLE Attendance_Record (
    Member_ID       INT  NOT NULL,
    Attendance_Date DATE NOT NULL,
    Check_In_Time   TIME NOT NULL,
    Check_Out_Time  TIME,
    Branch_ID       INT  NOT NULL,
    PRIMARY KEY (Member_ID, Attendance_Date),
    CONSTRAINT fk_att_member FOREIGN KEY (Member_ID)
        REFERENCES Member (Member_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_att_branch FOREIGN KEY (Branch_ID)
        REFERENCES Gym_Branch (Branch_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_att_times
        CHECK (Check_Out_Time IS NULL OR Check_Out_Time >= Check_In_Time)
);

CREATE TABLE Fitness_Goal (
    Goal_ID       INT AUTO_INCREMENT PRIMARY KEY,
    Member_ID     INT NOT NULL,
    Goal_Type     VARCHAR(50)  NOT NULL,
    Status        VARCHAR(10)  NOT NULL DEFAULT 'Active',
    Start_Date    DATE NOT NULL,
    Target_Date   DATE NOT NULL,
    Target_Value  DECIMAL(8,2) NOT NULL,
    Current_Value DECIMAL(8,2) NOT NULL DEFAULT 0,
    CONSTRAINT fk_goal_member FOREIGN KEY (Member_ID)
        REFERENCES Member (Member_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_goal_status
        CHECK (Status IN ('Active', 'Completed', 'Paused', 'Cancelled')),
    CONSTRAINT chk_goal_dates CHECK (Target_Date >= Start_Date)
);

CREATE TABLE Equipment (
    Equipment_ID     INT AUTO_INCREMENT PRIMARY KEY,
    Equipment_Name   VARCHAR(100) NOT NULL,
    Equipment_Type   VARCHAR(50)  NOT NULL,
    Quantity         INT NOT NULL DEFAULT 0,
    Condition_Status VARCHAR(15) NOT NULL DEFAULT 'Good',
    Branch_ID        INT NOT NULL,
    CONSTRAINT fk_equipment_branch FOREIGN KEY (Branch_ID)
        REFERENCES Gym_Branch (Branch_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_equipment_qty CHECK (Quantity >= 0),
    CONSTRAINT chk_equipment_cond
        CHECK (Condition_Status IN ('Good', 'Needs_Service', 'Out_of_Order'))
);

-- A view to find which member made a payment (Pays = Records + Has)
CREATE VIEW Payment_Member_View AS
SELECT p.Payment_ID, m.Member_ID, m.First_Name, m.Last_Name,
       ms.Membership_ID, p.Amount, p.Payment_Date, p.Status
FROM Payment p
JOIN Membership ms ON ms.Membership_ID = p.Membership_ID
JOIN Member m      ON m.Member_ID = ms.Member_ID;


-- PART 2: SAMPLE DATA (insert parent tables first)
INSERT INTO Gym_Branch (Branch_ID, Branch_Name, Address, Opening_Time, Closing_Time) VALUES
(1, 'FitTrack Sonipat Central', 'Model Town, Sonipat, Haryana', '05:30:00', '22:30:00'),
(2, 'FitTrack Rohini',          'Sector 7, Rohini, New Delhi',  '06:00:00', '22:00:00'),
(3, 'FitTrack Chandigarh',      'Sector 17, Chandigarh',        '05:00:00', '23:00:00');

INSERT INTO Trainer (Trainer_ID, First_Name, Last_Name, Phone, Specialization, Experience_Years, Branch_ID) VALUES
(1, 'Rahul',  'Malhotra', '9811100001', 'Strength Training',   8, 1),
(2, 'Anjali', 'Sethi',    '9811100002', 'Yoga and Flexibility', 5, 1),
(3, 'Vikram', 'Chauhan',  '9811100003', 'Weight Loss',         6, 2),
(4, 'Simran', 'Kaur',     '9811100004', 'Cardio and HIIT',     4, 3);

INSERT INTO Member (Member_ID, First_Name, Last_Name, Email) VALUES
(1, 'Ishaan', 'Verma',  'ishaan.verma@example.com'),
(2, 'Diya',   'Sharma', 'diya.sharma@example.com'),
(3, 'Kabir',  'Singh',  'kabir.singh@example.com'),
(4, 'Ananya', 'Mehta',  'ananya.mehta@example.com'),
(5, 'Rohit',  'Yadav',  'rohit.yadav@example.com');

INSERT INTO Member_Phone (Member_ID, Phone) VALUES
(1, '9876511111'), (1, '9876522222'), (2, '9876533333'),
(3, '9876544444'), (4, '9876555555'), (5, '9876566666');

INSERT INTO Membership (Membership_ID, Member_ID, Plan_Name, Fee, Status, Start_Date, End_Date) VALUES
(1, 1, 'Gold Annual',      18000.00, 'Active',    '2026-01-01', '2026-12-31'),
(2, 2, 'Silver Quarterly',  6000.00, 'Active',    '2026-10-01', '2026-12-31'),
(3, 3, 'Basic Monthly',     2000.00, 'Expired',   '2026-09-01', '2026-09-30'),
(4, 4, 'Gold Annual',      18000.00, 'Frozen',    '2026-03-15', '2027-03-14'),
(5, 5, 'Silver Quarterly',  6000.00, 'Cancelled', '2026-07-01', '2026-09-30');

INSERT INTO Payment (Payment_ID, Membership_ID, Amount, Payment_Date, Status) VALUES
(1, 1, 18000.00, '2026-01-01', 'Completed'),
(2, 2,  3000.00, '2026-10-01', 'Completed'),
(3, 2,  3000.00, '2026-11-01', 'Pending'),
(4, 3,  2000.00, '2026-09-01', 'Completed'),
(5, 4,  9000.00, '2026-03-15', 'Completed'),
(6, 5,  2000.00, '2026-07-01', 'Failed');

INSERT INTO Workout_Plan (Plan_ID, Plan_Name, Goal_Type, Difficulty_Level, Duration_Weeks, Trainer_ID) VALUES
(1, 'Beginner Strength Builder', 'Muscle Gain', 'Beginner',     8, 1),
(2, 'Fat Burn HIIT',             'Weight Loss', 'Intermediate', 6, 4),
(3, 'Flexible Mind',             'Flexibility', 'Beginner',     4, 2),
(4, 'Advanced Power Lifting',    'Strength',    'Advanced',    12, 1);

INSERT INTO Exercise (Exercise_ID, Exercise_Name, Instructions, Equipment_Required) VALUES
(1, 'Barbell Squat', 'Bar on upper back, squat to parallel, drive up.',    'Barbell'),
(2, 'Push-Up',       'Keep body straight, lower chest to floor, push up.', NULL),
(3, 'Deadlift',      'Hinge at hips, flat back, lift bar to standing.',    'Barbell'),
(4, 'Burpees',       'Squat, kick back to plank, push-up, jump up.',       NULL),
(5, 'Jump Rope',     'Light bounces on the balls of the feet.',            'Skipping Rope'),
(6, 'Sun Salutation','Flow through the twelve yoga postures.',             'Yoga Mat');

INSERT INTO Member_Workout_Plan (Member_ID, Plan_ID, Start_Date, End_Date, Status) VALUES
(1, 1, '2026-01-05', '2026-03-01', 'Completed'),
(1, 1, '2026-06-01', NULL,         'Active'),
(1, 4, '2026-09-01', NULL,         'Active'),
(2, 2, '2026-10-05', NULL,         'Active'),
(3, 3, '2026-09-02', '2026-09-30', 'Completed'),
(4, 1, '2026-03-20', '2026-04-20', 'Paused');

INSERT INTO Plan_Exercise (Plan_ID, Exercise_ID, Sets, Repetitions, Rest_Seconds) VALUES
(1, 1, 3, 10, 90), (1, 2, 3, 12, 60), (1, 3, 3, 8, 120),
(2, 4, 4, 15, 30), (2, 5, 5, 50, 30), (2, 2, 3, 20, 45),
(3, 6, 5, 12, 20),
(4, 1, 5, 5, 180), (4, 3, 5, 5, 180);

INSERT INTO Attendance_Record (Member_ID, Attendance_Date, Check_In_Time, Check_Out_Time, Branch_ID) VALUES
(1, '2026-11-02', '06:00:00', '07:30:00', 1),
(1, '2026-11-03', '06:10:00', '07:40:00', 1),
(1, '2026-11-04', '06:05:00', '07:20:00', 2),
(2, '2026-11-02', '18:00:00', '19:15:00', 2),
(2, '2026-11-03', '18:05:00', NULL,       2),
(3, '2026-09-15', '07:00:00', '08:00:00', 3);

INSERT INTO Fitness_Goal (Goal_ID, Member_ID, Goal_Type, Status, Start_Date, Target_Date, Target_Value, Current_Value) VALUES
(1, 1, 'Weight Loss', 'Active',    '2026-01-05', '2026-12-31',  75.00, 78.50),
(2, 1, 'Muscle Gain', 'Completed', '2026-01-05', '2026-06-30',  72.00, 72.00),
(3, 2, 'Endurance',   'Active',    '2026-10-05', '2027-01-31',  30.00, 18.00),
(4, 3, 'Flexibility', 'Paused',    '2026-09-02', '2026-12-31', 100.00, 40.00),
(5, 4, 'Weight Loss', 'Active',    '2026-03-20', '2026-11-30',  60.00, 63.00);

INSERT INTO Equipment (Equipment_ID, Equipment_Name, Equipment_Type, Quantity, Condition_Status, Branch_ID) VALUES
(1, 'Treadmill T200',   'Cardio',           10, 'Good',          1),
(2, 'Olympic Barbell',  'Free Weights',     12, 'Good',          1),
(3, 'Cable Crossover',  'Strength Machine',  2, 'Needs_Service', 2),
(4, 'Yoga Mat',         'Accessories',      40, 'Good',          3),
(5, 'Rowing Machine',   'Cardio',            4, 'Out_of_Order',  2),
(6, 'Treadmill T200',   'Cardio',            8, 'Good',          3);


-- PART 3: TEST QUERIES (checking tables and JOINs)
SHOW TABLES;

-- row count of every table (expected: 5,6,3,4,5,6,4,6,6,9,6,5,6)
SELECT 'Member' AS table_name, COUNT(*) AS row_count FROM Member
UNION ALL SELECT 'Member_Phone', COUNT(*) FROM Member_Phone
UNION ALL SELECT 'Gym_Branch', COUNT(*) FROM Gym_Branch
UNION ALL SELECT 'Trainer', COUNT(*) FROM Trainer
UNION ALL SELECT 'Membership', COUNT(*) FROM Membership
UNION ALL SELECT 'Payment', COUNT(*) FROM Payment
UNION ALL SELECT 'Workout_Plan', COUNT(*) FROM Workout_Plan
UNION ALL SELECT 'Exercise', COUNT(*) FROM Exercise
UNION ALL SELECT 'Member_Workout_Plan', COUNT(*) FROM Member_Workout_Plan
UNION ALL SELECT 'Plan_Exercise', COUNT(*) FROM Plan_Exercise
UNION ALL SELECT 'Attendance_Record', COUNT(*) FROM Attendance_Record
UNION ALL SELECT 'Fitness_Goal', COUNT(*) FROM Fitness_Goal
UNION ALL SELECT 'Equipment', COUNT(*) FROM Equipment;

DESCRIBE Membership;
DESCRIBE Payment;

-- Q1. Member, membership and total paid
SELECT m.Member_ID, m.First_Name, ms.Plan_Name, ms.Status AS MS_Status,
       ms.Duration_Days AS Days, COUNT(p.Payment_ID) AS Payments,
       SUM(p.Amount) AS Total_Paid
FROM Member m
JOIN Membership ms ON ms.Member_ID = m.Member_ID
LEFT JOIN Payment p ON p.Membership_ID = ms.Membership_ID
GROUP BY m.Member_ID, m.First_Name, ms.Plan_Name, ms.Status, ms.Duration_Days
ORDER BY m.Member_ID;

-- Q2. Who made each payment
SELECT Payment_ID, First_Name, Last_Name, Membership_ID, Amount, Status
FROM Payment_Member_View
ORDER BY Payment_ID;

-- Q3. Workout plans with trainer and exercises
SELECT wp.Plan_ID, wp.Plan_Name, t.First_Name AS Trainer, e.Exercise_Name,
       pe.Sets, pe.Repetitions AS Reps, pe.Rest_Seconds AS Rest
FROM Workout_Plan wp
JOIN Trainer t        ON t.Trainer_ID = wp.Trainer_ID
JOIN Plan_Exercise pe ON pe.Plan_ID = wp.Plan_ID
JOIN Exercise e       ON e.Exercise_ID = pe.Exercise_ID
ORDER BY wp.Plan_ID, e.Exercise_ID;

-- Q4. Which member follows which plan
SELECT m.First_Name AS Member, wp.Plan_Name, mwp.Start_Date, mwp.End_Date, mwp.Status
FROM Member_Workout_Plan mwp
JOIN Member m        ON m.Member_ID = mwp.Member_ID
JOIN Workout_Plan wp ON wp.Plan_ID = mwp.Plan_ID
ORDER BY m.Member_ID, mwp.Start_Date;

-- Q5. Attendance with member and branch
SELECT m.First_Name, a.Attendance_Date, a.Check_In_Time AS In_Time,
       a.Check_Out_Time AS Out_Time, b.Branch_Name
FROM Attendance_Record a
JOIN Member m      ON m.Member_ID = a.Member_ID
JOIN Gym_Branch b  ON b.Branch_ID = a.Branch_ID
ORDER BY a.Attendance_Date, m.Member_ID;

-- Q6. Branches with trainer count and equipment needing attention
SELECT b.Branch_Name,
       (SELECT COUNT(*) FROM Trainer t WHERE t.Branch_ID = b.Branch_ID) AS Trainers,
       (SELECT COUNT(*) FROM Equipment e
         WHERE e.Branch_ID = b.Branch_ID AND e.Condition_Status <> 'Good') AS Equip_To_Fix
FROM Gym_Branch b
ORDER BY b.Branch_ID;

-- Constraint tests: each statement below is MEANT TO FAIL (run one at a time)
-- INSERT INTO Member (Member_ID, First_Name, Last_Name, Email) VALUES (1, 'Dup', 'Licate', 'dup@example.com');
-- INSERT INTO Member (First_Name, Last_Name, Email) VALUES ('Copy', 'Cat', 'diya.sharma@example.com');
-- INSERT INTO Payment (Membership_ID, Amount, Payment_Date, Status) VALUES (99, 500, '2026-11-10', 'Pending');
-- DELETE FROM Member WHERE Member_ID = 1;
-- INSERT INTO Payment (Membership_ID, Amount, Payment_Date, Status) VALUES (1, -5, '2026-11-10', 'Pending');
-- UPDATE Membership SET Status = 'Paused' WHERE Membership_ID = 1;
-- INSERT INTO Member_Phone (Member_ID, Phone) VALUES (2, '12345');


-- PART 4: FUNCTIONS
-- One extra table used by Trigger 2 (a diary of membership status changes)
CREATE TABLE IF NOT EXISTS Membership_Status_Log (
    Log_ID        INT AUTO_INCREMENT PRIMARY KEY,
    Membership_ID INT NOT NULL,
    Old_Status    VARCHAR(10) NOT NULL,
    New_Status    VARCHAR(10) NOT NULL,
    Changed_At    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Changed_By    VARCHAR(100) NOT NULL
);

DELIMITER $$

-- Function 1: balance still unpaid on a membership (NULL if membership not found)
CREATE FUNCTION fn_membership_balance(p_membership_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_fee  DECIMAL(10,2) DEFAULT NULL;
    DECLARE v_paid DECIMAL(10,2) DEFAULT 0;

    -- if the membership does not exist, SELECT finds no row (NOT FOUND)
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_fee = NULL;

    SELECT Fee INTO v_fee
    FROM Membership
    WHERE Membership_ID = p_membership_id;

    IF v_fee IS NULL THEN
        RETURN NULL;
    END IF;

    -- only Completed payments count
    SELECT COALESCE(SUM(Amount), 0) INTO v_paid
    FROM Payment
    WHERE Membership_ID = p_membership_id
      AND Status = 'Completed';

    RETURN GREATEST(v_fee - v_paid, 0);
END$$

-- Function 2: number of gym visits of a member between two dates
-- returns -1 (bad dates), -2 (no such member), -9 (any other error)
CREATE FUNCTION fn_visits_in_period(p_member_id INT, p_from DATE, p_to DATE)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION RETURN -9;

    IF p_from IS NULL OR p_to IS NULL OR p_from > p_to THEN
        RETURN -1;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Member WHERE Member_ID = p_member_id) THEN
        RETURN -2;
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM Attendance_Record
    WHERE Member_ID = p_member_id
      AND Attendance_Date BETWEEN p_from AND p_to;

    RETURN v_count;
END$$

DELIMITER ;


-- PART 5: TRIGGERS
DELIMITER $$

-- Trigger 1: validate every payment BEFORE it is stored
CREATE TRIGGER trg_payment_before_insert
BEFORE INSERT ON Payment
FOR EACH ROW
BEGIN
    DECLARE v_status  VARCHAR(10) DEFAULT NULL;
    DECLARE v_balance DECIMAL(10,2);

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_status = NULL;

    -- NEW = the row that is about to be inserted
    SELECT Status INTO v_status
    FROM Membership
    WHERE Membership_ID = NEW.Membership_ID;

    -- Rule 1: membership must exist
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Payment rejected: membership does not exist';
    END IF;

    -- Rule 2: no payment for a Cancelled membership
    IF v_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Payment rejected: membership is Cancelled';
    END IF;

    -- Rule 3: a Completed payment cannot be more than the balance due
    IF NEW.Status = 'Completed' THEN
        SET v_balance = fn_membership_balance(NEW.Membership_ID);
        IF NEW.Amount > v_balance THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment rejected: amount is more than the balance due';
        END IF;
    END IF;
END$$

-- Trigger 2: protect Cancelled memberships and log every status change
CREATE TRIGGER trg_membership_after_update
AFTER UPDATE ON Membership
FOR EACH ROW
BEGIN
    -- OLD = row before update, NEW = row after update
    IF OLD.Status = 'Cancelled' AND NEW.Status <> 'Cancelled' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'A Cancelled membership cannot be re-activated';
    END IF;

    IF OLD.Status <> NEW.Status THEN
        INSERT INTO Membership_Status_Log
            (Membership_ID, Old_Status, New_Status, Changed_By)
        VALUES
            (OLD.Membership_ID, OLD.Status, NEW.Status, CURRENT_USER());
    END IF;
END$$

DELIMITER ;


-- PART 6: STORED PROCEDURES
DELIMITER $$

-- Procedure 1: register a member + phone + membership in one transaction
CREATE PROCEDURE sp_register_member(
    IN  p_first  VARCHAR(50),
    IN  p_last   VARCHAR(50),
    IN  p_email  VARCHAR(100),
    IN  p_phone  CHAR(10),
    IN  p_plan   VARCHAR(50),
    IN  p_fee    DECIMAL(10,2),
    IN  p_start  DATE,
    IN  p_months INT,
    OUT p_member_id INT,
    OUT p_message   VARCHAR(300)
)
BEGIN
    DECLARE v_err VARCHAR(255) DEFAULT '';

    -- error 1062 = duplicate value (e-mail is UNIQUE)
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        ROLLBACK;
        SET p_member_id = NULL;
        SET p_message = 'FAILED: this e-mail is already registered.';
    END;

    -- any other SQL error (bad phone, our own SIGNAL, ...)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
        ROLLBACK;
        SET p_member_id = NULL;
        SET p_message = CONCAT('FAILED: ', v_err);
    END;

    IF p_months IS NULL OR p_months < 1 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Membership length must be at least 1 month';
    END IF;

    START TRANSACTION;

    INSERT INTO Member (First_Name, Last_Name, Email)
    VALUES (p_first, p_last, p_email);

    SET p_member_id = LAST_INSERT_ID();

    INSERT INTO Member_Phone (Member_ID, Phone)
    VALUES (p_member_id, p_phone);

    INSERT INTO Membership (Member_ID, Plan_Name, Fee, Status, Start_Date, End_Date)
    VALUES (p_member_id, p_plan, p_fee, 'Active', p_start,
            DATE_SUB(DATE_ADD(p_start, INTERVAL p_months MONTH), INTERVAL 1 DAY));

    COMMIT;

    SET p_message = CONCAT('SUCCESS: member ', p_member_id,
                           ' registered with a ', p_plan, ' membership.');
END$$

-- Procedure 2: record a payment and return the balance still due
CREATE PROCEDURE sp_record_payment(
    IN  p_membership_id INT,
    IN  p_amount        DECIMAL(10,2),
    IN  p_pay_date      DATE,
    OUT p_balance_after DECIMAL(10,2),
    OUT p_message       VARCHAR(300)
)
BEGIN
    DECLARE v_err VARCHAR(255) DEFAULT '';

    -- any error (including the rules from Trigger 1) lands here
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
        ROLLBACK;
        SET p_message = CONCAT('FAILED: ', v_err);
        SET p_balance_after = fn_membership_balance(p_membership_id);
    END;

    START TRANSACTION;

    -- Trigger 1 checks this row automatically before it is stored
    INSERT INTO Payment (Membership_ID, Amount, Payment_Date, Status)
    VALUES (p_membership_id, p_amount, p_pay_date, 'Completed');

    COMMIT;

    SET p_balance_after = fn_membership_balance(p_membership_id);
    SET p_message = CONCAT('SUCCESS: payment of ', p_amount, ' recorded.');
END$$

DELIMITER ;


-- PART 7: CURSOR PROGRAMS
DELIMITER $$

-- Cursor 1: mark every overdue Active membership as Expired, one by one
CREATE PROCEDURE sp_expire_memberships(
    IN  p_as_of DATE,
    OUT p_expired_count INT
)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_mid  INT;
    DECLARE v_name VARCHAR(101);
    DECLARE v_end  DATE;
    DECLARE v_err  VARCHAR(255) DEFAULT '';

    -- the cursor: rows we will read one at a time
    DECLARE cur_expired CURSOR FOR
        SELECT ms.Membership_ID,
               CONCAT(m.First_Name, ' ', m.Last_Name),
               ms.End_Date
        FROM Membership ms
        JOIN Member m ON m.Member_ID = ms.Member_ID
        WHERE ms.Status = 'Active'
          AND ms.End_Date < p_as_of
        ORDER BY ms.Membership_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;   -- no more rows

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
        ROLLBACK;
        SET p_expired_count = -1;
        SELECT CONCAT('FAILED: ', v_err) AS Result;
    END;

    SET p_expired_count = 0;

    DROP TEMPORARY TABLE IF EXISTS tmp_expired;
    CREATE TEMPORARY TABLE tmp_expired (
        Membership_ID INT,
        Member_Name   VARCHAR(101),
        End_Date      DATE
    );

    START TRANSACTION;

    OPEN cur_expired;
    read_loop: LOOP
        FETCH cur_expired INTO v_mid, v_name, v_end;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        UPDATE Membership SET Status = 'Expired' WHERE Membership_ID = v_mid;
        INSERT INTO tmp_expired VALUES (v_mid, v_name, v_end);
        SET p_expired_count = p_expired_count + 1;
    END LOOP;
    CLOSE cur_expired;

    COMMIT;

    SELECT * FROM tmp_expired ORDER BY Membership_ID;
END$$

-- Cursor 2: payment-dues report for every membership
CREATE PROCEDURE sp_member_dues_report()
BEGIN
    DECLARE v_done    INT DEFAULT 0;
    DECLARE v_mid     INT;
    DECLARE v_name    VARCHAR(101);
    DECLARE v_plan    VARCHAR(50);
    DECLARE v_status  VARCHAR(10);
    DECLARE v_fee     DECIMAL(10,2);
    DECLARE v_balance DECIMAL(10,2);
    DECLARE v_paid    DECIMAL(10,2);
    DECLARE v_state   VARCHAR(15);
    DECLARE v_err     VARCHAR(255) DEFAULT '';

    DECLARE cur_members CURSOR FOR
        SELECT ms.Membership_ID,
               CONCAT(m.First_Name, ' ', m.Last_Name),
               ms.Plan_Name, ms.Status, ms.Fee
        FROM Membership ms
        JOIN Member m ON m.Member_ID = ms.Member_ID
        ORDER BY ms.Membership_ID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err = MESSAGE_TEXT;
        SELECT CONCAT('FAILED: ', v_err) AS Result;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_dues_report;
    CREATE TEMPORARY TABLE tmp_dues_report (
        Membership_ID INT,
        Member_Name   VARCHAR(101),
        Plan_Name     VARCHAR(50),
        MS_Status     VARCHAR(10),
        Fee           DECIMAL(10,2),
        Paid          DECIMAL(10,2),
        Balance_Due   DECIMAL(10,2),
        Payment_State VARCHAR(15)
    );

    OPEN cur_members;
    report_loop: LOOP
        FETCH cur_members INTO v_mid, v_name, v_plan, v_status, v_fee;
        IF v_done = 1 THEN
            LEAVE report_loop;
        END IF;

        SET v_balance = fn_membership_balance(v_mid);   -- reuse Function 1
        SET v_paid = v_fee - v_balance;

        IF v_balance = 0 THEN
            SET v_state = 'Fully Paid';
        ELSEIF v_paid = 0 THEN
            SET v_state = 'Not Paid';
        ELSE
            SET v_state = 'Partially Paid';
        END IF;

        INSERT INTO tmp_dues_report
        VALUES (v_mid, v_name, v_plan, v_status, v_fee, v_paid, v_balance, v_state);
    END LOOP;
    CLOSE cur_members;

    SELECT * FROM tmp_dues_report ORDER BY Membership_ID;
    SELECT SUM(Balance_Due) AS Total_Outstanding FROM tmp_dues_report;
END$$

DELIMITER ;


-- PART 8: DEMO CALLS 

-- ---- Function 1 ----
SELECT Membership_ID, Fee, fn_membership_balance(Membership_ID) AS Balance_Due
FROM Membership;
SELECT fn_membership_balance(99) AS Balance_For_Unknown;

-- ---- Function 2 ----
SELECT fn_visits_in_period(1, '2026-11-01', '2026-11-30') AS Ishaan_Nov_Visits;
SELECT Member_ID, First_Name,
       fn_visits_in_period(Member_ID, '2026-11-01', '2026-11-30') AS Nov_Visits
FROM Member;
SELECT fn_visits_in_period(1, '2026-11-30', '2026-11-01') AS Bad_Range,
       fn_visits_in_period(99, '2026-11-01', '2026-11-30') AS No_Such_Member;

-- ---- Trigger 1 (first three are meant to fail) ----
INSERT INTO Payment (Membership_ID, Amount, Payment_Date, Status)
VALUES (5, 500.00, '2026-12-08', 'Completed');      -- Cancelled membership
INSERT INTO Payment (Membership_ID, Amount, Payment_Date, Status)
VALUES (1, 100.00, '2026-12-08', 'Completed');      -- more than balance
INSERT INTO Payment (Membership_ID, Amount, Payment_Date, Status)
VALUES (99, 100.00, '2026-12-08', 'Completed');     -- membership not found

START TRANSACTION;
INSERT INTO Payment (Membership_ID, Amount, Payment_Date, Status)
VALUES (2, 1000.00, '2026-12-08', 'Completed');     -- valid
SELECT fn_membership_balance(2) AS Balance_Inside;
ROLLBACK;
SELECT fn_membership_balance(2) AS Balance_After_Rollback;

-- ---- Trigger 2 ----
UPDATE Membership SET Status = 'Frozen' WHERE Membership_ID = 1;
UPDATE Membership SET Status = 'Active' WHERE Membership_ID = 1;
UPDATE Membership SET Status = 'Active' WHERE Membership_ID = 5;   -- fails
SELECT Log_ID, Membership_ID, Old_Status, New_Status, Changed_By
FROM Membership_Status_Log;
SELECT Membership_ID, Status FROM Membership WHERE Membership_ID = 5;

-- ---- Procedure 1 ----
CALL sp_register_member('Meera', 'Kapoor', 'meera.kapoor@example.com', '9876577777',
                        'Silver Quarterly', 6000.00, '2026-12-10', 3, @new_id, @msg);
SELECT @new_id AS Member_ID, @msg AS Message;

CALL sp_register_member('Copy', 'Cat', 'diya.sharma@example.com', '9876588888',
                        'Basic Monthly', 2000.00, '2026-12-10', 1, @new_id, @msg);
SELECT @new_id AS Member_ID, @msg AS Message;        -- duplicate e-mail

CALL sp_register_member('Rahul', 'Test', 'rahul.test@example.com', '12345',
                        'Basic Monthly', 2000.00, '2026-12-10', 1, @new_id, @msg);
SELECT @new_id AS Member_ID, @msg AS Message;        -- bad phone

CALL sp_register_member('Neha', 'Test', 'neha.test@example.com', '9876599999',
                        'Basic Monthly', 2000.00, '2026-12-10', 0, @new_id, @msg);
SELECT @new_id AS Member_ID, @msg AS Message;        -- 0 months

SELECT m.Member_ID, m.First_Name, mp.Phone, ms.Plan_Name,
       ms.Start_Date, ms.End_Date, ms.Duration_Days
FROM Member m
JOIN Member_Phone mp ON mp.Member_ID = m.Member_ID
JOIN Membership ms   ON ms.Member_ID = m.Member_ID
WHERE m.Email = 'meera.kapoor@example.com';

-- ---- Procedure 2 ----
CALL sp_record_payment(2, 1000.00, '2026-12-08', @bal, @msg);
SELECT @bal AS Balance_After, @msg AS Message;
CALL sp_record_payment(2, 5000.00, '2026-12-08', @bal, @msg);
SELECT @bal AS Balance_After, @msg AS Message;       -- too large
CALL sp_record_payment(5, 500.00, '2026-12-08', @bal, @msg);
SELECT @bal AS Balance_After, @msg AS Message;       -- cancelled
CALL sp_record_payment(99, 500.00, '2026-12-08', @bal, @msg);
SELECT @bal AS Balance_After, @msg AS Message;       -- not found

SELECT Membership_ID, Amount, Payment_Date, Status
FROM Payment WHERE Membership_ID = 2 ORDER BY Payment_ID;

-- ---- Cursor 1 ----
CALL sp_expire_memberships('2027-01-15', @cnt);
SELECT @cnt AS Expired_Count;
SELECT Log_ID, Membership_ID, Old_Status, New_Status FROM Membership_Status_Log;
CALL sp_expire_memberships('2027-01-15', @cnt);      -- second run: nothing left
SELECT @cnt AS Expired_Count;

-- ---- Cursor 2 ----
CALL sp_member_dues_report();
