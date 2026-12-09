CREATE DATABASE Medi_Core;
USE Medi_Core;


CREATE TABLE HOSPITAL (
    HospitalID    INT IDENTITY(1,1) CONSTRAINT PK_Hospital PRIMARY KEY,
    Name          VARCHAR(150) NOT NULL,
    FacilityType  VARCHAR(30)  NOT NULL
        CONSTRAINT CK_Hospital_Type CHECK (FacilityType IN
            ('Public Hospital','Private Hospital','Public Clinic','Private Clinic')),
    Address       VARCHAR(250) NOT NULL,
    City          VARCHAR(80)  NOT NULL,
    Phone         VARCHAR(20)  NULL
);

CREATE TABLE DEPARTMENT (
    DepartmentID  INT IDENTITY(1,1) CONSTRAINT PK_Department PRIMARY KEY,
    HospitalID    INT          NOT NULL
        CONSTRAINT FK_Department_Hospital REFERENCES HOSPITAL(HospitalID),
    Name          VARCHAR(100) NOT NULL,
    Phone         VARCHAR(20)  NULL,
    CONSTRAINT UQ_Department_Hospital_Name UNIQUE (HospitalID, Name)
);

CREATE TABLE STAFF (
    StaffID       INT IDENTITY(1,1) CONSTRAINT PK_Staff PRIMARY KEY,
    DepartmentID  INT          NOT NULL
        CONSTRAINT FK_Staff_Department REFERENCES DEPARTMENT(DepartmentID),
    FullName      VARCHAR(120) NOT NULL,
    Role          VARCHAR(30)  NOT NULL
        CONSTRAINT CK_Staff_Role CHECK (Role IN
            ('Doctor','Nurse','Pharmacist','Lab Technician','Receptionist','Administrator','Other')),
    Phone         VARCHAR(20)  NULL,
    Email         VARCHAR(120) NULL
        CONSTRAINT UQ_Staff_Email UNIQUE,
    HireDate      DATE         NOT NULL
        CONSTRAINT DF_Staff_HireDate DEFAULT (CAST(GETDATE() AS DATE))
);

CREATE TABLE PATIENT (
    PatientID         INT IDENTITY(1,1) CONSTRAINT PK_Patient PRIMARY KEY,
    FullName          VARCHAR(120) NOT NULL,
    DateOfBirth       DATE         NOT NULL
        CONSTRAINT CK_Patient_DOB CHECK (DateOfBirth <= CAST(GETDATE() AS DATE)),
    Gender            VARCHAR(10)  NOT NULL
        CONSTRAINT CK_Patient_Gender CHECK (Gender IN ('Male','Female','Other')),
    Phone             VARCHAR(20)  NULL,
    Address           VARCHAR(250) NULL,
    RegistrationDate  DATE         NOT NULL
        CONSTRAINT DF_Patient_RegDate DEFAULT (CAST(GETDATE() AS DATE))
);

CREATE TABLE WARD (
    WardID      INT IDENTITY(1,1) CONSTRAINT PK_Ward PRIMARY KEY,
    HospitalID  INT          NOT NULL
        CONSTRAINT FK_Ward_Hospital REFERENCES HOSPITAL(HospitalID),
    WardName    VARCHAR(100) NOT NULL,
    WardType    VARCHAR(30)  NOT NULL
        CONSTRAINT CK_Ward_Type CHECK (WardType IN
            ('General','ICU','Emergency','Maternity','Pediatric','Surgical','Private Room')),
    CONSTRAINT UQ_Ward_Hospital_Name UNIQUE (HospitalID, WardName)
);

CREATE TABLE BED (
    BedID      INT IDENTITY(1,1) CONSTRAINT PK_Bed PRIMARY KEY,
    WardID     INT         NOT NULL
        CONSTRAINT FK_Bed_Ward REFERENCES WARD(WardID),
    BedNumber  VARCHAR(10) NOT NULL,
    BedStatus  VARCHAR(15) NOT NULL
        CONSTRAINT DF_Bed_Status DEFAULT ('Available')
        CONSTRAINT CK_Bed_Status CHECK (BedStatus IN ('Available','Occupied','Maintenance')),
    CONSTRAINT UQ_Bed_Ward_Number UNIQUE (WardID, BedNumber)
);

