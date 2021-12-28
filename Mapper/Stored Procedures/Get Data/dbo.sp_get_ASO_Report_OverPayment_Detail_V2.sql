CREATE PROCEDURE stage.sp_get_ASO_Report_OverPayment_Detail_V2
(
	@intJobID int,
	@intClientID int
)

AS

/*************************************************************************
Purpose :	Returns Data for ASO Overpayment Reports
Inputs	:	
Returns	:	
Created	:	08/15/2013
History	:	

*************************************************************************/
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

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

BEGIN TRY

/******************************************************************
  Get JobRunLogID
*******************************************************************/
EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

/******************************************************************
  Get PayGroup if Defined
*******************************************************************/
EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'PayGroup',
							@vcRegValue OUTPUT
							
SET		@vcPayGroup	= @vcRegValue
SET		@vcRegValue = NULL

/******************************************************************
  Get ShowFullSSN if Defined
*******************************************************************/
EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'ShowFullSSN',
							@vcRegValue OUTPUT
							
SET		@vcShowFullSSN	= @vcRegValue
SET		@vcRegValue = NULL

/******************************************************************
  Get HideSSN if Defined
*******************************************************************/
EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'HideSSN',
							@vcRegValue OUTPUT
							
SET		@vcHideSSN	= @vcRegValue
SET		@vcRegValue = NULL

/******************************************************************  
  Get Report Parameters  
*******************************************************************/   
EXEC sp_get_ASO_Report_Parameters	@intJobID,
									@intClientID,   
									@ClientName output,
									@Policy output,
									@BeginDate output,
									@EndDate output

SET @vcBeginDate = CONVERT(varchar, @BeginDate, 101)							
SET @vcEndDate = CONVERT(varchar, @EndDate, 101)
SET @vcRunDate = CONVERT(varchar, Getdate(), 101)
							
/******************************************************************  
  Return Report Data
*******************************************************************/   

SELECT C1, C2, C3, C4, C5, C6, C7
FROM
(
	SELECT	'Unum' as C1, NULL as C2, NULL as C3, NULL as C4, NULL as C5, NULL as C6, NULL as C7
			,0 as RecordTypeOrder, 1 as RecordOrder

	UNION ALL

	SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 2

	UNION ALL

	SELECT	'Overpayments', NULL, @ClientName, NULL, NULL, NULL, NULL, 0, 3

	UNION ALL

	SELECT	'Review Period: ' + @vcBeginDate + ' - ' + @vcEndDate, NULL, NULL, 
			NULL, 'Policy: ' + @Policy, NULL, NULL, 0, 4
			
	UNION ALL

	SELECT	NULL, NULL, NULL, NULL, 'Pay Group: ' + LTRIM(RTRIM(REPLACE(@vcPayGroup, '''',''))), NULL, NULL, 0, 5

	UNION ALL

	SELECT	'It is imperative recipients of these reports recognize the sensitive nature of the claim detail they contain and handle them with the same discretion as other confidential human resource documents.', 
			NULL, NULL, NULL, NULL, NULL, NULL, 0, 6

	UNION ALL

	SELECT	'Special Note: The information shown on this report is for claim status purposes only. It should not be used for an analysis of claim experience since the payment information may not reflect a full month''s benefit and may not reflect true claim liability due to payment adjustments, offsets, deductions and other factors.', 
			NULL, NULL, NULL, NULL, NULL, NULL, 0, 7

	UNION ALL

	SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 8

	UNION ALL

	--Headers
	SELECT	'Claimant Name',
			CASE WHEN @vcHideSSN = '1' THEN ' ' ELSE 'SSN' END,
			'EEID',
			'Previous Overpayment Balance',
			'Current Recovery Amount',
			'Current Repayment Amount',
			'Current Overpayment Balance',
			1,
			0		

	UNION ALL

	SELECT	
		ClaimantName,
		CASE 
			WHEN @vcHideSSN = '1' THEN NULL
			WHEN @vcShowFullSSN = '1' THEN LTRIM(RTRIM(SSN))
			ELSE RIGHT(LTRIM(RTRIM(SSN)), 4)
		END,
		LTRIM(RTRIM(EEID)),
		ISNULL(CONVERT(varchar, PreviousOverpaymentBalance), '0.00'),
		ISNULL(CONVERT(varchar, CurrentRecoveryAmount), '0.00'),
		ISNULL(CONVERT(varchar, CurrentRepaymentAmount), '0.00'),
		ISNULL(CONVERT(varchar, CurrentOverpaymentBalance), '0.00'),
		1,
		ROW_NUMBER() OVER (ORDER BY ClaimantName)
	FROM asoBankingOverpaymentFields
	WHERE mapJobID = @intJobID

	UNION ALL

	SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, 2, 0

	UNION ALL

	SELECT	NULL, NULL, 'Total Claims: ' + CONVERT(VARCHAR, (SELECT COUNT(*) FROM asoBankingOverpaymentFields WHERE mapJobID = @intJobID)), 
			ISNULL(CONVERT(varchar, SUMS.SUM_PREVIOUS_OVERPAYMENT_BALANCE), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_CURRENT_RECOVERY_AMOUNT), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_CURRENT_REPAYMENT_AMOUNT), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_CURRENT_OVERPAYMENT_BALANCE), '0.00'),
			2, 
			1
	FROM 
	(SELECT  SUM(PreviousOverpaymentBalance) AS SUM_PREVIOUS_OVERPAYMENT_BALANCE, 
			SUM(CurrentRecoveryAmount) AS SUM_CURRENT_RECOVERY_AMOUNT, 
			SUM(CurrentRepaymentAmount) AS SUM_CURRENT_REPAYMENT_AMOUNT,
			SUM(CurrentOverpaymentBalance) AS SUM_CURRENT_OVERPAYMENT_BALANCE
	FROM asoBankingOverpaymentFields
	WHERE mapJobID = @intJobID) SUMS

	UNION ALL

	SELECT	'Date Run: ' + @vcRunDate , NULL, NULL, NULL, NULL, NULL, NULL, 2, 2

	UNION ALL

	SELECT	'Data as Of: ' + @vcRunDate, NULL, NULL, NULL, NULL, NULL, NULL, 2, 3

	UNION ALL

	SELECT	' ', NULL, NULL, NULL, NULL, NULL, NULL, 2, 4
) x
ORDER BY RecordTypeOrder, RecordOrder

END TRY
BEGIN CATCH

	--Get the SP name
	SELECT @varSPName = object_name(@@procid)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;



go
dba.stagetodbo
go
