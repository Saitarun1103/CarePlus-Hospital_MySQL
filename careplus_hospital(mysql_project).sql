CREATE DATABASE careplus_hospital;

USE careplus_hospital;

-- 1. Independent Master Tables
CREATE TABLE patients (
    patient_id VARCHAR(20) PRIMARY KEY,
    patient_name VARCHAR(100) NOT NULL,
    age INT NOT NULL,
    gender VARCHAR(10) NOT NULL,
    city VARCHAR(50) NOT NULL,
    patient_type VARCHAR(20) NOT NULL,
    preferred_time_slot VARCHAR(20),
    registration_date DATE NOT NULL
);

CREATE TABLE doctors (
    doctor_id VARCHAR(10) PRIMARY KEY,
    doctor_name VARCHAR(100) NOT NULL,
    specialty VARCHAR(50) NOT NULL,
    hire_date DATE NOT NULL,
    rating DECIMAL(3,2),
    employment_type VARCHAR(20) NOT NULL,
    is_active VARCHAR(3) NOT NULL DEFAULT 'Yes'
);

CREATE TABLE rooms (
    room_id VARCHAR(10) PRIMARY KEY,
    room_type VARCHAR(30) NOT NULL,
    floor INT NOT NULL,
    equipment_type VARCHAR(50),
    capacity INT NOT NULL,
    last_maintenance_date DATE,
    is_available VARCHAR(3) NOT NULL DEFAULT 'Yes'
);

-- 2. Dependent Transactional Tables
CREATE TABLE appointments (
    appointment_id VARCHAR(20) PRIMARY KEY,
    patient_id VARCHAR(20) NOT NULL,
    appointment_date DATE NOT NULL,
    doctor_id VARCHAR(10) NOT NULL,
    service_type VARCHAR(30) NOT NULL,
    priority VARCHAR(10) NOT NULL,
    estimated_cost DECIMAL(10,2) NOT NULL,
    booking_channel VARCHAR(20) NOT NULL,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id)
);

CREATE TABLE treatments (
    treatment_id VARCHAR(20) PRIMARY KEY,
    appointment_id VARCHAR(20) NOT NULL,
    doctor_id VARCHAR(10) NOT NULL,
    room_id VARCHAR(10) NOT NULL,
    actual_treatment_date DATE,
    status VARCHAR(20) NOT NULL,
    treatment_attempt INT NOT NULL DEFAULT 1,
    treatment_duration_min INT,
    waiting_time_min INT,
    treatment_cost DECIMAL(10,2),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id),
    FOREIGN KEY (room_id) REFERENCES rooms(room_id)
);

-- Data Import & Row Count Verification
SELECT 'patients' AS table_name, COUNT(*) AS row_count FROM patients
UNION ALL
SELECT 'doctors', COUNT(*) FROM doctors
UNION ALL
SELECT 'rooms', COUNT(*) FROM rooms
UNION ALL
SELECT 'appointments', COUNT(*) FROM appointments
UNION ALL
SELECT 'treatments', COUNT(*) FROM treatments;


-- Basic Analysis & Data Exploration (Sprint 3)

-- 1. What is the total number of patients? (Result: 400)
SELECT COUNT(*) AS total_patients FROM patients;

-- 2. What is the total number of appointments? (Result: 3,000)
SELECT COUNT(*) AS total_appointments FROM appointments;

-- 3. What is the total number of treatment records? (Result: 3,500)
SELECT COUNT(*) AS total_treatments FROM treatments;

-- 4. What are the different medical service types?
SELECT DISTINCT service_type FROM appointments;

-- 5. How many doctors are currently active? (Result: 72)
SELECT COUNT(*) AS active_doctors FROM doctors WHERE is_active = 'Yes';

-- 6. What are the different room types?
SELECT DISTINCT room_type FROM rooms;

-- 7. What is the total estimated appointment value? (Result: 14,331,792.44)
SELECT ROUND(SUM(estimated_cost), 2) AS total_estimated_value FROM appointments;

-- 8. What is the average treatment duration? (Result: 38.72 mins)
SELECT ROUND(AVG(treatment_duration_min), 2) AS avg_treatment_duration_min FROM treatments;


-- Objective-Based Business Analysis (Sprint 4)
-- 4.1 Understand Patient and Appointment Demand
-- Q1: Which cities and service types generate the highest volume of 'High' priority appointments?
SELECT 
    p.city, 
    a.service_type,
    COUNT(a.appointment_id) AS total_urgent
FROM appointments a
JOIN patients p ON a.patient_id = p.patient_id
WHERE a.priority = 'High'
GROUP BY p.city, a.service_type
ORDER BY total_urgent DESC;

-- Q2: How do appointment volumes and total estimated revenues compare across patient types?
SELECT 
    p.patient_type, 
    COUNT(a.appointment_id) AS total_vol, 
    ROUND(SUM(a.estimated_cost), 2) AS total_revenue
FROM appointments a
JOIN patients p ON a.patient_id = p.patient_id
GROUP BY p.patient_type
ORDER BY total_revenue DESC;

