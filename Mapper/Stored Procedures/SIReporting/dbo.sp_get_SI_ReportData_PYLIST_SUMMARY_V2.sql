create procedure stage.sp_get_SI_ReportData_PYLIST_Summary_V2
(
 @intSiReportAuditLogID int
)

AS

/*************************************************************************
Purpose : Returns Data for an PYLIST Summary Report
Inputs : mapSiReportAuditLogID
Returns :
Created : 02/20/2013
History :
	
	Jeremy Gannaway		07/19/2013			QC# 180209
	-Changed @varPayGroupFilter and @varDivisionFilter to be varchar(max)
	
	Seamus Cunningham 11/July/2019 
	- Fix: Issue with duplication on Summary Reports (TASK0353501)	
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
SET @varDivisionFilter  = CASE WHEN @varDivisionFilter  = '' THEN @varNoFilterDisplay ELSE @varDivisionFilter END
SET @varPegChoiceFilter  = CASE WHEN @varPegChoiceFilter  = '' THEN @varNoFilterDisplay ELSE @varPegChoiceFilter  END
SET @varReportGroupFilter = CASE WHEN @varReportGroupFilter = '' THEN @varNoFilterDisplay ELSE @varReportGroupFilter END
SET @varReportLocationFilter= CASE WHEN @varReportLocationFilter= '' THEN @varNoFilterDisplay ELSE @varReportLocationFilter END

SET @varTakeovers = CASE
 WHEN @varTakeovers = 'Include' THEN 'Y,N'
 WHEN @varTakeovers = 'Exclude' THEN 'N'
 WHEN @varTakeovers = 'Only' THEN 'Y'
END

/*************************************************************************
 Get Report Data
*************************************************************************/

/****************************************************************
	11/July/2019 
	Fix: Issue with duplication on Summary Reports 
	-----------------------------------------------
	When the there are two rows for ComponentType='BEN'
	and one of the rows is a ComponentAmount = 0 
	AND the ComponentBeginDate is the same for Both Rows 
	take the max Component amount of the two rows
	(i.e reomve the row with the Zero Amount)
****************************************************************/

/******************************************
Select all 'BEN' rows from ociPaymentDetail
******************************************/ 
	SELECT PDBEN.ClaimID, PDBEN.PaymentID, PDBEN.ReportID, PDBEN.RunDate, PDBEN.ComponentType, PDBEN.ComponentBeginDate, PDBEN.ComponentAmount
	INTO #TEMP_ociPaymentDetail
	FROM ociPaymentDetail PDBEN

	Join mapSiReportConfig RC
		ON PDBEN.ReportID=RC.BASReportID
		AND PDBEN.RunDate = RC.BASRunDate
	where 
	RC.mapSiReportConfigID = @intSiReportConfigID
	and PDBEN.ComponentType='BEN'

/******************************************
Identify Rows causing Duplication
******************************************/ 
	SELECT PDBEN.ReportID, PDBEN.RunDate, PDBEN.ClaimID, PDBEN.PaymentID, PDBEN.ComponentType, PDBEN.ComponentBeginDate, 0 as ComponentAmount
	INTO #TEMP_ociPaymentDetail_RemoveZeroAmounts  
	FROM ociPaymentDetail PDBEN

	Join mapSiReportConfig RC
		ON PDBEN.ReportID=RC.BASReportID
		AND PDBEN.RunDate = RC.BASRunDate
	Where
	RC.mapSiReportConfigID = @intSiReportConfigID
	and PDBEN.ComponentType='BEN'

	Group by PDBEN.ReportID, PDBEN.RunDate, PDBEN.ClaimID, PDBEN.PaymentID, PDBEN.ComponentType, PDBEN.ComponentBeginDate
 
	Having Count(ComponentType) = 2 
	and (Case when Min(ComponentAmount) = 0 then -1
		   Else 1 End) = -1
	Order by RunDate DESC 

/******************************************
Remove Rows causing Duplication
******************************************/
	Delete T_All
	from #TEMP_ociPaymentDetail T_All 
	Inner Join #TEMP_ociPaymentDetail_RemoveZeroAmounts T_Remove 
	On 
		T_All.ReportID = T_Remove.ReportID
		And T_All.RunDate = T_Remove.RunDate
		And T_All.ClaimID = T_Remove.ClaimID
		And T_All.PaymentID = T_Remove.PaymentID
		And T_All.ComponentType = T_Remove.ComponentType
		And T_All.ComponentBeginDate = T_Remove.ComponentBeginDate
		And T_All.ComponentAmount = T_Remove.ComponentAmount

	DECLARE @xmltmp xml

