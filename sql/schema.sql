CREATE DATABASE PerformanceGarageDB;
GO
USE PerformanceGarageDB;
GO

-- ==========================================
-- MEMBER 1: Accounts & Project Core (5 tables)
-- ==========================================

CREATE TABLE USER_ACCOUNT (
    UserID INT IDENTITY(1,1) PRIMARY KEY,
    Username NVARCHAR(50) NOT NULL UNIQUE,
    PasswordHash NVARCHAR(255) NOT NULL,
    Email NVARCHAR(120) NOT NULL UNIQUE,
    FullName NVARCHAR(100) NOT NULL,
    Phone NVARCHAR(30),
    Address NVARCHAR(255),
    Role NVARCHAR(30) NOT NULL CHECK (Role IN ('Customer', 'Mechanic', 'Engineer', 'Manager', 'Admin')),
    IsActive BIT NOT NULL DEFAULT 1,
    CreatedAt DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);

CREATE TABLE STAFF_PROFILE (
    UserID INT PRIMARY KEY,
    Specialty NVARCHAR(100) NOT NULL,
    SkillLevel NVARCHAR(50) NOT NULL,
    HourlyRate DECIMAL(10,2) NOT NULL CHECK (HourlyRate >= 0),
    HireDate DATE NOT NULL,
    CONSTRAINT FK_StaffProfile_User FOREIGN KEY (UserID) REFERENCES USER_ACCOUNT(UserID) ON DELETE CASCADE
);

CREATE TABLE CUSTOMER_CAR (
    CarID INT IDENTITY(1,1) PRIMARY KEY,
    OwnerID INT NOT NULL,
    Brand NVARCHAR(60) NOT NULL,
    Model NVARCHAR(60) NOT NULL,
    Year INT NOT NULL CHECK (Year >= 1900),
    LicensePlate NVARCHAR(30) NOT NULL UNIQUE,
    VIN NVARCHAR(50) NOT NULL UNIQUE,
    FuelType NVARCHAR(30) NOT NULL,
    Color NVARCHAR(30),
    CONSTRAINT FK_CustomerCar_Owner FOREIGN KEY (OwnerID) REFERENCES USER_ACCOUNT(UserID)
);

CREATE TABLE UPGRADE_PROJECT (
    ProjectID INT IDENTITY(1,1) PRIMARY KEY,
    CarID INT NOT NULL,
    ManagerID INT NOT NULL,
    Title NVARCHAR(120) NOT NULL,
    GoalDescription NVARCHAR(MAX),
    RequestDate DATE NOT NULL DEFAULT CAST(SYSDATETIME() AS DATE),
    StartDate DATE,
    TargetCompletionDate DATE,
    ActualCompletionDate DATE,
    Status NVARCHAR(30) NOT NULL DEFAULT 'Requested',
    TotalEstimate DECIMAL(12,2) DEFAULT 0,
    FinalCheckResult NVARCHAR(50),
    FinalCheckDate DATE,
    FinalCheckNotes NVARCHAR(MAX),
    CONSTRAINT FK_Project_Car FOREIGN KEY (CarID) REFERENCES CUSTOMER_CAR(CarID),
    CONSTRAINT FK_Project_Manager FOREIGN KEY (ManagerID) REFERENCES USER_ACCOUNT(UserID)
);

CREATE TABLE PROJECT_STAGE (
    StageID INT IDENTITY(1,1) PRIMARY KEY,
    ProjectID INT NOT NULL,
    StageNumber INT NOT NULL,
    StageName NVARCHAR(100) NOT NULL,
    Description NVARCHAR(MAX),
    EstimatedCost DECIMAL(12,2) DEFAULT 0,
    QuoteStatus NVARCHAR(30) NOT NULL DEFAULT 'Pending',
    QuoteDecisionDate DATE,
    Status NVARCHAR(30) NOT NULL DEFAULT 'Pending',
    StartDate DATE,
    EndDate DATE,
    AssignedMechanicID INT NULL,
    AssignedEngineerID INT NULL,
    CONSTRAINT UQ_Project_StageNumber UNIQUE (ProjectID, StageNumber),
    CONSTRAINT FK_Stage_Project FOREIGN KEY (ProjectID) REFERENCES UPGRADE_PROJECT(ProjectID) ON DELETE CASCADE,
    CONSTRAINT FK_Stage_Mechanic FOREIGN KEY (AssignedMechanicID) REFERENCES USER_ACCOUNT(UserID),
    CONSTRAINT FK_Stage_Engineer FOREIGN KEY (AssignedEngineerID) REFERENCES USER_ACCOUNT(UserID)
);

-- ==========================================
-- MEMBER 2: Parts Catalog & Procurement (6 tables)
-- ==========================================

CREATE TABLE PART_SUPPLIER (
    SupplierID INT IDENTITY(1,1) PRIMARY KEY,
    SupplierName NVARCHAR(120) NOT NULL,
    ContactPerson NVARCHAR(100),
    Phone NVARCHAR(30),
    Email NVARCHAR(120),
    Address NVARCHAR(255),
    LeadTimeDays INT DEFAULT 0 CHECK (LeadTimeDays >= 0)
);

