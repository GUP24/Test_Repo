CREATE PROCEDURE stage.sp_get_ASO_Report_Payment_Div_Summary
       (
		@intJobID int,        
		@intClientID int		
       )  
  
AS  

SET FMTONLY OFF;
--SET NOCOUNT ON;
  
/******************************************************************  
Purpose :	This Proc will get the data to be written to the file
			for Summary reports at the Division level.

Inputs  :   			  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		02/17/2012
  
History	:	Jeremy Gannaway		03/04/2012		QC #155781
			  -Changed zero values to display as 0.00 instead of 0
			Jeremy Gannaway		03/15/2012		QC #156955
			  -Moved Client Name column over 5 columns to the left
			  -Removed columns that are always blank for summary reports
			Jeremy Gannaway		07/02/2012		QC #160063
			  -Changed the header to display the actual divisions (opposed
			  to 'Multiple') if more than one is specified.
			Jeremy Gannaway		08/14/2012		QC #165179
			  -Added Local Withholding to the Please Fund This Amount calc
			Jeremy Gannaway		11/26/2012		QC# 169470
				-Renamed Gross Benefits Column
Notes	:

DECLARE @intJobID			int
DECLARE @intClientID		int

EXEC sp_get_ASO_Report_Payment_Div_Summary @intJobID, @intClientID
  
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
DECLARE @vcDivisions		varchar(255)
DECLARE @intDivCnt			int

SET @varSPName = 'sp_get_ASO_Report_Payment_Div_Summary'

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
  Get Division
*******************************************************************/
SET @varLogMsg = 'Get Divisions if Defined'   

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'Divisions',
							@vcRegValue OUTPUT
							
SET		@vcDivisions	= @vcRegValue

SELECT @intDivCnt = COUNT(*) FROM Split(@vcDivisions,',')

IF (@intDivCnt = 0)
	SET @vcDivisions = 'All'
--ELSE IF (@intDivCnt > 1)
--	SET @vcDivisions = 'Multiple'
ELSE 
	SET @vcDivisions = REPLACE(@vcDivisions, ' ','')	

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
		NULL as C7, NULL as C8, NULL as C9, NULL as C10, NULL as C11, NULL as C12, NULL as C13

UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL

UNION ALL

SELECT	''Payment Summary'', NULL, NULL, ''@ClientName'', 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

SELECT	''Review Period: @vcBeginDate - @vcEndDate'', 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, ''Policy: @Policy'', 
		NULL, NULL, NULL, NULL
		
UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
		''@vcPayGroup'', NULL, NULL, NULL, NULL

UNION ALL

SELECT	''It is imperative recipients of these reports recognize the sensitive nature of the claim detail they contain and handle them with the same discretion as other confidential human resource documents.'', 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, ''@vcDivisions'',
		NULL, NULL, NULL, NULL

UNION ALL

