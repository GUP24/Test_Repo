CREATE PROCEDURE stage.sp_get_SI_ReportData_FundingRollup
(
	@intSiReportAuditLogID int
)

AS

/*************************************************************************
Purpose :	Returns Data for a Funding Rollup SI Report
Inputs	:	mapSiReportAuditLogID
Returns	:	
Created	:	02/20/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @intSiReportConfigID	int
DECLARE @dtBASRunDate			date
DECLARE @varProductType			varchar(20)
DECLARE @varProductTypeDisplay	varchar(20)

BEGIN TRY

/*************************************************************************
 Get mapSiReportConfigID and Filters
*************************************************************************/
SELECT 
	 @intSiReportConfigID	= AL.mapSiReportConfigID
	,@dtBASRunDate			= RC.BASRunDate
	,@varProductType		= RC.ProductType
FROM mapSiReportAuditLog AL
	INNER JOIN mapSiReportConfig RC
		ON AL.mapSiReportConfigID = RC.mapSiReportConfigID
WHERE AL.mapSiReportAuditLogID = @intSiReportAuditLogID

SET @varProductTypeDisplay = REPLACE(REPLACE(REPLACE(@varProductType, ',',' and '),'SIS','SI STD'),'SIL','SI LTD')

/*************************************************************************
 Get Report Data
*************************************************************************/
SELECT 
	 @varProductTypeDisplay as ProductTypeDisplay
	,CONVERT(VARCHAR, @dtBASRunDate, 101) as RunDate
	,PolicyNumber
	,PolicyName
	,CheckDate
	,DivisionNumber
	,DivisionName
	,PayGroup
	,ReportLocation
	,ReportGroup
	,EligibilityDescription
	,PaymentMethod
	,AMOUNT_PAYABLE
	,FEDERAL_TAX
	,STATE_TAX
	,LOCAL_TAX
	,SOCIAL_SECURITY
	,MEDICARE
	,OTHER_DEDUCTIONS
	,ER_SOCIAL_SECURITY
	,ER_MEDICARE
	,AMOUNT_PAYABLE - FEDERAL_TAX - STATE_TAX - SOCIAL_SECURITY - MEDICARE - ER_SOCIAL_SECURITY - ER_MEDICARE AS TOTAL_AMOUNT
	,TOTAL_TRANSACTIONS
FROM
(
	SELECT 
		 RR.PolicyNumber
		,RTRIM(RR.PolicyName) as PolicyName
		,RR.CheckDate
		,C.DivisionNumber
		,C.DivisionName
		,C.PayGroup
		,C.EligibilityDescription		
		,C.ReportLocation
		,C.ReportGroup
		,COALESCE(PD.PaymentMethod,'CHECK') as PaymentMethod
		,SUM(COALESCE(PD.PaymentAmount,0)) AS AMOUNT_PAYABLE
		,SUM(COALESCE(PD.FEDERAL_TAX,0)) AS FEDERAL_TAX
		,SUM(COALESCE(PD.STATE_TAX,0)) AS STATE_TAX
		,SUM(COALESCE(PD.LOCAL_TAX,0)) AS LOCAL_TAX
		,SUM(COALESCE(PD.SOCIAL_SECURITY,0)) AS SOCIAL_SECURITY
		,SUM(COALESCE(PD.MEDICARE,0)) AS MEDICARE
		,SUM(COALESCE(PD.OTHER_DEDUCTIONS,0)) AS OTHER_DEDUCTIONS
		,SUM(COALESCE(PD.ER_SOCIAL_SECURITY,0)) AS ER_SOCIAL_SECURITY		
		,SUM(COALESCE(PD.ER_MEDICARE,0)) AS ER_MEDICARE	
		,SUM(COALESCE(TOTAL_TRANSACTIONS,0)) AS TOTAL_TRANSACTIONS
	FROM ociReportRequest RR
		INNER JOIN ociClaimSummary C
			ON RR.ReportID = C.ReportID
			AND RR.RunDate = C.RunDate
		
		LEFT JOIN
		(
			SELECT DISTINCT
				 PD.ReportID
				,PD.RunDate
				,PD.ClaimID
				,PD.PaymentID
				,CASE WHEN ISNULL(PaymentMethod,'') = 'EFT' THEN 'EFT' ELSE 'CHECK' END AS PaymentMethod
				,PaymentAmount
				,SUM(CASE WHEN ComponentCode = 'FIT' THEN ComponentAmount ELSE 0 END) AS FEDERAL_TAX
				,SUM(CASE WHEN ComponentCode = 'SIT' THEN ComponentAmount ELSE 0 END) AS STATE_TAX
				,SUM(CASE WHEN ComponentCode = 'LIT' THEN ComponentAmount ELSE 0 END) AS LOCAL_TAX
				,SUM(CASE WHEN ComponentCode = 'SSTX' THEN ComponentAmount ELSE 0 END) AS SOCIAL_SECURITY
				,SUM(CASE WHEN ComponentCode = 'MDTX' THEN ComponentAmount ELSE 0 END) AS MEDICARE
				,SUM(CASE WHEN ComponentType = 'DST' AND ComponentCode NOT IN ('FIT','SIT','SSTX','MDTX') THEN ComponentAmount ELSE 0 END) AS OTHER_DEDUCTIONS
				,SUM(CASE WHEN ComponentCode = 'SSTX' THEN ComponentAmount ELSE 0 END) AS ER_SOCIAL_SECURITY	
				,SUM(CASE WHEN ComponentCode = 'MDTX' THEN ComponentAmount ELSE 0 END) AS ER_MEDICARE
				,COUNT(DISTINCT PS.PaymentID) AS TOTAL_TRANSACTIONS
			FROM ociPaymentDetail PD
				LEFT JOIN ociPaymentSummary PS
					ON PD.ReportID = PS.ReportID
					AND PD.RunDate = PS.RunDate
					AND PD.ClaimID = PS.ClaimID
					AND PD.PaymentID = PS.PaymentID					
			WHERE PD.RunDate = @dtBASRunDate
			GROUP BY PD.ReportID, PD.RunDate, PD.ClaimID, PD.PaymentID, PaymentAmount, CASE WHEN ISNULL(PaymentMethod,'') = 'EFT' THEN 'EFT' ELSE 'CHECK' END
		) PD
			ON C.ReportID = PD.ReportID
			AND C.RunDate = PD.RunDate
			AND C.ClaimID = PD.ClaimID
		
	WHERE RR.RunDate = @dtBASRunDate
		AND ProductLine IN (SELECT * FROM Split(@varProductType, ','))
		AND ReportTypeCode IN ('PYLIST','PYLAST')
		AND FinalIndicator = 'Y'
		AND SERVICE = 'PYC'

	GROUP BY 
		 RR.ReportID
		,RR.PolicyNumber
		,RR.PolicyName
		,RR.CheckDate
		,C.DivisionNumber
		,C.DivisionName
		,C.PayGroup
		,C.EligibilityDescription
		,C.ReportLocation
		,C.ReportGroup
		,COALESCE(PD.PaymentMethod,'CHECK')
) AS SMRY

ORDER BY 
	 PolicyNumber
	,PaymentMethod
	,DivisionNumber
	,PayGroup
	,ReportLocation
	,ReportGroup
	,EligibilityDescription
	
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