CREATE TABLE CAR_PART (
    PartID INT IDENTITY(1,1) PRIMARY KEY,
    SupplierID INT NOT NULL,
    PartName NVARCHAR(120) NOT NULL,
    PartNumber NVARCHAR(60) NOT NULL UNIQUE,
    Brand NVARCHAR(60),
    PartType NVARCHAR(30) NOT NULL CHECK (PartType IN ('Engine', 'Electric Hybrid', 'Suspension Body')),
    Description NVARCHAR(MAX),
    StockQuantity INT NOT NULL DEFAULT 0 CHECK (StockQuantity >= 0),
    ReorderLevel INT NOT NULL DEFAULT 5 CHECK (ReorderLevel >= 0),
    UnitCost DECIMAL(12,2) NOT NULL CHECK (UnitCost >= 0),
    IsCustom BIT NOT NULL DEFAULT 0,
    CustomSpec NVARCHAR(MAX),
    CONSTRAINT FK_CarPart_Supplier FOREIGN KEY (SupplierID) REFERENCES PART_SUPPLIER(SupplierID)
);

CREATE TABLE ENGINE_PART (
    PartID INT PRIMARY KEY,
    PartCategory NVARCHAR(60),
    CompatibleEngine NVARCHAR(100),
    HorsepowerBoostRating INT DEFAULT 0,
    FuelTypeCompatibility NVARCHAR(60),
    CONSTRAINT FK_EnginePart_CarPart FOREIGN KEY (PartID) REFERENCES CAR_PART(PartID) ON DELETE CASCADE
);

CREATE TABLE ELECTRIC_HYBRID_PART (
    PartID INT PRIMARY KEY,
    ComponentType NVARCHAR(60),
    VoltageCapacity DECIMAL(8,2),
    BatteryKWh DECIMAL(8,2),
    RangeGainKm INT DEFAULT 0,
    CONSTRAINT FK_ElectricPart_CarPart FOREIGN KEY (PartID) REFERENCES CAR_PART(PartID) ON DELETE CASCADE
);

CREATE TABLE SUSPENSION_BODY_PART (
    PartID INT PRIMARY KEY,
    ComponentType NVARCHAR(60),
    LoadRatingKg DECIMAL(8,2),
    WeightKg DECIMAL(8,2),
    MaterialType NVARCHAR(60),
    CONSTRAINT FK_SuspensionPart_CarPart FOREIGN KEY (PartID) REFERENCES CAR_PART(PartID) ON DELETE CASCADE
);

CREATE TABLE PART_ORDER (
    OrderID INT IDENTITY(1,1) PRIMARY KEY,
    SupplierID INT NOT NULL,
    PartID INT NOT NULL,
    OrderDate DATE NOT NULL DEFAULT CAST(SYSDATETIME() AS DATE),
    Quantity INT NOT NULL CHECK (Quantity > 0),
    UnitCost DECIMAL(12,2) NOT NULL CHECK (UnitCost >= 0),
    OrderStatus NVARCHAR(30) NOT NULL DEFAULT 'Ordered',
    CONSTRAINT FK_PartOrder_Supplier FOREIGN KEY (SupplierID) REFERENCES PART_SUPPLIER(SupplierID),
    CONSTRAINT FK_PartOrder_Part FOREIGN KEY (PartID) REFERENCES CAR_PART(PartID)
);

-- ==========================================
-- MEMBER 3: Installation, Billing, Testing & Defects (6 tables)
-- ==========================================

CREATE TABLE INSTALLED_PART (
    InstallID INT IDENTITY(1,1) PRIMARY KEY,
    StageID INT NOT NULL,
    PartID INT NOT NULL,
    QuantityUsed INT NOT NULL CHECK (QuantityUsed > 0),
    HoursSpent DECIMAL(6,2) NOT NULL DEFAULT 0 CHECK (HoursSpent >= 0),
    InstallationDate DATE NOT NULL DEFAULT CAST(SYSDATETIME() AS DATE),
    UnitPriceAtInstall DECIMAL(12,2) NOT NULL CHECK (UnitPriceAtInstall >= 0),
    CONSTRAINT UQ_Stage_Part UNIQUE (StageID, PartID),
    CONSTRAINT FK_InstalledPart_Stage FOREIGN KEY (StageID) REFERENCES PROJECT_STAGE(StageID),
    CONSTRAINT FK_InstalledPart_Part FOREIGN KEY (PartID) REFERENCES CAR_PART(PartID)
);

CREATE TABLE STAGE_INVOICE (
    InvoiceID INT IDENTITY(1,1) PRIMARY KEY,
    StageID INT NOT NULL,
    IssueDate DATE NOT NULL DEFAULT CAST(SYSDATETIME() AS DATE),
    DueDate DATE NOT NULL,
    Subtotal DECIMAL(12,2) NOT NULL DEFAULT 0,
    TaxAmount DECIMAL(12,2) NOT NULL DEFAULT 0,
    TotalAmount DECIMAL(12,2) NOT NULL DEFAULT 0,
    PaymentStatus NVARCHAR(30) NOT NULL DEFAULT 'Unpaid',
    PaidDate DATE NULL,
    PaymentMethod NVARCHAR(40) NULL,
    TransactionRef NVARCHAR(100) NULL,
    CONSTRAINT FK_Invoice_Stage FOREIGN KEY (StageID) REFERENCES PROJECT_STAGE(StageID)
);