SELECT	''Special Note: The information shown on this report is for claim status purposes only. It should not be used for an analysis of claim experience since the payment information may not reflect a full month''''s benefit and may not reflect true claim liability due to payment adjustments, offsets, deductions and other factors.'', 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
		NULL, NULL, NULL

UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL

UNION ALL

--Headers
SELECT	''Gross Benefit for Period'',
		''Local Withholding'',
		''State Withholding'',
		''Federal Withholding'',
		''Employee SS Tax'',
		''Medicare Tax'',
		''WC Offset'',
		''SS Offset'',
		''State Offset'',
		''All Other Offsets'',
		''Total Deductions'',
		''Payment Amount'',		
		''Employer SS Tax''

UNION ALL

SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL

UNION ALL

SELECT	ISNULL(CONVERT(varchar, SUMS.SUM_GROSS_BENEFIT), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_LOCAL_WITHHOLDING), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_STATE_WITHHOLDING), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_FEDERAL_WITHHOLDING), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_SS_TAX), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_MEDICARE_TAX), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_WC_OFFSET), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_SS_OFFSET), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_STATE_OFFSET), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_ALL_OTHER_OFFSETS), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_TOTAL_DEDUCTIONS), ''0.00''),
		ISNULL(CONVERT(varchar, SUMS.SUM_PAYMENT_AMOUNT), ''0.00''),		
		ISNULL(CONVERT(varchar, SUMS.SUM_ER_SS_TAX), ''0.00'')
FROM 
(SELECT  SUM(GROSS_BENEFIT) AS SUM_GROSS_BENEFIT, 
		SUM(LOCAL_WITHHOLDING) AS SUM_LOCAL_WITHHOLDING, 
		SUM(STATE_WITHHOLDING) AS SUM_STATE_WITHHOLDING,
		SUM(FEDERAL_WITHHOLDING) AS SUM_FEDERAL_WITHHOLDING,
		SUM(SS_TAX) AS SUM_SS_TAX,
		SUM(MEDICARE_TAX) AS SUM_MEDICARE_TAX,
		SUM(WC_OFFSET) AS SUM_WC_OFFSET,
		SUM(SS_OFFSET) AS SUM_SS_OFFSET,
		SUM(STATE_OFFSET) AS SUM_STATE_OFFSET,
		SUM(ALL_OTHER_OFFSETS) AS SUM_ALL_OTHER_OFFSETS,
		SUM(TOTAL_DEDUCTIONS) AS SUM_TOTAL_DEDUCTIONS,
		SUM(PAYMENT_AMOUNT) AS SUM_PAYMENT_AMOUNT,
		SUM(ER_SS_TAX) AS SUM_ER_SS_TAX
FROM @vcTableName) SUMS

UNION ALL

SELECT	''Date Run: @vcRunDate'', NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

SELECT	''Data as Of: @vcRunDate'', NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL

SELECT	'' '', NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL

UNION ALL
		
SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,  
		''Please fund this amount: '' + 
		CONVERT(varchar, 
			ISNULL(SUM_PAYMENT_AMOUNT, 0) -
			ISNULL(SUM_LOCAL_WITHHOLDING, 0) -
			ISNULL(SUM_STATE_WITHHOLDING, 0) -
			ISNULL(SUM_FEDERAL_WITHHOLDING, 0) -
			ISNULL(SUM_MEDICARE_TAX, 0) -
			ISNULL(SUM_MEDICARE_TAX, 0) -
			ISNULL(SUM_SS_TAX, 0) -
			ISNULL(SUM_ER_SS_TAX, 0)
		), 
		NULL, NULL, NULL
FROM 
(SELECT  SUM(GROSS_BENEFIT) AS SUM_GROSS_BENEFIT, 
		SUM(LOCAL_WITHHOLDING) AS SUM_LOCAL_WITHHOLDING, 
		SUM(STATE_WITHHOLDING) AS SUM_STATE_WITHHOLDING,
		SUM(FEDERAL_WITHHOLDING) AS SUM_FEDERAL_WITHHOLDING,
		SUM(SS_TAX) AS SUM_SS_TAX,
		SUM(MEDICARE_TAX) AS SUM_MEDICARE_TAX,
		SUM(WC_OFFSET) AS SUM_WC_OFFSET,
		SUM(SS_OFFSET) AS SUM_SS_OFFSET,
		SUM(STATE_OFFSET) AS SUM_STATE_OFFSET,
		SUM(ALL_OTHER_OFFSETS) AS SUM_ALL_OTHER_OFFSETS,
		SUM(TOTAL_DEDUCTIONS) AS SUM_TOTAL_DEDUCTIONS,
		SUM(PAYMENT_AMOUNT) AS SUM_PAYMENT_AMOUNT,
		SUM(ER_SS_TAX) AS SUM_ER_SS_TAX
FROM @vcTableName) SUMS'

SET @vcSql = REPLACE(@vcSql, '@vcTableName', @vcTableName)
SET @vcSql = REPLACE(@vcSql, '@vcBeginDate', @vcBeginDate)
SET @vcSql = REPLACE(@vcSql, '@vcEndDate', @vcEndDate)
SET @vcSql = REPLACE(@vcSql, '@ClientName', @ClientName)
SET @vcSql = REPLACE(@vcSql, '@Policy', @Policy)
SET @vcSql = REPLACE(@vcSql, '@vcRunDate', @vcRunDate)
SET @vcSql = REPLACE(@vcSql, '@vcDivisions', 'Division: ' + @vcDivisions)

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
