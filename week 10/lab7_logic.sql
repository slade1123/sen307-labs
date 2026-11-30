USE sen307_12219;
CREATE OR REPLACE VIEW student_course_summary AS
SELECT s.student_id, s.matric_no, s.full_name,
COUNT(e.course_id) AS total_courses
FROM Student s
LEFT JOIN Enrolment e ON s.student_id = e.student_id
GROUP BY s.student_id, s.matric_no, s.full_name;
-- Use it like a table:
SELECT * FROM student_course_summary ORDER BY total_courses DESC;

SELECT student_id, matric_no, full_name, total_courses
FROM student_course_summary
WHERE total_courses >= 3
ORDER BY total_courses DESC, full_name;

DROP PROCEDURE IF EXISTS enroll_student;

DELIMITER //
CREATE PROCEDURE enroll_student(
    IN p_student_id INT,
    IN p_course_id  INT,
    IN p_session    VARCHAR(9)
)
BEGIN
    DECLARE v_dup TINYINT DEFAULT 0;

    IF NOT EXISTS (SELECT 1 FROM student WHERE student_id = p_student_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No such student';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM course WHERE course_id = p_course_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No such course';
    END IF;

    BEGIN
        DECLARE CONTINUE HANDLER FOR 1062 SET v_dup = 1;
        INSERT INTO enrolment (student_id, course_id, session)
        VALUES (p_student_id, p_course_id, p_session);
    END;

    IF v_dup = 1 THEN
        SELECT 'Student is already registered for this course' AS message;
    ELSE
        SELECT 'Enrolment successful' AS message;
    END IF;
END //
DELIMITER ;

CALL enroll_student(19, 2, '2024/2025');  -- Enrolment successful
CALL enroll_student(19, 2, '2024/2025');  -- already registered

SET SESSION cte_max_recursion_depth = 1000;
INSERT INTO Student (matric_no, full_name)
WITH RECURSIVE seq(n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM seq WHERE n < 40)
SELECT CONCAT('CAP', LPAD(n, 4, '0')), CONCAT('Capacity Test ', n) FROM seq;

SET @needed = 40 - (SELECT COUNT(*) FROM Enrolment WHERE course_id = 3);
PREPARE fill FROM
'INSERT INTO Enrolment (student_id, course_id)
SELECT student_id, 3 FROM Student
WHERE matric_no LIKE ''CAP%'' ORDER BY student_id LIMIT ?';
EXECUTE fill USING @needed;
DEALLOCATE PREPARE fill;
SELECT COUNT(*) AS students_in_course_3 FROM Enrolment WHERE course_id = 3;
CALL enroll_student((SELECT student_id FROM Student WHERE matric_no = '12219'), 3);
DELETE FROM Enrolment
WHERE student_id IN (SELECT student_id FROM Student WHERE matric_no LIKE 'CAP%');
DELETE FROM Student WHERE matric_no LIKE 'CAP%';