CREATE TABLE APPOINTMENT (
    AppointmentID        INT IDENTITY(1,1) CONSTRAINT PK_Appointment PRIMARY KEY,
    PatientID            INT          NOT NULL
        CONSTRAINT FK_Appointment_Patient REFERENCES PATIENT(PatientID),
    DoctorID             INT          NOT NULL
        CONSTRAINT FK_Appointment_Doctor REFERENCES STAFF(StaffID),
    AppointmentDateTime  DATETIME2(0) NOT NULL,
    Status               VARCHAR(15)  NOT NULL
        CONSTRAINT DF_Appointment_Status DEFAULT ('Scheduled')
        CONSTRAINT CK_Appointment_Status CHECK (Status IN
            ('Scheduled','Completed','Cancelled','No-Show')),
    Reason               VARCHAR(250) NULL,
    -- a doctor cannot have two appointments at the same time
    CONSTRAINT UQ_Appointment_Doctor_Time UNIQUE (DoctorID, AppointmentDateTime)
);

CREATE TABLE DIAGNOSIS (
    DiagnosisID    INT IDENTITY(1,1) CONSTRAINT PK_Diagnosis PRIMARY KEY,
    DiagnosisCode  VARCHAR(20)  NOT NULL CONSTRAINT UQ_Diagnosis_Code UNIQUE,
    Description    VARCHAR(250) NOT NULL
);


CREATE TABLE ENCOUNTER (
    EncounterID        INT IDENTITY(1,1) CONSTRAINT PK_Encounter PRIMARY KEY,
    PatientID          INT          NOT NULL
        CONSTRAINT FK_Encounter_Patient REFERENCES PATIENT(PatientID),
    DoctorID           INT          NOT NULL
        CONSTRAINT FK_Encounter_Doctor REFERENCES STAFF(StaffID),
    AppointmentID      INT          NULL    -- NULL = walk-in
        CONSTRAINT FK_Encounter_Appointment REFERENCES APPOINTMENT(AppointmentID),
    EncounterDateTime  DATETIME2(0) NOT NULL
        CONSTRAINT DF_Encounter_DateTime DEFAULT (SYSDATETIME()),
    Notes              VARCHAR(1000) NULL
);
-- an appointment can produce at most ONE encounter (1 : 0..1)
CREATE UNIQUE INDEX UX_Encounter_Appointment
    ON ENCOUNTER(AppointmentID) WHERE AppointmentID IS NOT NULL;

CREATE TABLE ENCOUNTER_DIAGNOSIS (
    EncounterID  INT NOT NULL
        CONSTRAINT FK_EncDiag_Encounter REFERENCES ENCOUNTER(EncounterID),
    DiagnosisID  INT NOT NULL
        CONSTRAINT FK_EncDiag_Diagnosis REFERENCES DIAGNOSIS(DiagnosisID),
    Notes        VARCHAR(500) NULL,
    CONSTRAINT PK_EncounterDiagnosis PRIMARY KEY (EncounterID, DiagnosisID)
);

CREATE TABLE PRESCRIPTION (
    PrescriptionID  INT IDENTITY(1,1) CONSTRAINT PK_Prescription PRIMARY KEY,
    EncounterID     INT NOT NULL
        CONSTRAINT FK_Prescription_Encounter REFERENCES ENCOUNTER(EncounterID),
    DateIssued      DATE NOT NULL
        CONSTRAINT DF_Prescription_Date DEFAULT (CAST(GETDATE() AS DATE)),
    Instructions    VARCHAR(500) NULL
);

CREATE TABLE MEDICATION (
    MedicationID    INT IDENTITY(1,1) CONSTRAINT PK_Medication PRIMARY KEY,
    MedicationName  VARCHAR(120) NOT NULL,
    Strength        VARCHAR(30)  NULL,
    Form            VARCHAR(30)  NULL
        CONSTRAINT CK_Medication_Form CHECK (Form IS NULL OR Form IN
            ('Tablet','Capsule','Syrup','Injection','Ointment','Drops','Inhaler','Other')),
    CONSTRAINT UQ_Medication UNIQUE (MedicationName, Strength, Form)
);

