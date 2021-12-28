CREATE PROCEDURE stage.sp_get_ASO_Report_Custom_Prime_Therapeutics
(
	@intJobID int,        
	@intClientID int
)  
  
AS  

SET FMTONLY OFF;
--SET NOCOUNT ON;
  
/******************************************************************  
Purpose :	This Proc will get the data to be written to the file

Inputs  :   			  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		01/04/2013  
  
History	:	Jeremy Gannaway		07/27/2013		QC# 170991
			-Added new fields
 			
Notes:  

DECLARE @intJobID			int
DECLARE @intClientID		int

EXEC sp_get_ASO_Report_Custom_Prime_Therapeutics @intJobID, @intClientID
  
*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)
DECLARE @vcTableName		varchar(25)
DECLARE @vcSql				varchar(max)

DECLARE @ClientName			varchar(255)
DECLARE @Policy				varchar(25)
DECLARE @BeginDate			datetime
DECLARE @EndDate			datetime
DECLARE @vcBeginDate		varchar(10)
DECLARE @vcEndDate			varchar(10)
DECLARE @vcRunDate			varchar(10)
DECLARE @vcPayGroup			varchar(255)
DECLARE @vcShowFullSSN		varchar(255)
DECLARE @vcHideSSN			varchar(255)

SET @varSPName = 'sp_get_ASO_Report_Custom_Prime_Therapeutics'

/******************************************************************
  Get JobRunLogID
*******************************************************************/
SET @varLogMsg = 'Get JobRunLogID'   

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/******************************************************************
  Get PayGroup if Defined
*******************************************************************/
SET @varLogMsg = 'Get PayGroup if Defined'   

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'PayGroup',
							@vcRegValue OUTPUT
							
SET		@vcPayGroup	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 
 
/******************************************************************
  Get ShowFullSSN if Defined
*******************************************************************/
SET @varLogMsg = 'Get ShowFullSSN if Defined'   

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'ShowFullSSN',
							@vcRegValue OUTPUT
							
SET		@vcShowFullSSN	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/******************************************************************
  Get HideSSN if Defined
*******************************************************************/
SET @varLogMsg = 'Get HideSSN if Defined'   

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'HideSSN',
							@vcRegValue OUTPUT
							
SET		@vcHideSSN	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/******************************************************************  
  Get Report Parameters  
*******************************************************************/   
SET @varLogMsg = 'Get Report Parameters'   
  
EXEC sp_get_ASO_Report_Parameters	@intJobID,
									@intClientID,   
									@ClientName output,
									@Policy output,
									@BeginDate output,
									@EndDate output

SET @vcBeginDate = CONVERT(varchar, @BeginDate, 101)							
SET @vcEndDate = CONVERT(varchar, @EndDate, 101)
SET @vcTableName = 'Job' + CONVERT(varchar, @intJobID)
SET @vcRunDate = CONVERT(varchar, Getdate(), 101)
							
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
  Create dSql and Execute
*******************************************************************/   
SET @varLogMsg = 'Create dSql and Execute'  

SET @vcSql = 'SELECT	''Unum'' as C1, NULL as C2, NULL as C3, NULL as C4, NULL as C5, NULL as C6, 
		NULL as C7, NULL as C8, NULL as C9, NULL as C10, NULL as C11, NULL as C12, NULL as C13, 
		NULL as C14, NULL as C15, NULL as C16, NULL as C17, NULL as C18, NULL as C19, NULL as C20

UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
		NULL, NULL

UNION ALL

SELECT	''Payment Detail'', NULL, NULL, NULL, NULL, NULL, NULL, 
		''@ClientName'', NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

SELECT	''Review Period: @vcBeginDate - @vcEndDate'', NULL,
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, ''Policy: @Policy'', NULL, NULL, NULL, 
		NULL, NULL, NULL
		
UNION ALL

SELECT	''It is imperative recipients of these reports recognize the sensitive nature of the claim detail they contain and handle them with the same discretion as other confidential human resource documents.'', 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, ''@vcPayGroup'', NULL, NULL, NULL, 
		NULL, NULL, NULL

UNION ALL

