USE [firm_erp];
GO

-- 1. Примерни данни в firm_erp (само ако липсват)
IF NOT EXISTS (SELECT 1 FROM dbo.companies)
BEGIN
    INSERT INTO dbo.companies (name, eik, address) VALUES
    (N'Телесим 2006 ЕООД', N'175113696', N'гр. Бяла Слатина, ул. Г. С. Раковски 36'),
    (N'НетСтрийм Медия ООД', N'204558811', N'гр. Пловдив, бул. България 112');

    DECLARE @comp1 INT = (SELECT TOP 1 id FROM dbo.companies ORDER BY id);
    DECLARE @comp2 INT = (SELECT TOP 1 id FROM dbo.companies ORDER BY id DESC);

    INSERT INTO dbo.sites (company_id, name, location) VALUES
    (@comp1, N'Главен възел Бяла Слатина', N'гр. Бяла Слатина'),
    (@comp1, N'Мрежа Кнежа', N'гр. Кнежа'),
    (@comp2, N'Главен възел Пловдив', N'гр. Пловдив');
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.rights_holders)
BEGIN
    INSERT INTO dbo.rights_holders (name, eik, vat_number, contact_person, email) VALUES
    (N'DIVA MEDYA HIZMETLERI LTD', N'3010050526', N'TR3010050526', N'Gurkan Kinaci', N'info@divamedya.tr'),
    (N'Kanal1 Group s.r.o.', N'45299862', N'SK2022933660', N'Ing. Jozef Pipek', N'pipek@kanal1.sk'),
    (N'MEGA MAX MEDIA, s.r.o.', N'35938684', N'SK2022022145', N'Michael Moriarty', N'info@ducktv.tv'),
    (N'Motor Presse TV GmbH', N'201290284', N'DE815085157', N'Бойко Брайков', N'office@braykoffmedia.bg');
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.programs)
BEGIN
    DECLARE @rh1 INT = (SELECT TOP 1 id FROM dbo.rights_holders ORDER BY id);
    DECLARE @rh2 INT = (SELECT id FROM dbo.rights_holders WHERE name LIKE N'Kanal1%');
    DECLARE @rh3 INT = (SELECT id FROM dbo.rights_holders WHERE name LIKE N'MEGA MAX%');
    DECLARE @rh4 INT = (SELECT id FROM dbo.rights_holders WHERE name LIKE N'Motor Presse%');

    INSERT INTO dbo.programs (rights_holder_id, name, variant, is_purchased) VALUES
    (@rh1, N'Show Turk', N'Basic', 1),
    (ISNULL(@rh2, @rh1), N'EXTASY 4K', N'4K UHD', 1),
    (ISNULL(@rh3, @rh1), N'ducktv HD', N'HD', 1),
    (ISNULL(@rh4, @rh1), N'auto motor und sport', N'HD', 1);
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.contracts)
BEGIN
    DECLARE @h1 INT = (SELECT TOP 1 id FROM dbo.rights_holders ORDER BY id);
    INSERT INTO dbo.contracts (contract_number, rights_holder_id, signed_date, start_date, duration_months, auto_renewal, subscribers_count, total_fee, currency)
    VALUES
    (N'DIVA-2027-01', @h1, '2026-11-23', '2027-01-01', 36, 0, 850, 7200.00, N'EUR'),
    (N'K1-EXTASY-2027', @h1, '2026-12-01', '2026-12-01', 36, 1, 420, 2700.00, N'EUR'),
    (N'MEGAMAX-DUCKTV-2027', @h1, '2026-11-18', '2027-01-01', 48, 1, 950, 2400.00, N'EUR'),
    (N'AMS-2027-01', @h1, '2027-01-01', '2027-01-01', 36, 1, 1100, 12600.00, N'EUR');
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.invoices)
BEGIN
    DECLARE @u1 INT = (SELECT TOP 1 id FROM dbo.users ORDER BY id);
    DECLARE @c1 INT = (SELECT TOP 1 id FROM dbo.contracts ORDER BY id);
    DECLARE @c2 INT = (SELECT TOP 1 id FROM dbo.contracts ORDER BY id DESC);
    DECLARE @r1 INT = (SELECT TOP 1 id FROM dbo.rights_holders ORDER BY id);

    INSERT INTO dbo.invoices (invoice_number, company_name, rights_holder_id, contract_id, issue_date, due_date, amount, currency, status, file_path, payment_status, uploaded_by)
    VALUES
    (N'INV-2027-001', N'DIVA MEDYA HIZMETLERI LTD', @r1, @c1, '2027-01-05', '2027-01-20', 600.00, N'EUR', N'Платена (потвърдена)', N'inv_001.pdf', N'Потвърдено', @u1),
    (N'INV-2027-002', N'Kanal1 Group s.r.o.', @r1, @c1, '2027-01-15', '2027-01-30', 225.00, N'EUR', N'Платена (потвърдена)', N'inv_002.pdf', N'Потвърдено', @u1),
    (N'INV-2027-003', N'Motor Presse TV GmbH', @r1, @c2, '2027-02-01', '2027-02-11', 350.00, N'EUR', N'Чака потвърждение', N'inv_003.pdf', N'Чака потвърждение', @u1),
    (N'INV-2027-004', N'MEGA MAX MEDIA, s.r.o.', @r1, @c2, '2027-02-05', '2027-02-20', 150.00, N'EUR', N'Неплатена', N'inv_004.pdf', N'Няма', @u1);