CREATE TABLE PRESCRIPTION_ITEM (
    PrescriptionID  INT NOT NULL
        CONSTRAINT FK_PrescItem_Prescription REFERENCES PRESCRIPTION(PrescriptionID),
    MedicationID    INT NOT NULL
        CONSTRAINT FK_PrescItem_Medication REFERENCES MEDICATION(MedicationID),
    Dosage          VARCHAR(50) NOT NULL,
    Frequency       VARCHAR(50) NOT NULL,
    Duration        VARCHAR(50) NOT NULL,
    CONSTRAINT PK_PrescriptionItem PRIMARY KEY (PrescriptionID, MedicationID)
);


CREATE TABLE LAB_TEST (
    LabTestID    INT IDENTITY(1,1) CONSTRAINT PK_LabTest PRIMARY KEY,
    TestName     VARCHAR(120) NOT NULL CONSTRAINT UQ_LabTest_Name UNIQUE,
    Description  VARCHAR(250) NULL
);

CREATE TABLE LAB_ORDER (
    LabOrderID   INT IDENTITY(1,1) CONSTRAINT PK_LabOrder PRIMARY KEY,
    EncounterID  INT NOT NULL
        CONSTRAINT FK_LabOrder_Encounter REFERENCES ENCOUNTER(EncounterID),
    OrderDate    DATE NOT NULL
        CONSTRAINT DF_LabOrder_Date DEFAULT (CAST(GETDATE() AS DATE)),
    Status       VARCHAR(15) NOT NULL
        CONSTRAINT DF_LabOrder_Status DEFAULT ('Ordered')
        CONSTRAINT CK_LabOrder_Status CHECK (Status IN
            ('Ordered','In Progress','Completed','Cancelled'))
);

CREATE TABLE LAB_ORDER_ITEM (
    LabOrderID  INT NOT NULL
        CONSTRAINT FK_LabItem_Order REFERENCES LAB_ORDER(LabOrderID),
    LabTestID   INT NOT NULL
        CONSTRAINT FK_LabItem_Test REFERENCES LAB_TEST(LabTestID),
    Result      VARCHAR(500) NULL,
    ResultDate  DATE NULL,
    CONSTRAINT PK_LabOrderItem PRIMARY KEY (LabOrderID, LabTestID)
);

CREATE TABLE ADMISSION (
    AdmissionID    INT IDENTITY(1,1) CONSTRAINT PK_Admission PRIMARY KEY,
    PatientID      INT NOT NULL
        CONSTRAINT FK_Admission_Patient REFERENCES PATIENT(PatientID),
    BedID          INT NOT NULL
        CONSTRAINT FK_Admission_Bed REFERENCES BED(BedID),
    AdmitDate      DATETIME2(0) NOT NULL
        CONSTRAINT DF_Admission_AdmitDate DEFAULT (SYSDATETIME()),
    DischargeDate  DATETIME2(0) NULL,   -- NULL while patient is still admitted
    CONSTRAINT CK_Admission_Dates
        CHECK (DischargeDate IS NULL OR DischargeDate >= AdmitDate)
);

INSERT INTO HOSPITAL (Name, FacilityType, Address, City, Phone)
VALUES
('City General Hospital', 'Public Hospital', 'Main Road, Sector F-8', 'Islamabad', '0511111111'),
('Shifa Medical Center', 'Private Hospital', 'H-8, Islamabad', 'Islamabad', '0512222222'),
('Al-Noor Clinic', 'Private Clinic', 'Blue Area', 'Islamabad', '0513333333');

INSERT INTO DEPARTMENT (HospitalID, Name, Phone)
VALUES
(1, 'Cardiology', '0511000001'),
(1, 'Neurology', '0511000002'),
(1, 'Emergency', '0511000003'),
(2, 'Pediatrics', '0512000001'),
(2, 'Surgery', '0512000002'),
(3, 'General Medicine', '0513000001');