-- Q3: Which booking channels drive the highest appointment demand and average ticket value?
SELECT 
    booking_channel,
    COUNT(appointment_id) AS total_bookings,
    ROUND(AVG(estimated_cost), 2) AS avg_estimated_cost,
    ROUND(SUM(estimated_cost), 2) AS total_channel_value
FROM appointments
GROUP BY booking_channel
ORDER BY total_bookings DESC;

-- 4.2 Understand Patient Appointment Behaviour
-- Q4: Who are the top 10 patients by cumulative estimated appointment value and visit frequency?
SELECT 
    p.patient_id,
    p.patient_name,
    p.patient_type,
    p.city,
    COUNT(a.appointment_id) AS total_visits,
    ROUND(SUM(a.estimated_cost), 2) AS cumulative_value
FROM patients p
JOIN appointments a ON p.patient_id = a.patient_id
GROUP BY p.patient_id, p.patient_name, p.patient_type, p.city
ORDER BY cumulative_value DESC
LIMIT 10;

-- Q5: How do monthly appointment bookings trend over time?
SELECT 
    DATE_FORMAT(appointment_date, '%Y-%m') AS booking_month,
    COUNT(appointment_id) AS total_appointments,
    ROUND(SUM(estimated_cost), 2) AS monthly_estimated_revenue
FROM appointments
GROUP BY booking_month
ORDER BY booking_month ;


-- 4.3 Evaluate Treatment Performance
-- Q6: How do average waiting times and case counts compare across treatment statuses?
SELECT 
    status, 
    ROUND(AVG(waiting_time_min), 2) AS avg_wait, 
    ROUND(AVG(treatment_duration_min), 2) AS avg_duration,
    COUNT(treatment_id) AS total_cases
FROM treatments
GROUP BY status
ORDER BY avg_wait DESC;


-- Q7: How do treatment completion and cancellation/no-show rates compare across cities?
SELECT 
    p.city,
    COUNT(t.treatment_id) AS total_treatments,
    SUM(CASE WHEN t.status = 'Completed' THEN 1 ELSE 0 END) AS completed_cases,
    SUM(CASE WHEN t.status IN ('Cancelled', 'No-Show') THEN 1 ELSE 0 END) AS lost_cases,
    ROUND(SUM(CASE WHEN t.status = 'Completed' THEN 1 ELSE 0 END) * 100.0 / COUNT(t.treatment_id), 2) AS completion_rate_pct
FROM treatments t
JOIN appointments a ON t.appointment_id = a.appointment_id
JOIN patients p ON a.patient_id = p.patient_id
GROUP BY p.city
ORDER BY completion_rate_pct DESC;

-- 4.4 Understand Doctor and Room Performance
-- Q8: How is the completed treatment workload distributed across doctors and specialties?
SELECT 
    d.doctor_id,
    d.doctor_name, 
    d.specialty,
    d.rating,
    COUNT(t.treatment_id) AS treatments_handled,
    ROUND(AVG(t.treatment_duration_min), 2) AS avg_duration_min
FROM treatments t
JOIN doctors d ON t.doctor_id = d.doctor_id
WHERE t.status = 'Completed'
GROUP BY d.doctor_id, d.doctor_name, d.specialty, d.rating
ORDER BY treatments_handled DESC;

-- Q9: How are rooms and equipment types utilized across treatments?
SELECT 
    r.room_type,
    r.equipment_type,
    COUNT(t.treatment_id) AS total_treatments,
    ROUND(AVG(t.treatment_duration_min), 2) AS avg_room_duration,
    ROUND(AVG(t.waiting_time_min), 2) AS avg_room_wait
FROM rooms r
LEFT JOIN treatments t ON r.room_id = t.room_id
GROUP BY r.room_type, r.equipment_type
ORDER BY total_treatments DESC;

-- 4.5 Identify Treatment and Appointment Problems
-- Q10: Which service types most frequently require more than one treatment attempt?
SELECT 
    a.service_type, 
    COUNT(t.treatment_id) AS problem_cases, 
    MAX(t.treatment_attempt) AS max_attempts,
    ROUND(AVG(t.waiting_time_min), 2) AS avg_wait_on_reattempts
FROM treatments t
JOIN appointments a ON t.appointment_id = a.appointment_id
WHERE t.treatment_attempt > 1
GROUP BY a.service_type
ORDER BY problem_cases DESC;

-- ORDER BY problem_cases DESC;
-- Q11: Does appointment priority level impact waiting times or completion outcomes?
SELECT 
    a.priority,
    COUNT(t.treatment_id) AS total_treatments,
    ROUND(AVG(t.waiting_time_min), 2) AS avg_wait_time,
    SUM(CASE WHEN t.status = 'Completed' THEN 1 ELSE 0 END) AS completed,
    SUM(CASE WHEN t.status IN ('Cancelled', 'No-Show') THEN 1 ELSE 0 END) AS cancelled_or_noshow
FROM appointments a
JOIN treatments t ON a.appointment_id = t.appointment_id
GROUP BY a.priority
ORDER BY avg_wait_time DESC;
