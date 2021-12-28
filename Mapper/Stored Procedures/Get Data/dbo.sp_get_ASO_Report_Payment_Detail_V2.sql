CREATE PROCEDURE stage.sp_get_ASO_Report_Payment_Detail_V2
(
	@intJobID int,
	@intClientID int
)

AS

/*************************************************************************
Purpose :	Returns Data for ASO Detail Reports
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
SELECT 
	C1, C2, C3, C4, C5, C6, C7, C8, C9, C10, C11, C12, 
	C13, C14, C15, C16, C17, C18, C19, C20, C21, C22, 
	C23, C24, C25, C26, C27, C28, C29, C30, C31, C32, C33
FROM 
(	
	SELECT	'Unum' as C1, NULL as C2, NULL as C3, NULL as C4, NULL as C5, NULL as C6, 
			NULL as C7, NULL as C8, NULL as C9, NULL as C10, NULL as C11, NULL as C12, NULL as C13, 
			NULL as C14, NULL as C15, NULL as C16, NULL as C17, NULL as C18, NULL as C19, NULL as C20, 
			NULL as C21, NULL as C22, NULL as C23, NULL as C24, NULL as C25, NULL as C26, NULL as C27, 
			NULL as C28, NULL as C29, NULL as C30, NULL as C31, NULL as C32, NULL as C33, 0 as RecordTypeOrder,
			1 as RecordOrder

	UNION ALL

	SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, 0, 2 

	UNION ALL

	SELECT	'Payment Detail', NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, @ClientName, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 3

	UNION ALL

	SELECT	'Review Period: ' + @vcBeginDate + ' - ' + @vcEndDate, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Policy: ' + @Policy, 
			NULL, NULL, NULL, NULL, NULL, NULL, 0, 4
			
	UNION ALL

	SELECT	'It is imperative recipients of these reports recognize the sensitive nature of the claim detail they contain and handle them with the same discretion as other confidential human resource documents.', 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'Pay Group: ' + LTRIM(RTRIM(REPLACE(@vcPayGroup, '''',''))), 
			NULL, NULL, NULL, NULL, NULL, NULL, 0, 5

	UNION ALL

	SELECT	'Special Note: The information shown on this report is for claim status purposes only. It should not be used for an analysis of claim experience since the payment information may not reflect a full month''s benefit and may not reflect true claim liability due to payment adjustments, offsets, deductions and other factors.', 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,  
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, 0, 6

	UNION ALL

	SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, 0, 7

	UNION ALL

	--Headers
	SELECT	'Claimant Name',
			CASE WHEN @vcHideSSN = '1' THEN ' ' ELSE 'SSN' END,	
			'EEID',
			'Claim Number',
			'Current Status',
			'Benefit Type',
			'Policy #',
			'Division #',
			'Disability Date',
			'Certified Thru Date',
			'Payment Date',
			'Payment Type',
			'Check / EFT#',
			'Payment Status',
			'Expected Gross Benefit',
			'Non-Payable Start',
			'Non-Payable End',
			'Payment Start Date',
			'Payment End Date',
			'Gross Benefit for Period',
			'Local Withholding',
			'State Withholding',
			'Federal Withholding',
			'Employee SS Tax',
			'Medicare Tax',
			'WC Offset',
			'SS Offset',
			'State Offset',
			'All Other Offsets',
			'Total Deductions',
			'Payment Amount',
			'Payee',
			'Employer SS Tax', 
			'1', 
			'0'

	UNION ALL

	SELECT	ClaimantName, 
			CASE 
				WHEN @vcHideSSN = '1' THEN NULL
				WHEN @vcShowFullSSN = '1' THEN LTRIM(RTRIM(SSN))
				ELSE RIGHT(LTRIM(RTRIM(SSN)), 4)
			END, 
			LTRIM(RTRIM(CONVERT(varchar, EEID))), 
			ClaimNumber, 
			CASE CurrentStatus WHEN 'OP' THEN 'Open' WHEN 'CL' THEN 'Closed' END, 
			CASE BenefitType WHEN 'SIS' THEN 'SI-STD' WHEN 'SIL' THEN 'SI-LTD' ELSE BenefitType END, 
			PolicyNumber, 
			DivisionNumber, 
			CONVERT(varchar, DisabilityDate, 101), 
			CONVERT(varchar, CertifiedThroughDate, 101),
			CONVERT(varchar, PaymentDate, 101), 
			CASE PaymentType 
				WHEN 'CHK' THEN 'Check' 
				WHEN 'EOB' THEN 'Check' 			
				ELSE PaymentType END, 
			REPLICATE('0', 8 - LEN(CheckNumber)) + CONVERT(varchar, CheckNumber), 
			CASE PaymentStatus
				WHEN 'SCOM' THEN 'STOP'
				WHEN 'RCOM' THEN 'REVERSAL'
				WHEN 'FCOM' THEN 'REPAYMENT'
				ELSE PaymentStatus END,
			ISNULL(CONVERT(varchar, ExpectedGrossBenefit), '0.00'),
			CONVERT(varchar, NonPayableStart, 101), 
			CONVERT(varchar, NonPayableEnd, 101), 
			CONVERT(varchar, PaymentStartDate, 101), 
			CONVERT(varchar, PaymentEndDate, 101), 
			ISNULL(CONVERT(varchar, GrossBenefit), '0.00'), 
			ISNULL(CONVERT(varchar, LocalWithholding), '0.00'), 
			ISNULL(CONVERT(varchar, StateWithholding), '0.00'), 
			ISNULL(CONVERT(varchar, FederalWithholding), '0.00'), 
			ISNULL(CONVERT(varchar, EmployeeSocialSecurityTax), '0.00'), 
			ISNULL(CONVERT(varchar, MedicareTax), '0.00'), 
			ISNULL(CONVERT(varchar, WorkersCompOffset), '0.00'), 
			ISNULL(CONVERT(varchar, SocialSecurityOffset), '0.00'), 
			ISNULL(CONVERT(varchar, StateOffset), '0.00'), 
			ISNULL(CONVERT(varchar, AllOtherOffsets), '0.00'), 
			ISNULL(CONVERT(varchar, TotalDeductions), '0.00'), 
			ISNULL(CONVERT(varchar, PaymentAmount), '0.00'), 
			Payee, 
			ISNULL(CONVERT(varchar, EmployerSocialSecurityTax), '0.00'),
			1,
			ROW_NUMBER() OVER (ORDER BY ClaimantName, PaymentStatus, ClaimNumber)
	FROM asoBankingDetailFields
	WHERE mapJobID = @intJobID	

	UNION ALL

	SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, 2, 1

	UNION ALL

	SELECT	NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
			NULL, NULL, NULL, NULL, NULL, 
			ISNULL(CONVERT(varchar, SUMS.SUM_EXPECTED_GROSS_BENEFIT), '0.00'),
			NULL, NULL, NULL, NULL, 
			ISNULL(CONVERT(varchar, SUMS.SUM_GROSS_BENEFIT), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_LOCAL_WITHHOLDING), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_STATE_WITHHOLDING), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_FEDERAL_WITHHOLDING), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_SS_TAX), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_MEDICARE_TAX), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_WC_OFFSET), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_SS_OFFSET), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_STATE_OFFSET), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_ALL_OTHER_OFFSETS), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_TOTAL_DEDUCTIONS), '0.00'),
			ISNULL(CONVERT(varchar, SUMS.SUM_PAYMENT_AMOUNT), '0.00'),
			NULL,
			ISNULL(CONVERT(varchar, SUMS.SUM_ER_SS_TAX), '0.00'), 
			2, 
			2
	FROM 
	(SELECT SUM(ExpectedGrossBenefit) AS SUM_EXPECTED_GROSS_BENEFIT,
			SUM(GrossBenefit) AS SUM_GROSS_BENEFIT, 
			SUM(LocalWithholding) AS SUM_LOCAL_WITHHOLDING, 
			SUM(StateWithholding) AS SUM_STATE_WITHHOLDING,
			SUM(FederalWithholding) AS SUM_FEDERAL_WITHHOLDING,
			SUM(EmployeeSocialSecurityTax) AS SUM_SS_TAX,
			SUM(MedicareTax) AS SUM_MEDICARE_TAX,
			SUM(WorkersCompOffset) AS SUM_WC_OFFSET,
			SUM(SocialSecurityOffset) AS SUM_SS_OFFSET,
			SUM(StateOffset) AS SUM_STATE_OFFSET,
			SUM(AllOtherOffsets) AS SUM_ALL_OTHER_OFFSETS,
			SUM(TotalDeductions) AS SUM_TOTAL_DEDUCTIONS,
			SUM(PaymentAmount) AS SUM_PAYMENT_AMOUNT,
			SUM(EmployerSocialSecurityTax) AS SUM_ER_SS_TAX
	FROM asoBankingDetailFields
	WHERE mapJobID = @intJobID) SUMS

	UNION ALL

	SELECT	'Date Run: ' + @vcRunDate, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, 2, 3

	UNION ALL

	SELECT	'Data as Of: ' + @vcRunDate, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, 2, 4

	UNION ALL

	SELECT	' ',
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 
			NULL, NULL, NULL, NULL, NULL, 2, 5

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