END
GO

-- 2. Създаване на Data Warehouse (firm_erp_dw): 6 измерения + 3 таблици факти
IF DB_ID(N'firm_erp_dw') IS NULL
    CREATE DATABASE [firm_erp_dw];
GO

USE [firm_erp_dw];
GO

IF OBJECT_ID(N'dbo.DimDate', N'U') IS NULL
CREATE TABLE dbo.DimDate (DateKey INT PRIMARY KEY, FullDate DATE NOT NULL, CalendarYear INT NOT NULL, MonthNumber INT NOT NULL, MonthName NVARCHAR(20) NOT NULL);

IF OBJECT_ID(N'dbo.DimRightsHolder', N'U') IS NULL
CREATE TABLE dbo.DimRightsHolder (RightsHolderKey INT IDENTITY(1,1) PRIMARY KEY, SourceId INT NOT NULL, RightsHolderName NVARCHAR(150) NOT NULL);

IF OBJECT_ID(N'dbo.DimProgram', N'U') IS NULL
CREATE TABLE dbo.DimProgram (ProgramKey INT IDENTITY(1,1) PRIMARY KEY, SourceId INT NOT NULL, ProgramName NVARCHAR(150) NOT NULL, Variant NVARCHAR(100) NULL);

IF OBJECT_ID(N'dbo.DimSite', N'U') IS NULL
CREATE TABLE dbo.DimSite (SiteKey INT IDENTITY(1,1) PRIMARY KEY, SourceId INT NOT NULL, SiteName NVARCHAR(150) NOT NULL, Location NVARCHAR(150) NULL);

IF OBJECT_ID(N'dbo.DimContract', N'U') IS NULL
CREATE TABLE dbo.DimContract (ContractKey INT IDENTITY(1,1) PRIMARY KEY, SourceId INT NOT NULL, ContractNumber NVARCHAR(100) NOT NULL, Currency NVARCHAR(10) NOT NULL);

IF OBJECT_ID(N'dbo.DimUser', N'U') IS NULL
CREATE TABLE dbo.DimUser (UserKey INT IDENTITY(1,1) PRIMARY KEY, SourceId INT NOT NULL, Username NVARCHAR(50) NOT NULL, FullName NVARCHAR(100) NOT NULL);

IF OBJECT_ID(N'dbo.FactInvoicePayments', N'U') IS NULL
CREATE TABLE dbo.FactInvoicePayments (
    InvoiceFactKey INT IDENTITY(1,1) PRIMARY KEY,
    DateKey INT NOT NULL REFERENCES dbo.DimDate(DateKey),
    RightsHolderKey INT NULL REFERENCES dbo.DimRightsHolder(RightsHolderKey),
    ContractKey INT NULL REFERENCES dbo.DimContract(ContractKey),
    UserKey INT NULL REFERENCES dbo.DimUser(UserKey),
    InvoiceStatus NVARCHAR(40) NOT NULL,
    InvoiceAmount DECIMAL(12,2) NOT NULL
);

IF OBJECT_ID(N'dbo.FactContractDistribution', N'U') IS NULL
CREATE TABLE dbo.FactContractDistribution (
    DistributionFactKey INT IDENTITY(1,1) PRIMARY KEY,
    DateKey INT NOT NULL REFERENCES dbo.DimDate(DateKey),
    ContractKey INT NOT NULL REFERENCES dbo.DimContract(ContractKey),
    RightsHolderKey INT NOT NULL REFERENCES dbo.DimRightsHolder(RightsHolderKey),
    ProgramKey INT NULL REFERENCES dbo.DimProgram(ProgramKey),
    SiteKey INT NULL REFERENCES dbo.DimSite(SiteKey),
    SubscribersCount INT NOT NULL,
    TotalContractFee DECIMAL(12,2) NOT NULL
);

IF OBJECT_ID(N'dbo.FactSystemAuditActivity', N'U') IS NULL
CREATE TABLE dbo.FactSystemAuditActivity (
    AuditFactKey INT IDENTITY(1,1) PRIMARY KEY,
    DateKey INT NOT NULL REFERENCES dbo.DimDate(DateKey),
    UserKey INT NULL REFERENCES dbo.DimUser(UserKey),
    ActionType NVARCHAR(50) NOT NULL,
    ActionsCount INT NOT NULL
);
GO