SELECT	''Special Note: The information shown on this report is for claim status purposes only. It should not be used for an analysis of claim experience since the payment information may not reflect a full month''''s benefit and may not reflect true claim liability due to payment adjustments, offsets, deductions and other factors.'', 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL

UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL

UNION ALL

--Headers
SELECT	''Claimant Name'',
		''@SSNHeader'',	
		''EEID'',
		''Claim Number'',
		''Current Status'',
		''Benefit Type'',
		''Policy #'',
		''Division #'',
		''Disability Date'',		
		''Payment Date'',		
		''Payment Status'',		
		''Non-Payable Start'',
		''Non-Payable End'',
		''Payment Start Date'',
		''Payment End Date'',
		''Gross Weekly Benefit'',
		''Gross Benefits For Payment Period'',
		''Deductions'',
		''Current Recovery Amount'',		
		''Payment Amount''

UNION ALL

SELECT	CLAIMANT_NAME, 
		@SSN, 
		LTRIM(RTRIM(CONVERT(varchar, EEID))), 
		CLAIM_NUMBER, 
		CASE CURRENT_STATUS WHEN ''OP'' THEN ''Open'' WHEN ''CL'' THEN ''Closed'' END, 
		CASE BENEFIT_TYPE WHEN ''SIS'' THEN ''SI-STD'' WHEN ''SIL'' THEN ''SI-LTD'' ELSE BENEFIT_TYPE END, 
		POLICY_#, 
		DIVISION_#, 
		CONVERT(varchar, DISABILITY_DATE, 101), 
		CONVERT(varchar, PAYMENT_DATE, 101), 		
		CASE PAYMENT_STATUS
			WHEN ''SCOM'' THEN ''STOP''
			WHEN ''RCOM'' THEN ''REVERSAL''
			WHEN ''FCOM'' THEN ''REPAYMENT''
			ELSE PAYMENT_STATUS END,		
		CONVERT(varchar, NON_PAYABLE_START, 101), 
		CONVERT(varchar, NON_PAYABLE_END, 101), 
		CONVERT(varchar, PAYMENT_START_DATE, 101), 
		CONVERT(varchar, PAYMENT_END_DATE, 101), 
		ISNULL(CONVERT(varchar, EXPECTED_GROSS_BENEFIT), ''0.00''),
		ISNULL(CONVERT(varchar, GROSS_BENEFIT), ''0.00''),
		ISNULL(CONVERT(varchar, TOTAL_DEDUCTIONS), ''0.00''),
		ISNULL(CONVERT(varchar, CURRENT_RECOVERY_AMOUNT), ''0.00''),
		ISNULL(CONVERT(varchar, PAYMENT_AMOUNT), ''0.00'')		
		
FROM @vcTableName

UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
		NULL, NULL

UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
		NULL, NULL, NULL, NULL, NULL, NULL,
		ISNULL(CONVERT(varchar, SUMS.SUM_EXPECTED_GROSS_BENEFIT), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_GROSS_BENEFIT), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_TOTAL_DEDUCTIONS), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_CURRENT_RECOVERY_AMOUNT), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_PAYMENT_AMOUNT), ''0.00'')

FROM 
(SELECT SUM(EXPECTED_GROSS_BENEFIT) AS SUM_EXPECTED_GROSS_BENEFIT,
		SUM(GROSS_BENEFIT) AS SUM_GROSS_BENEFIT,
		SUM(TOTAL_DEDUCTIONS) AS SUM_TOTAL_DEDUCTIONS,
		SUM(CURRENT_RECOVERY_AMOUNT) AS SUM_CURRENT_RECOVERY_AMOUNT, 
		SUM(PAYMENT_AMOUNT) AS SUM_PAYMENT_AMOUNT
		
FROM @vcTableName) SUMS

UNION ALL

SELECT	''Date Run: @vcRunDate'' , NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

SELECT	''Data as Of: @vcRunDate'', NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL
UNION ALL

SELECT	'' '', NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL
'

SET @vcSql = REPLACE(@vcSql, '@vcTableName', @vcTableName)
SET @vcSql = REPLACE(@vcSql, '@vcBeginDate', @vcBeginDate)
SET @vcSql = REPLACE(@vcSql, '@vcEndDate', @vcEndDate)
SET @vcSql = REPLACE(@vcSql, '@ClientName', @ClientName)
SET @vcSql = REPLACE(@vcSql, '@Policy', @Policy)
SET @vcSql = REPLACE(@vcSql, '@vcRunDate', @vcRunDate)

IF (@vcPayGroup IS NOT NULL)
	SET @vcSql = REPLACE(@vcSql, '@vcPayGroup', 'Pay Group: ' + LTRIM(RTRIM(REPLACE(@vcPayGroup, '''',''))))
ELSE
	SET @vcSql = REPLACE(@vcSql, '''@vcPayGroup''', 'NULL')

IF (@vcHideSSN = '1')
BEGIN
	SET @vcSql = REPLACE(@vcSql, '@SSNHeader', ' ')
	SET @vcSql = REPLACE(@vcSql, '@SSN', 'NULL')
END
ELSE IF (@vcShowFullSSN = '1')
BEGIN
	SET @vcSql = REPLACE(@vcSql, '@SSNHeader', 'SSN')
	SET @vcSQL = REPLACE(@vcSql, '@SSN', 'LTRIM(RTRIM(SSN))')
END
ELSE
BEGIN
	SET @vcSql = REPLACE(@vcSql, '@SSNHeader', 'SSN')
	SET @vcSQL = REPLACE(@vcSql, '@SSN', 'RIGHT(LTRIM(RTRIM(SSN)), 4)')
END

EXEC (@vcSql)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

RETURN  
  
ERRORHANDLER:  
 	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN
	


go
dba.stagetodbo
go
