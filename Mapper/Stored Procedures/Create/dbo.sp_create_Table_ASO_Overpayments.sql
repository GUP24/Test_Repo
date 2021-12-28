create procedure stage.sp_create_Table_ASO_Overpayments
(
	@intJobID int,
	@bitPrintSQLOnly bit = 0
)

AS

/******************************************************************
Purpose :	This Proc will create a table for ASO overpayment reports
Inputs  :   @intJobID - the job to create the table for
Returns :
Authors	:	Jeremy Gannaway		11/26/2012
History	:	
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
	[PREVIOUS_OVERPAYMENT_BALANCE] [numeric](38, 2) NULL,
	[CURRENT_RECOVERY_AMOUNT] [numeric](38, 2) NULL,
	[CURRENT_REPAYMENT_AMOUNT] [numeric](38, 2) NULL,
	[CURRENT_OVERPAYMENT_BALANCE] [numeric](38, 2) NULL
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