--PRINT 'Removed:'
--Set @xmltmp = (SELECT * FROM #TEMP_ociPaymentDetail_RemoveZeroAmounts FOR XML AUTO)
--PRINT CONVERT(NVARCHAR(MAX), @xmltmp)



/*************************************************************************
 Get Report Data and Filters
*************************************************************************/
SELECT
 dense_RANK() OVER (ORDER BY
 Filters.PayGroupFilter ,Filters.DivisionFilter,Filters.PegChoiceFilter , Filters.ReportGroupFilter, Filters.ReportLocationFilter ) AS 'FilterNumber'
 ,RANK() OVER (PARTITION BY PS.PaymentID ORDER BY Filters.PayGroupFilter ,Filters.DivisionFilter,Filters.PegChoiceFilter , Filters.ReportGroupFilter, Filters.ReportLocationFilter, pdben.componentbegindate
 ) AS 'PaymentNumber',
  RTRIM(Filters.PayGroupFilter)  as "PayGroupFilter"
 ,RTRIM(Filters.DivisionFilter)  as "DivisionFilter"
 ,RTRIM(Filters.PegChoiceFilter)  as "PegChoiceFilter"
 ,RTRIM(Filters.ReportGroupFilter) as "ReportGroupFilter"
 ,RTRIM(Filters.ReportLocationFilter)  as "ReportLocationFilter"
 ,CASE WHEN PS.PayeeType='TRD' THEN
 RTRIM(PS.AlternatePayeeLastName) + ', ' + RTRIM(PS.AlternatePayeeFirstName) + ' ' + CASE WHEN LEN(PS.FirstPaymentIndicator)>0 THEN '*' + PS.FirstPaymentIndicator WHEN LEN(PS.ReinstatementIndicator)>0 THEN '*'  + PS.ReinstatementIndicator ELSE '' END


  ELSE
 RTRIM(CS.LastName) + ', ' + RTRIM(CS.FirstName) + ' ' + CASE WHEN LEN(PS.FirstPaymentIndicator)>0 THEN '*' + PS.FirstPaymentIndicator WHEN LEN(PS.ReinstatementIndicator)>0 THEN '*'  + PS.ReinstatementIndicator ELSE '' END
  END AS "Claimant Name"
 ,CASE RC.SSNDisplay
  WHEN 'Full' THEN RTRIM(TaxID)
  WHEN 'Partial' THEN RIGHT(RTRIM(TaxID), 4)
  ELSE ''
  END as "Tax ID"
 ,TaxID AS FullTaxID
 ,CS.EmployeeID as "Employee ID"
 ,ISNULL(CONVERT(VARCHAR, DisabilityDate, 101), '') + RTRIM(DisabilityDateIndicator) as "Disability Date"
 ,ISNULL(CONVERT(VARCHAR, BenefitBeginDate, 101), '') + RTRIM(BenefitBeginDateIndicator) as "Benefit Begin Date"
 ,ISNULL(CONVERT(VARCHAR, CertifiedThruDate, 101), '') + RTRIM(CertifiedThruDateIndicator) as "Certified Thru Date"
 ,RIGHT('0000000000' + CAST(PS.DisplayCheckNumber AS VARCHAR),10) +  CASE WHEN PS.PaymentMethod='EFT' THEN '(EFT)' ELSE '(CHECK)' END AS "CheckNumber"
 ,PS.FirstPaymentIndicator
 ,PS.ReinstatementIndicator
 ,PS.ScheduleStartDate AS "PaymentStartDate"
 ,PS.ScheduleEndDate AS "PaymentEndDate"
 ,PS.GrossBenefitCoveragePeriod AS "GrossBenefitForPeriod"
 ,PS.OverpaymentRecoveryAmount AS "OverPaymentsAmount"
 ,PS.TotalOffsetAmount AS "TotalOffSets"
 ,PS.NetPayableAmount AS "NetPayable"
 ,PS.TotalDeductionAmount AS "TotalDeductions"
 ,PS.PaymentAmount
 ,ISNULL(PDBEN.ComponentAmount,0) AS "GrossBenefit"
 ,PDBEN.ComponentBeginDate
 ,RTRIM(CS.PayGroupDescription) as PayGroupDescription
 ,RTRIM(CS.DivisionName) as DivisionName
 ,RTRIM(CS.EligibilityDescription) as EligibilityDescription
 ,RTRIM(CS.ReportGroup) as ReportGroup
 ,RTRIM(CS.ReportLocation) as ReportLocation
 ,RTRIM(CS.ProductDescription) as ProductDescription
 ,CS.ClaimID
 ,PS.PaymentID


FROM mapSiReportConfig RC
 INNER JOIN ociClaimSummary CS
  ON RC.BASReportID = CS.ReportID
  AND RC.BASRunDate = CS.RunDate
INNER JOIN ociPaymentSummary PS
  ON CS.ClaimID= PS.ClaimID
  AND CS.ReportID = PS.ReportID
  AND CS.RunDate = PS.RunDate
LEFT JOIN #TEMP_ociPaymentDetail PDBEN
ON PDBEN.ClaimID=PS.ClaimID
AND PDBEN.PaymentID = PS.PaymentID
AND PDBEN.ReportID=PS.ReportID
AND PDBEN.RunDate = PS.RunDate
AND PDBEN.ComponentType='BEN'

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
   FROM SPLIT((SELECT @varReportGroupFilter WHERE @bitAllReportGroups = 0), ',')
   UNION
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
