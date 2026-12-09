USE [firm_erp];
GO

-- 1. Функция за изчисляване на прогнозен месечен разход по договор
CREATE OR ALTER FUNCTION dbo.fn_GetContractMonthlyFee
(
    @ContractId INT
)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @MonthlyFee DECIMAL(12,2) = 0;

    SELECT @MonthlyFee =
        CASE
            WHEN total_fee > 0 AND duration_months > 0
                THEN CAST(total_fee / duration_months AS DECIMAL(12,2))
            WHEN subscribers_count > 0 AND fee_per_subscriber > 0
                THEN CAST(subscribers_count * fee_per_subscriber AS DECIMAL(12,2))
            ELSE 0
        END
    FROM dbo.contracts
    WHERE id = @ContractId;

    RETURN ISNULL(@MonthlyFee, 0);
END;
GO

-- 2. Съхранена процедура за справка по договори и фактури
CREATE OR ALTER PROCEDURE dbo.sp_ContractsInvoicesSummary
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        c.id AS ContractId,
        c.contract_number AS ContractNumber,
        rh.name AS RightsHolderName,
        c.subscribers_count AS SubscribersCount,
        dbo.fn_GetContractMonthlyFee(c.id) AS EstimatedMonthlyFee,
        c.total_fee AS TotalFee,
        c.currency AS Currency,
        COUNT(i.id) AS InvoicesCount,
        ISNULL(SUM(i.amount), 0) AS TotalInvoicedAmount
    FROM dbo.contracts c
    LEFT JOIN dbo.rights_holders rh ON rh.id = c.rights_holder_id
    LEFT JOIN dbo.invoices i ON i.contract_id = c.id
    GROUP BY
        c.id, c.contract_number, rh.name,
        c.subscribers_count, c.total_fee, c.currency
    ORDER BY c.id;
END;
GO

-- 3. Тригер за одит лог при добавяне или промяна на статус на фактура
CREATE OR ALTER TRIGGER dbo.trg_Invoices_LogStatus
ON dbo.invoices
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.audit_logs (user_id, action_type, target_type, target_id, details, ip_address)
    SELECT
        i.uploaded_by,
        N'TRG_INVOICE_CREATED',
        N'invoice',
        i.id,
        N'Тригер: Създадена фактура №' + i.invoice_number + N' (' + CAST(i.amount AS NVARCHAR(30)) + N' ' + i.currency + N')',
        N'SQL_TRIGGER'
    FROM inserted i
    LEFT JOIN deleted d ON d.id = i.id
    WHERE d.id IS NULL;

    INSERT INTO dbo.audit_logs (user_id, action_type, target_type, target_id, details, ip_address)
    SELECT
        ISNULL(i.verified_by, i.uploaded_by),
        N'TRG_INVOICE_STATUS_CHANGED',
        N'invoice',
        i.id,
        N'Тригер: Статусът на фактура №' + i.invoice_number + N' е променен от "' + d.status + N'" на "' + i.status + N'"',
        N'SQL_TRIGGER'
    FROM inserted i
    JOIN deleted d ON d.id = i.id
    WHERE ISNULL(i.status, N'') <> ISNULL(d.status, N'');
END;
GO