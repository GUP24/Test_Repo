CREATE PROCEDURE stage.sp_get_ASO_Report_OverPayment_Detail
(
	@intJobID int,
	@intClientID int
)  
  
AS  

SET FMTONLY OFF;
--SET NOCOUNT ON;
  
/******************************************************************  
Purpose :	This Proc will get the data to be written to the file

Inputs  :   @intJobID, @intClientID			  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		08/23/2012		QC# 164406
  
History	:	Felipe De Jesus		08/29/2012		QC# 164406   -  Removed the footer.
			 
Notes	:

DECLARE @intJobID			int
DECLARE @intClientID		int

EXEC sp_get_ASO_Report_OverPayment_Detail @intJobID, @intClientID
  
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


SET @varSPName = 'sp_get_ASO_Report_OverPayment_Detail'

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

SET @vcSql = 'SELECT	''Unum'' as C1, NULL as C2, NULL as C3, NULL as C4, NULL as C5, NULL as C6, NULL as C7

UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

SELECT	''Overpayments'', NULL, ''@ClientName'', NULL, NULL, NULL, NULL

UNION ALL

SELECT	''Review Period: @vcBeginDate - @vcEndDate'', NULL, NULL, 
		NULL, ''Policy: @Policy'', NULL, NULL
		
UNION ALL

SELECT	NULL, NULL, NULL, NULL, ''@vcPayGroup'', NULL, NULL

UNION ALL

SELECT	''It is imperative recipients of these reports recognize the sensitive nature of the claim detail they contain and handle them with the same discretion as other confidential human resource documents.'', 
		NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

SELECT	''Special Note: The information shown on this report is for claim status purposes only. It should not be used for an analysis of claim experience since the payment information may not reflect a full month''''s benefit and may not reflect true claim liability due to payment adjustments, offsets, deductions and other factors.'', 
		NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

--Headers
SELECT	''Claimant Name'',
		''SSN'',
		''EEID'',
		''Previous Overpayment Balance'',
		''Current Recovery Amount'',
		''Current Repayment Amount'',
		''Current Overpayment Balance''

UNION ALL

SELECT	
	CLAIMANT_NAME,
	RIGHT(RTRIM(SSN),4),
	LTRIM(RTRIM(EEID)),
	ISNULL(CONVERT(varchar, PREVIOUS_OVERPAYMENT_BALANCE), ''0.00''),
	ISNULL(CONVERT(varchar, CURRENT_RECOVERY_AMOUNT), ''0.00''),
	ISNULL(CONVERT(varchar, CURRENT_REPAYMENT_AMOUNT), ''0.00''),
	ISNULL(CONVERT(varchar, CURRENT_OVERPAYMENT_BALANCE), ''0.00'')
FROM @vcTableName

UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

SELECT	NULL, NULL, ''Total Claims: '' + CONVERT(VARCHAR, (SELECT COUNT(*) FROM @vcTableName)), 
		ISNULL(CONVERT(varchar, SUMS.SUM_PREVIOUS_OVERPAYMENT_BALANCE), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_CURRENT_RECOVERY_AMOUNT), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_CURRENT_REPAYMENT_AMOUNT), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_CURRENT_OVERPAYMENT_BALANCE), ''0.00'')
FROM 
(SELECT  SUM(PREVIOUS_OVERPAYMENT_BALANCE) AS SUM_PREVIOUS_OVERPAYMENT_BALANCE, 
		SUM(CURRENT_RECOVERY_AMOUNT) AS SUM_CURRENT_RECOVERY_AMOUNT, 
		SUM(CURRENT_REPAYMENT_AMOUNT) AS SUM_CURRENT_REPAYMENT_AMOUNT,
		SUM(CURRENT_OVERPAYMENT_BALANCE) AS SUM_CURRENT_OVERPAYMENT_BALANCE
FROM @vcTableName) SUMS

UNION ALL

SELECT	''Date Run: @vcRunDate'' , NULL, NULL, NULL, NULL, NULL, NULL		

UNION ALL

SELECT	''Data as Of: @vcRunDate'', NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

SELECT	'' '',
		NULL, NULL, NULL, NULL, NULL, NULL'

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