INSERT INTO STAFF (DepartmentID, FullName, Role, Phone, Email, HireDate)
VALUES
(1, 'Ahmed Khan', 'Doctor', '03001111111', 'ahmed@gmail.com', '2020-01-15'),
(1, 'Sara Ali', 'Nurse', '03002222222', 'sara@gmail.com', '2021-03-10'),
(2, 'Usman Malik', 'Doctor', '03003333333', 'usman@gmail.com', '2019-06-20'),
(3, 'Ayesha Noor', 'Doctor', '03004444444', 'ayesha@gmail.com', '2022-02-01'),
(4, 'Hassan Raza', 'Doctor', '03005555555', 'hassan@gmail.com', '2020-08-12'),
(5, 'Fatima Ahmed', 'Doctor', '03006666666', 'fatima@gmail.com', '2018-11-05'),
(1, 'Bilal Shah', 'Pharmacist', '03007777777', 'bilal@gmail.com', '2023-01-10'),
(3, 'Zain Abbas', 'Receptionist', '03008888888', 'zain@gmail.com', '2022-07-15');

INSERT INTO PATIENT
(FullName, DateOfBirth, Gender, Phone, Address, RegistrationDate)
VALUES
('Ali Hassan', '1995-05-12', 'Male', '03111111111', 'G-10 Islamabad', '2024-01-10'),
('Mariam Khan', '2000-08-20', 'Female', '03112222222', 'I-8 Islamabad', '2024-01-12'),
('Usama Ahmed', '1988-03-15', 'Male', '03113333333', 'Rawalpindi', '2024-02-01'),
('Hira Malik', '2010-11-25', 'Female', '03114444444', 'F-7 Islamabad', '2024-02-05'),
('Hamza Raza', '1975-07-09', 'Male', '03115555555', 'G-9 Islamabad', '2024-02-10'),
('Ayesha Siddiqui', '1998-12-30', 'Female', '03116666666', 'Bahria Town', '2024-03-01');

INSERT INTO WARD (HospitalID, WardName, WardType)
VALUES
(1, 'General Ward A', 'General'),
(1, 'ICU Ward', 'ICU'),
(1, 'Emergency Ward', 'Emergency'),
(2, 'Maternity Ward', 'Maternity'),
(2, 'Children Ward', 'Pediatric'),
(3, 'Private Ward', 'Private Room');

INSERT INTO BED (WardID, BedNumber, BedStatus)
VALUES
(1, 'A101', 'Available'),
(1, 'A102', 'Occupied'),
(1, 'A103', 'Available'),
(2, 'ICU01', 'Occupied'),
(2, 'ICU02', 'Available'),
(3, 'E101', 'Available'),
(4, 'M101', 'Occupied'),
(5, 'P101', 'Available'),
(6, 'PR01', 'Available');

INSERT INTO APPOINTMENT
(PatientID, DoctorID, AppointmentDateTime, Status, Reason)
VALUES
(1, 1, '2026-12-08 09:00:00', 'Scheduled', 'Chest pain'),
(2, 1, '2026-12-08 10:00:00', 'Scheduled', 'Heart checkup'),
(3, 3, '2026-12-08 11:00:00', 'Scheduled', 'Headache'),
(4, 5, '2026-12-09 09:30:00', 'Scheduled', 'Child fever'),
(5, 6, '2026-12-09 10:30:00', 'Scheduled', 'Surgical consultation'),
(6, 4, '2026-12-09 12:00:00', 'Scheduled', 'General checkup');

INSERT INTO DIAGNOSIS (DiagnosisCode, Description)
VALUES
('D001', 'Hypertension'),
('D002', 'Diabetes Mellitus'),
('D003', 'Common Cold'),
('D004', 'Migraine'),
('D005', 'Pneumonia'),
('D006', 'Heart Disease'),
('D007', 'Fever'),
('D008', 'Asthma');

INSERT INTO ENCOUNTER
(PatientID, DoctorID, AppointmentID, EncounterDateTime, Notes)
VALUES
(1, 1, NULL, '2026-12-05 09:00:00', 'Patient reported chest pain.'),
(2, 1, NULL, '2026-12-05 10:00:00', 'Routine heart examination.'),
(3, 3, NULL, '2026-12-05 11:00:00', 'Patient reported severe headache.'),
(4, 5, NULL, '2026-12-06 09:30:00', 'Child reported fever.'),
(5, 6, NULL, '2026-12-06 10:30:00', 'Patient requires surgical evaluation.');

