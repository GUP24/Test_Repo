CREATE PROCEDURE [STAGE].sp_get_ASO_Report_Payment_Policy_Funding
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
 
Authors :	Jeremy Gannaway		10/10/2012
 
History: 

Notes: 

DECLARE @intJobID			int
DECLARE @intClientID		int

EXEC sp_get_ASO_Report_Payment_Policy_Funding @intJobID, @intClientID
 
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
DECLARE @vcReportName		varchar(255) = 'Payment Summary By Policy'

SET @varSPName = 'sp_get_ASO_Report_Payment_Policy_Funding'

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

SET @vcSql = 'SELECT ''Unum'' as C1, NULL as C2, NULL as C3, NULL as C4, NULL as C5, NULL as C6, 
  NULL as C7, NULL as C8, NULL as C9, NULL as C10, NULL as C11, NULL as C12, NULL as C13, NULL as C14,
  NULL as C15
 
UNION ALL 
 
SELECT NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
  NULL, NULL, NULL, NULL 
 
UNION ALL 
 
SELECT ''Payment Summary By Policy'', NULL, NULL, NULL, ''@ClientName'', 
  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL
 
UNION ALL 
 
SELECT ''Review Period: @vcBeginDate - @vcEndDate'', 
  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
  NULL, NULL, NULL, NULL, NULL, NULL
 
UNION ALL 
 
SELECT ''It is imperative recipients of these reports recognize the sensitive nature of the claim detail they contain and handle them with the same discretion as other confidential human resource documents.'', 
  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, ''@vcPayGroup'', 
  NULL, NULL, NULL, NULL, NULL 
 
UNION ALL 
 
SELECT ''Special Note: The information shown on this report is for claim status purposes only. ' + 
		'It should not be used for an analysis of claim experience since the payment information may not reflect a full month''''s benefit and may not reflect true claim liability due to payment adjustments, offsets, deductions and other factors.'', 
  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
  NULL, NULL, NULL, NULL, NULL 
 
UNION ALL 
 
SELECT NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
  NULL, NULL, NULL, NULL, NULL 
 
UNION ALL 
 
--Headers 
SELECT ''Policy'',
  ''Gross Benefits'', 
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
  ''Employer SS Tax'',
  ''Please Fund''
 
UNION ALL 
 
SELECT NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
  NULL, NULL, NULL, NULL, NULL
 
UNION ALL 
 
SELECT POLICY_#, 
  ISNULL(CONVERT(varchar, SUMS.SUM_GROSS_BENEFIT), ''0.00''), 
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
  ISNULL(CONVERT(varchar, SUMS.SUM_ER_SS_TAX), ''0.00''),
  CONVERT(varchar, 
   ISNULL(SUMS.SUM_PAYMENT_AMOUNT, 0) - 
   ISNULL(SUMS.SUM_LOCAL_WITHHOLDING, 0) - 
   ISNULL(SUMS.SUM_STATE_WITHHOLDING, 0) - 
   ISNULL(SUMS.SUM_FEDERAL_WITHHOLDING, 0) - 
   ISNULL(SUMS.SUM_MEDICARE_TAX, 0) - 
   ISNULL(SUMS.SUM_MEDICARE_TAX, 0) - 
   ISNULL(SUMS.SUM_SS_TAX, 0) - 
   ISNULL(SUMS.SUM_ER_SS_TAX, 0) 
  )
FROM 
(SELECT POLICY_#, 
  SUM(GROSS_BENEFIT) AS SUM_GROSS_BENEFIT, 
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
FROM @vcTableName
GROUP BY POLICY_#) SUMS 

UNION ALL

SELECT  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
		NULL, NULL, NULL, NULL, NULL, NULL, NULL 

UNION ALL

SELECT NULL, 
  ISNULL(CONVERT(varchar, SUMS.SUM_GROSS_BENEFIT), ''0.00''), 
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
  ISNULL(CONVERT(varchar, SUMS.SUM_ER_SS_TAX), ''0.00''),
  CONVERT(varchar, 
   ISNULL(SUMS.SUM_PAYMENT_AMOUNT, 0) - 
   ISNULL(SUMS.SUM_LOCAL_WITHHOLDING, 0) - 
   ISNULL(SUMS.SUM_STATE_WITHHOLDING, 0) - 
   ISNULL(SUMS.SUM_FEDERAL_WITHHOLDING, 0) - 
   ISNULL(SUMS.SUM_MEDICARE_TAX, 0) - 
   ISNULL(SUMS.SUM_MEDICARE_TAX, 0) - 
   ISNULL(SUMS.SUM_SS_TAX, 0) - 
   ISNULL(SUMS.SUM_ER_SS_TAX, 0) 
  )
FROM 
(SELECT
  SUM(GROSS_BENEFIT) AS SUM_GROSS_BENEFIT, 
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
 
SELECT ''Date Run: @vcRunDate'', NULL, NULL, NULL, NULL, 
  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL
 
UNION ALL 
 
SELECT ''Data as Of: @vcRunDate'', NULL, NULL, NULL, NULL,
NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL 
 
UNION ALL 
 
SELECT ''IMPORTANT TAX NOTICE: For 2011 and 2012, Congress reduced the Social Security component of the Employee FICA tax from 6.2% to 4.2% on the first $106,800 of taxable earnings. ' + 
		'The Social Security portion of your Employer FICA tax remains at 6.2%.'', 
NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
NULL, NULL, NULL, NULL'

SET @vcSql = REPLACE(@vcSql, '@vcTableName', @vcTableName)
SET @vcSql = REPLACE(@vcSql, '@vcBeginDate', @vcBeginDate)
SET @vcSql = REPLACE(@vcSql, '@vcEndDate', @vcEndDate)
SET @vcSql = REPLACE(@vcSql, '@ClientName', @ClientName)
SET @vcSql = REPLACE(@vcSql, '@vcRunDate', @vcRunDate)

IF (@vcPayGroup IS NOT NULL)
	SET @vcSql = REPLACE(@vcSql, '@vcPayGroup', 'Pay Group: ' + LTRIM(RTRIM(REPLACE(@vcPayGroup, '''',''))))
ELSE
	SET @vcSql = REPLACE(@vcSql, '''@vcPayGroup''', 'NULL')

SET @vcSql = REPLACE(@vcSql, '@vcReportName', @vcReportName)

EXEC (@vcSql)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0 
 BEGIN 
  SET @intError = 1 
  GOTO ERRORHANDLER 
 END 

RETURN 
 
ERRORHANDLER: 
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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
