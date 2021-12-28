create procedure stage.sp_create_Table_ASO_SummaryByDivision
(
	@intJobID int,
	@bitPrintSQLOnly bit = 0
)

AS

/******************************************************************
Purpose :	This Proc will create a table for ASO summary by division
			reports
Inputs  :   @intJobID - the job to create the table for
Returns :
Authors	:	Jeremy Gannaway		11/26/2012
History	:	Jeremy Gannaway		03/29/2012		QC# 175021
			-Added new columns
Notes	:		
*******************************************************************/

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @varSql			varchar(8000)

BEGIN TRY

SET @varSql =
'
IF  EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N''[dbo].[Job@intJobsID]'') AND type in (N''U''))
	DROP TABLE [dbo].[Job@intJobsID]

CREATE TABLE [dbo].[Job@intJobsID]
(
	[CLAIMANT_NAME] [nvarchar](42) NULL,
	[SSN] [nvarchar](20) NULL,
	[EEID] [nvarchar](20) NULL,   
	[CLAIM_NUMBER] [nvarchar](10) NULL,   
	[CURRENT_STATUS] [nvarchar](2) NULL,   
	[BENEFIT_TYPE] [nvarchar](3) NULL,   
	[POLICY_#] [nvarchar](8) NULL,   
	[DIVISION_#] [nvarchar](4) NULL,   
	[DISABILITY_DATE] [datetime] NULL,
	[CERTIFIED_THRU_DATE] [datetime] NULL,   
	[PAYMENT_DATE] [datetime] NULL,   
	[PAYMENT_TYPE] [nvarchar](3) NULL,   
	[CHECK_#] [int] NULL,   
	[PAYMENT_STATUS] [nvarchar](4) NULL,
	[EXPECTED_GROSS_BENEFIT] [numeric](38, 2) NULL,
	[NON_PAYABLE_START] [datetime] NULL,   
	[NON_PAYABLE_END] [datetime] NULL,   
	[PAYMENT_START_DATE] [datetime] NULL,   
	[PAYMENT_END_DATE] [datetime] NULL,   
	[GROSS_BENEFIT] [numeric](38, 2) NULL,   
	[LOCAL_WITHHOLDING] [numeric](38, 2) NULL,   
	[STATE_WITHHOLDING] [numeric](38, 2) NULL,   
	[FEDERAL_WITHHOLDING] [numeric](38, 2) NULL,   
	[SS_TAX] [numeric](38, 2) NULL,   
	[MEDICARE_TAX] [numeric](38, 2) NULL,   
	[WC_OFFSET] [numeric](38, 2) NULL,   
	[SS_OFFSET] [numeric](38, 2) NULL,   
	[STATE_OFFSET] [numeric](38, 2) NULL,   
	[ALL_OTHER_OFFSETS] [numeric](38, 2) NULL,   
	[TOTAL_DEDUCTIONS] [numeric](38, 2) NULL,   
	[PAYMENT_AMOUNT] [numeric](38, 2) NULL,   
	[PAYEE] [nvarchar](8) NULL,   
	[ER_SS_TAX] [numeric](38, 2) NULL,
	[DIVISION_NAME] [nvarchar](61) NULL
) ON [PRIMARY]
'

SET @varSql = REPLACE(@varSql, '@intJobsID', CONVERT(varchar, @intJobID))

IF(@bitPrintSQLOnly = 1)
	PRINT (@varSql)
ELSE
	EXEC (@varSql)

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