INSERT INTO ENCOUNTER_DIAGNOSIS
(EncounterID, DiagnosisID, Notes)
VALUES
(1, 6, 'Possible heart disease'),
(2, 1, 'High blood pressure detected'),
(3, 4, 'Migraine symptoms observed'),
(4, 7, 'High temperature'),
(5, 5, 'Possible respiratory infection');

INSERT INTO PRESCRIPTION (EncounterID, DateIssued, Instructions)
VALUES
(1, '2026-12-05', 'Take medication as prescribed.'),
(2, '2026-12-05', 'Monitor blood pressure regularly.'),
(3, '2026-12-05', 'Take medication when required.'),
(4, '2026-12-06', 'Complete the prescribed course.'),
(5, '2026-12-06', 'Follow doctor instructions.');

INSERT INTO MEDICATION (MedicationName, Strength, Form)
VALUES
('Paracetamol', '500mg', 'Tablet'),
('Amoxicillin', '500mg', 'Capsule'),
('Ibuprofen', '400mg', 'Tablet'),
('Metformin', '500mg', 'Tablet'),
('Cetirizine', '10mg', 'Tablet'),
('Salbutamol', '100mcg', 'Inhaler');

INSERT INTO PRESCRIPTION_ITEM
(PrescriptionID, MedicationID, Dosage, Frequency, Duration)
VALUES
(1, 1, '1 Tablet', 'Twice daily', '5 Days'),
(1, 3, '1 Tablet', 'Once daily', '3 Days'),
(2, 4, '1 Tablet', 'Twice daily', '30 Days'),
(3, 3, '1 Tablet', 'Twice daily', '5 Days'),
(4, 1, '1 Tablet', 'Three times daily', '3 Days'),
(5, 2, '1 Capsule', 'Twice daily', '7 Days');

INSERT INTO LAB_TEST (TestName, Description)
VALUES
('Complete Blood Count', 'Measures blood cells.'),
('Blood Glucose', 'Measures blood sugar level.'),
('Lipid Profile', 'Measures cholesterol levels.'),
('Urine Test', 'Examines urine composition.'),
('Liver Function Test', 'Evaluates liver health.'),
('Kidney Function Test', 'Evaluates kidney health.');

INSERT INTO LAB_ORDER (EncounterID, OrderDate, Status)
VALUES
(1, '2026-12-05', 'Ordered'),
(2, '2026-12-05', 'Completed'),
(3, '2026-12-05', 'In Progress'),
(4, '2026-12-06', 'Ordered'),
(5, '2026-12-06', 'Completed');

INSERT INTO LAB_ORDER_ITEM
(LabOrderID, LabTestID, Result, ResultDate)
VALUES
(1, 1, NULL, NULL),
(1, 3, NULL, NULL),
(2, 2, 'Blood glucose: 110 mg/dL', '2026-12-05'),
(3, 1, NULL, NULL),
(4, 2, NULL, NULL),
(5, 5, 'Liver function within normal limits', '2026-12-06');

INSERT INTO ADMISSION
(PatientID, BedID, AdmitDate, DischargeDate)
VALUES
(1, 2, '2026-12-05 12:00:00', NULL),
(2, 4, '2026-12-05 13:00:00', NULL),
(3, 7, '2026-12-04 10:00:00', '2026-12-06 11:00:00');

SELECT * FROM HOSPITAL;
SELECT * FROM DEPARTMENT;
SELECT * FROM STAFF;
SELECT * FROM PATIENT;
SELECT * FROM WARD;
SELECT * FROM BED;
SELECT * FROM APPOINTMENT;
SELECT * FROM DIAGNOSIS;
SELECT * FROM ENCOUNTER;
SELECT * FROM ENCOUNTER_DIAGNOSIS;
SELECT * FROM PRESCRIPTION;
SELECT * FROM MEDICATION;
SELECT * FROM PRESCRIPTION_ITEM;
SELECT * FROM LAB_TEST;
SELECT * FROM LAB_ORDER;
SELECT * FROM LAB_ORDER_ITEM;
SELECT * FROM ADMISSION;