-- Зареждане на измеренията и фактите от firm_erp
INSERT INTO dbo.DimDate (DateKey, FullDate, CalendarYear, MonthNumber, MonthName)
SELECT DISTINCT YEAR(issue_date)*10000 + MONTH(issue_date)*100 + DAY(issue_date), issue_date, YEAR(issue_date), MONTH(issue_date), DATENAME(MONTH, issue_date)
FROM firm_erp.dbo.invoices i
WHERE NOT EXISTS (SELECT 1 FROM dbo.DimDate d WHERE d.FullDate = i.issue_date);

INSERT INTO dbo.DimDate (DateKey, FullDate, CalendarYear, MonthNumber, MonthName)
SELECT DISTINCT YEAR(start_date)*10000 + MONTH(start_date)*100 + DAY(start_date), start_date, YEAR(start_date), MONTH(start_date), DATENAME(MONTH, start_date)
FROM firm_erp.dbo.contracts c
WHERE NOT EXISTS (SELECT 1 FROM dbo.DimDate d WHERE d.FullDate = c.start_date);

INSERT INTO dbo.DimRightsHolder (SourceId, RightsHolderName)
SELECT id, name FROM firm_erp.dbo.rights_holders rh WHERE NOT EXISTS (SELECT 1 FROM dbo.DimRightsHolder d WHERE d.SourceId = rh.id);

INSERT INTO dbo.DimProgram (SourceId, ProgramName, Variant)
SELECT id, name, variant FROM firm_erp.dbo.programs p WHERE NOT EXISTS (SELECT 1 FROM dbo.DimProgram d WHERE d.SourceId = p.id);

INSERT INTO dbo.DimSite (SourceId, SiteName, Location)
SELECT id, name, location FROM firm_erp.dbo.sites s WHERE NOT EXISTS (SELECT 1 FROM dbo.DimSite d WHERE d.SourceId = s.id);

INSERT INTO dbo.DimContract (SourceId, ContractNumber, Currency)
SELECT id, contract_number, currency FROM firm_erp.dbo.contracts c WHERE NOT EXISTS (SELECT 1 FROM dbo.DimContract d WHERE d.SourceId = c.id);

INSERT INTO dbo.DimUser (SourceId, Username, FullName)
SELECT id, username, full_name FROM firm_erp.dbo.users u WHERE NOT EXISTS (SELECT 1 FROM dbo.DimUser d WHERE d.SourceId = u.id);

TRUNCATE TABLE dbo.FactInvoicePayments;
INSERT INTO dbo.FactInvoicePayments (DateKey, RightsHolderKey, ContractKey, UserKey, InvoiceStatus, InvoiceAmount)
SELECT YEAR(i.issue_date)*10000 + MONTH(i.issue_date)*100 + DAY(i.issue_date),
       rh.RightsHolderKey, dc.ContractKey, du.UserKey, i.status, i.amount
FROM firm_erp.dbo.invoices i
LEFT JOIN dbo.DimRightsHolder rh ON rh.SourceId = i.rights_holder_id
LEFT JOIN dbo.DimContract dc ON dc.SourceId = i.contract_id
LEFT JOIN dbo.DimUser du ON du.SourceId = i.uploaded_by;

TRUNCATE TABLE dbo.FactContractDistribution;
INSERT INTO dbo.FactContractDistribution (DateKey, ContractKey, RightsHolderKey, ProgramKey, SiteKey, SubscribersCount, TotalContractFee)
SELECT YEAR(c.start_date)*10000 + MONTH(c.start_date)*100 + DAY(c.start_date),
       dc.ContractKey, rh.RightsHolderKey, dp.ProgramKey, ds.SiteKey, c.subscribers_count, c.total_fee
FROM firm_erp.dbo.contracts c
JOIN dbo.DimContract dc ON dc.SourceId = c.id
JOIN dbo.DimRightsHolder rh ON rh.SourceId = c.rights_holder_id
OUTER APPLY (SELECT TOP 1 ProgramKey FROM dbo.DimProgram) dp
OUTER APPLY (SELECT TOP 1 SiteKey FROM dbo.DimSite) ds;

TRUNCATE TABLE dbo.FactSystemAuditActivity;
INSERT INTO dbo.FactSystemAuditActivity (DateKey, UserKey, ActionType, ActionsCount)
SELECT YEAR(CAST(l.created_at AS DATE))*10000 + MONTH(CAST(l.created_at AS DATE))*100 + DAY(CAST(l.created_at AS DATE)),
       du.UserKey, l.action_type, COUNT(*)
FROM firm_erp.dbo.audit_logs l
LEFT JOIN dbo.DimUser du ON du.SourceId = l.user_id
GROUP BY YEAR(CAST(l.created_at AS DATE))*10000 + MONTH(CAST(l.created_at AS DATE))*100 + DAY(CAST(l.created_at AS DATE)), du.UserKey, l.action_type;
GO