CREATE TABLE SPEED_TEST_RUN (
    TestID INT IDENTITY(1,1) PRIMARY KEY,
    ProjectID INT NOT NULL,
    EngineerID INT NOT NULL,
    TestType NVARCHAR(30) NOT NULL,
    TestDate DATE NOT NULL DEFAULT CAST(SYSDATETIME() AS DATE),
    Horsepower INT,
    TopSpeedKmh DECIMAL(6,2),
    TorqueNm INT,
    SafetyCheckPassed BIT NOT NULL DEFAULT 0,
    Notes NVARCHAR(MAX),
    CONSTRAINT FK_SpeedTest_Project FOREIGN KEY (ProjectID) REFERENCES UPGRADE_PROJECT(ProjectID),
    CONSTRAINT FK_SpeedTest_Engineer FOREIGN KEY (EngineerID) REFERENCES USER_ACCOUNT(UserID)
);

CREATE TABLE SOFTWARE_TUNE_FILE (
    TuneID INT IDENTITY(1,1) PRIMARY KEY,
    ProjectID INT NOT NULL,
    EngineerID INT NOT NULL,
    ProfileName NVARCHAR(100) NOT NULL,
    VersionNumber NVARCHAR(30) NOT NULL,
    FileBlobURL NVARCHAR(500) NOT NULL,
    Description NVARCHAR(MAX),
    UploadDate DATE NOT NULL DEFAULT CAST(SYSDATETIME() AS DATE),
    IsActive BIT NOT NULL DEFAULT 1,
    Notes NVARCHAR(MAX),
    CONSTRAINT FK_TuneFile_Project FOREIGN KEY (ProjectID) REFERENCES UPGRADE_PROJECT(ProjectID),
    CONSTRAINT FK_TuneFile_Engineer FOREIGN KEY (EngineerID) REFERENCES USER_ACCOUNT(UserID)
);

CREATE TABLE DEFECT_REPORT (
    ReportID INT IDENTITY(1,1) PRIMARY KEY,
    ReporterID INT NOT NULL,
    ProjectID INT NOT NULL,
    InstallID INT NULL,
    ReportDate DATE NOT NULL DEFAULT CAST(SYSDATETIME() AS DATE),
    IssueType NVARCHAR(60) NOT NULL,
    Description NVARCHAR(MAX) NOT NULL,
    Status NVARCHAR(30) NOT NULL DEFAULT 'Open',
    ResolvedDate DATE NULL,
    ResolutionNotes NVARCHAR(MAX) NULL,
    CONSTRAINT FK_Defect_Reporter FOREIGN KEY (ReporterID) REFERENCES USER_ACCOUNT(UserID),
    CONSTRAINT FK_Defect_Project FOREIGN KEY (ProjectID) REFERENCES UPGRADE_PROJECT(ProjectID),
    CONSTRAINT FK_Defect_InstalledPart FOREIGN KEY (InstallID) REFERENCES INSTALLED_PART(InstallID)
);

CREATE TABLE DEFECT_STATUS_HISTORY (
    HistoryID INT IDENTITY(1,1) PRIMARY KEY,
    ReportID INT NOT NULL,
    ChangedBy INT NOT NULL,
    OldStatus NVARCHAR(30) NULL,
    NewStatus NVARCHAR(30) NOT NULL,
    ChangedAt DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    Note NVARCHAR(MAX),
    CONSTRAINT FK_History_Defect FOREIGN KEY (ReportID) REFERENCES DEFECT_REPORT(ReportID) ON DELETE CASCADE,
    CONSTRAINT FK_History_User FOREIGN KEY (ChangedBy) REFERENCES USER_ACCOUNT(UserID)
);
GO

-- ==========================================
-- INTEGRITY TRIGGERS (Section 7 of Final Report)
-- ==========================================

CREATE TRIGGER TRG_StaffProfile_NonCustomer
ON STAFF_PROFILE
AFTER INSERT, UPDATE
AS
BEGIN
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN USER_ACCOUNT u ON i.UserID = u.UserID
        WHERE u.Role = 'Customer'
    )
    BEGIN
        RAISERROR ('STAFF_PROFILE cannot be assigned to a Customer role.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

CREATE TRIGGER TRG_DefectReport_MatchingProject
ON DEFECT_REPORT
AFTER INSERT, UPDATE
AS
BEGIN
    IF EXISTS (
        SELECT 1 FROM inserted i
        JOIN INSTALLED_PART ip ON i.InstallID = ip.InstallID
        JOIN PROJECT_STAGE ps ON ip.StageID = ps.StageID
        WHERE i.InstallID IS NOT NULL AND ps.ProjectID <> i.ProjectID
    )
    BEGIN
        RAISERROR ('Installed part does not belong to the reported ProjectID.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO