create procedure stage.sp_get_SI_ReportData_PYLIST_Detail
(
 @intSiReportAuditLogID int
)

AS

/*************************************************************************
Purpose : Returns Data for an PYLIST Detail Report
Inputs : mapSiReportAuditLogID
Returns :
Created : 03/15/2013
History :

	Jeremy Gannaway		07/19/2013			QC# 180209
	-Changed @varPayGroupFilter and @varDivisionFilter to be varchar(max)

*************************************************************************/
DECLARE @varMessage varchar(255)
DECLARE @varSPName varchar(50)

DECLARE @intSiReportConfigID  int
DECLARE @intBASReportID    int
DECLARE @dtBASRunDate    date
DECLARE @varPayGroupFilter   varchar(max)
DECLARE @varPegChoiceFilter   varchar(200)
DECLARE @varDivisionFilter   varchar(max)
DECLARE @varReportGroupFilter  varchar(200)
DECLARE @varReportLocationFilter varchar(200)
DECLARE @varNoteCodeFilter   varchar(100)
DECLARE @varTakeovers    varchar(20)

DECLARE @bitAllPayGroups   bit
DECLARE @bitAllDivisions   bit
DECLARE @bitAllPegChoices   bit
DECLARE @bitAllReportGroups   bit
DECLARE @bitAllReportLocations  bit

DECLARE @varNoFilterDisplay   varchar(3) = 'All'

BEGIN TRY

/*************************************************************************
 Get mapSiReportConfigID and Filters
*************************************************************************/
SELECT
  @intSiReportConfigID  = AL.mapSiReportConfigID
 ,@varPayGroupFilter   = RC.PayGroupFilter
 ,@varDivisionFilter   = RC.DivisionFilter
 ,@varPegChoiceFilter  = RC.PegChoiceFilter
 ,@varReportGroupFilter  = RC.ReportGroupFilter
 ,@varReportLocationFilter = RC.ReportLocationFilter
 ,@varNoteCodeFilter   = RC.NoteCodeFilter
 ,@intBASReportID   = RC.BASReportID
 ,@dtBASRunDate    = RC.BASRunDate
 ,@varTakeovers    = RC.Takeovers
FROM mapSiReportAuditLog AL
 INNER JOIN mapSiReportConfig RC
  ON AL.mapSiReportConfigID = RC.mapSiReportConfigID
WHERE AL.mapSiReportAuditLogID = @intSiReportAuditLogID


/*************************************************************************
 Handle Filters With Dashes
*************************************************************************/
EXEC sp_transform_SI_Report_Filters @varPayGroupFilter, @varPayGroupFilter output
EXEC sp_transform_SI_Report_Filters @varDivisionFilter, @varDivisionFilter output


/*************************************************************************
 Set Filter Variables
*************************************************************************/
SET @bitAllPayGroups  = CASE WHEN @varPayGroupFilter  = 'All' THEN 1 ELSE 0 END
SET @bitAllDivisions  = CASE WHEN @varDivisionFilter  = 'All' THEN 1 ELSE 0 END
SET @bitAllPegChoices  = CASE WHEN @varPegChoiceFilter  = 'All' THEN 1 ELSE 0 END
SET @bitAllReportGroups  = CASE WHEN @varReportGroupFilter = 'All' THEN 1 ELSE 0 END
SET @bitAllReportLocations = CASE WHEN @varReportLocationFilter= 'All' THEN 1 ELSE 0 END

SET @varPayGroupFilter  = CASE WHEN @varPayGroupFilter  = '' THEN @varNoFilterDisplay ELSE @varPayGroupFilter  END
SET @varDivisionFilter  = CASE WHEN @varDivisionFilter  = '' THEN @varNoFilterDisplay ELSE @varDivisionFilter  END
SET @varPegChoiceFilter  = CASE WHEN @varPegChoiceFilter  = '' THEN @varNoFilterDisplay ELSE @varPegChoiceFilter  END
SET @varReportGroupFilter = CASE WHEN @varReportGroupFilter = '' THEN @varNoFilterDisplay ELSE @varReportGroupFilter END
SET @varReportLocationFilter= CASE WHEN @varReportLocationFilter= '' THEN @varNoFilterDisplay ELSE @varReportLocationFilter END

SET @varTakeovers = CASE
 WHEN @varTakeovers = 'Include' THEN 'Y,N'
 WHEN @varTakeovers = 'Exclude' THEN 'N'
 WHEN @varTakeovers = 'Only' THEN 'Y'
END


/*************************************************************************
 Get Report Data and Filters
*************************************************************************/

SELECT
PD.ReportID,
PD.RunDate,
PD.ClaimID,
PD.PaymentID,
RTRIM(PD.ComponentCode) AS "ComponentCode",
PD.ComponentType,
RTRIM(ComponentDescription) + CASE WHEN LEN(JurisdictionCode)>0 THEN ' - ' ELSE '' END  +  LTRIM(RTRIM(JurisdictionCode)) as "ComponentDescription",
PD.ComponentAmount,
PD.ComponentBeginDate,
PD.ComponentEndDate,
ROW_NUMBER() OVER
(
PARTITION BY PD.ClaimID,PD.PaymentID,PD.ComponentType
ORDER BY

PD.ComponentBeginDate
) AS RowNumber

INTO #PaymentComponents
FROM
ociPaymentDetail PD
WHERE
PD.ReportID=@intBASReportID  AND
PD.RunDate = @dtBASRunDate
AND PD.ComponentType IN ('BEN')
AND PD.ComponentAmount<>0


INSERT INTO #PaymentComponents
SELECT
PD.ReportID,
PD.RunDate,
PD.ClaimID,
PD.PaymentID,
RTRIM(PD.ComponentCode) AS "ComponentCode",
PD.ComponentType,
RTRIM(ComponentDescription) + CASE WHEN LEN(JurisdictionCode)>0 THEN ' - ' ELSE '' END  +  LTRIM(RTRIM(JurisdictionCode)) as "ComponentDescription",
PD.ComponentAmount,
PD.ComponentBeginDate,
PD.ComponentEndDate,
ROW_NUMBER() OVER
(
PARTITION BY PD.ClaimID,PD.PaymentID,PD.ComponentType
ORDER BY

PD.ComponentDescription
) AS RowNumber


FROM
ociPaymentDetail PD
WHERE
PD.ReportID=@intBASReportID  AND
PD.RunDate = @dtBASRunDate
AND PD.ComponentType IN ('OFF','DST')
AND PD.ComponentAmount<>0





/* This Temp Table will hold the total number of rows to display per payment */
SELECT
PS.RunDate,
PS.ReportID,
PS.ClaimID,
PS.PaymentID,
ISNULL(cmp.RowNumber,1) AS "RowNumber"
INTO #Payments
FROM
ociPaymentSummary PS
LEFT JOIN (select distinct rownumber,PaymentID from #PaymentComponents) cmp on cmp.PaymentID=PS.PaymentID
WHERE
PS.ReportID=@intBASReportID  AND
PS.RunDate = @dtBASRunDate AND
(
(PS.GrossBenefitCoveragePeriod <>0 OR PS.PaymentAmount<>0 OR NetPayableAmount <>0)
 OR
 EXISTS (SELECT TOP 1 * FROM #PaymentComponents WHERE PaymentID=PS.PaymentID)
 )


SELECT  DISTINCT
P.RowNumber,

 DENSE_RANK() OVER
 (
  ORDER BY
  Filters.PayGroupFilter ,
  Filters.DivisionFilter,
  Filters.PegChoiceFilter ,
  Filters.ReportGroupFilter,
  Filters.ReportLocationFilter
 ) AS 'ReportGroupNumber'


 ,Filters.PayGroupFilter
 ,Filters.DivisionFilter
 ,Filters.PegChoiceFilter
 ,Filters.ReportGroupFilter
 ,Filters.ReportLocationFilter
 ,CS.LastName
 ,CS.FirstName
 ,CASE WHEN PS.PayeeType='TRD' THEN
  RTRIM(PS.AlternatePayeeLastName) + ', ' + RTRIM(PS.AlternatePayeeFirstName) + '*'
 ELSE
  RTRIM(CS.LastName) + ', ' + RTRIM(CS.FirstName)
 END AS "Claimant Name"
 ,CASE WHEN PS.PayeeType!='TRD' THEN
  RTRIM(PS.AlternatePayeeLastName) + CASE WHEN LEN(PS.AlternatePayeeLastName) >0 THEN ', ' END + RTRIM(PS.AlternatePayeeFirstName)
 ELSE
  NULL
 END
 AS "Alternate Payee"
 ,CASE RC.SSNDisplay
  WHEN 'Full' THEN RTRIM(TaxID)
  WHEN 'Partial' THEN RIGHT(RTRIM(TaxID), 4)
  ELSE ''
 END as "Tax ID"
 ,TaxID as "FullTaxID"
 ,CS.EmployeeID as "Employee ID"
 ,ISNULL(CONVERT(VARCHAR, DisabilityDate, 101), '') + RTRIM(DisabilityDateIndicator) as "Disability_Date"
 ,ISNULL(CONVERT(VARCHAR, BenefitBeginDate, 101), '') + RTRIM(BenefitBeginDateIndicator) as "Benefit_Begin_Date"
 ,ISNULL(CONVERT(VARCHAR, CertifiedThruDate, 101), '') + RTRIM(CertifiedThruDateIndicator) as "Certified_Thru_Date"
 ,RIGHT('0000000000' + CAST(PS.DisplayCheckNumber AS VARCHAR),10) +  CASE WHEN PS.PaymentMethod='EFT' THEN '(EFT)' ELSE '(Check)' END AS "Check_Number"
 ,PS.ScheduleStartDate AS "Payment_Start_Date"
 ,PS.ScheduleEndDate AS "Payment_End_Date"
 ,PS.GrossBenefitCoveragePeriod AS "Gross_Benefit_For_Period"
 ,PS.PaymentAmount  as "Payment_Amount"
 ,PS.NetPayableAmount  as "Net_Payable_Amount"
 ,PD_BEN.ComponentAmount AS "Gross_Benefit"
 ,PD_BEN.ComponentBeginDate AS "Tier_Start_Date"
 ,PD_BEN.ComponentEndDate AS "Tier_End_Date"
 ,RTRIM(PD_OFF.ComponentDescription) AS "OffSet_Description"
  ,PD_OFF.ComponentCode AS "OffSet_Component_Code"
 ,PD_OFF.ComponentAmount AS "OffSet_Amount"
 ,PD_OFF.ComponentBeginDate AS "OffSet_Begin_Date"
 ,PD_OFF.ComponentEndDate AS "OffSet_End_Date"
 ,RTRIM(PD_DED.ComponentDescription) AS "Deduction_Code"
 ,PD_DED.ComponentCode AS "Deduction_Component_Code"
 ,PD_DED.ComponentAmount AS "Deduction_Amount"
 ,PD_DED.ComponentBeginDate AS Deduction_Begin_date
 ,PD_DED.ComponentEndDate AS Deduction_End_date
 ,RTRIM(CS.PayGroupDescription) as PayGroupDescription
 ,RTRIM(CS.DivisionName) as DivisionName
 ,RTRIM(CS.EligibilityDescription) as EligibilityDescription
 ,RTRIM(CS.ReportGroup) as ReportGroup
 ,RTRIM(CS.ReportLocation) as ReportLocation
 ,RTRIM(CS.ProductDescription) as ProductDescription
 ,CS.ClaimID
 ,PS.PaymentID
 ,PS.PreviousOverpaymentAmount as "PreviousOverpaymentBalance"
 ,PS.OverpaymentRecoveryAmount  as "CurrentRecoveryAmount"
 ,PS.RepaymentAmount as "CurrentRepaymentAmount"
 ,PS.OverpaymentBalance as "CurrentOverpaymentBalance"
 ,PS.PayeeType
 ,PS.PaymentMethod
 ,PS_Primary.PaymentMethod as "PrimaryPaymentMethod"
 ,case when (PS_Primary.PaymentID IS Not null) then 1 else 0 end as "PrimaryPaymentExists"

FROM #Payments P
INNER JOIN mapSiReportConfig RC
ON P.RunDate=RC.BASRunDate
AND P.ReportID = RC.BASReportID
 INNER JOIN ociClaimSummary CS
  ON p.ReportID= CS.ReportID
  AND p.RunDate = CS.RunDate
  and p.ClaimID=cs.ClaimID
INNER JOIN ociPaymentSummary PS
  ON CS.ClaimID= PS.ClaimID
  AND CS.ReportID = PS.ReportID
  AND CS.RunDate = PS.RunDate
  AND PS.PaymentID=P.PaymentID
LEFT JOIN ociPaymentSummary PS_Primary
  ON CS.ClaimID= PS_Primary.ClaimID
  AND CS.RunDate = PS_Primary.RunDate
  AND PS_Primary.PayeeType!='TRD'
LEFT JOIN #PaymentComponents PD_BEN
ON PD_BEN.ClaimID=PS.ClaimID
AND PD_BEN.PaymentID = PS.PaymentID
AND PD_BEN.ComponentType='BEN'
AND PD_BEN.RowNumber=P.RowNumber
LEFT JOIN #PaymentComponents PD_OFF
ON PD_OFF.ClaimID=PS.ClaimID
AND PD_OFF.PaymentID = PS.PaymentID
AND PD_OFF.ComponentType='OFF'
AND PD_OFF.RowNumber=P.RowNumber
LEFT JOIN #PaymentComponents PD_DED
ON PD_DED.ClaimID=PS.ClaimID
AND PD_DED.PaymentID = PS.PaymentID
AND PD_DED.ComponentType='DST'
AND PD_DED.RowNumber=P.RowNumber

 INNER JOIN
 (
  SELECT * FROM
  (
   SELECT items as PayGroupFilter
   FROM SPLIT((SELECT @varPayGroupFilter WHERE @bitAllPayGroups = 0), ',')
   UNION
   SELECT DISTINCT PayGroup
   FROM ociClaimSummary
   WHERE ReportID = @intBASReportID
    AND RunDate = @dtBASRunDate
    AND @bitAllPayGroups = 1
  ) PayGroup

  CROSS JOIN

  (
   SELECT items as DivisionFilter
   FROM SPLIT((SELECT @varDivisionFilter WHERE @bitAllDivisions = 0), ',')
   UNION
   SELECT DISTINCT DivisionNumber
   FROM ociClaimSummary
   WHERE ReportID = @intBASReportID
    AND RunDate = @dtBASRunDate
    AND @bitAllDivisions = 1
  ) Division

  CROSS JOIN

  (
   SELECT items as PegChoiceFilter
   FROM SPLIT((SELECT @varPegChoiceFilter WHERE @bitAllPegChoices = 0), ',')
   UNION
   SELECT DISTINCT ProductEligibilityGroup + ' ' + Choice
   FROM ociClaimSummary
   WHERE ReportID = @intBASReportID
    AND RunDate = @dtBASRunDate
    AND @bitAllPegChoices = 1
  ) PegChoice

  CROSS JOIN

  (
   SELECT items as ReportGroupFilter
   FROM SPLIT((SELECT @varReportGroupFilter WHERE @bitAllReportGroups = 0), ',')                                   UNION
   SELECT DISTINCT ReportGroupCode
   FROM ociClaimSummary
   WHERE ReportID = @intBASReportID
    AND RunDate = @dtBASRunDate
    AND @bitAllReportGroups = 1
  ) ReportGroup

  CROSS JOIN

  (
   SELECT items as ReportLocationFilter
   FROM SPLIT((SELECT @varReportLocationFilter WHERE @bitAllReportLocations = 0), ',')
   UNION
   SELECT DISTINCT ReportLocationCode
   FROM ociClaimSummary
   WHERE ReportID = @intBASReportID
    AND RunDate = @dtBASRunDate
    AND @bitAllReportLocations = 1
  ) ReportLocation
 ) Filters
  ON  (CS.PayGroup         = Filters.PayGroupFilter  OR Filters.PayGroupFilter  = @varNoFilterDisplay)
  AND (CS.DivisionNumber        = Filters.DivisionFilter  OR Filters.DivisionFilter  = @varNoFilterDisplay)
  AND (CS.ProductEligibilityGroup + ' ' + CS.Choice = Filters.PegChoiceFilter  OR Filters.PegChoiceFilter  = @varNoFilterDisplay)
  AND (CS.ReportGroupCode        = Filters.ReportGroupFilter  OR Filters.ReportGroupFilter = @varNoFilterDisplay)
  AND (CS.ReportLocationCode       = Filters.ReportLocationFilter OR Filters.ReportLocationFilter = @varNoFilterDisplay)

WHERE RC.mapSiReportConfigID = @intSiReportConfigID
AND CS.TakeoverIndicator IN (SELECT * FROM Split(@varTakeovers,','))
ORDER BY CS.LastName ,CS.FirstName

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
