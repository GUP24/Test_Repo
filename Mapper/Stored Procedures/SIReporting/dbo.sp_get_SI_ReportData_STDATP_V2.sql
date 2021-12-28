CREATE PROCEDURE stage.sp_get_SI_ReportData_STDATP_V2
(
	@intSiReportAuditLogID int
)

AS

/*************************************************************************
Purpose :	Returns Data for an STDATP SI Report
Inputs	:	mapSiReportAuditLogID
Returns	:	
Created	:	02/10/2013
History	:	

			Larry Huse 11/13/15 - QC 204717 - Replaces notes with ociClaimDiagnosis and ClaimDiagnosisDescriptions text.

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @intSiReportConfigID		int
DECLARE @intBASReportID				int
DECLARE @dtBASRunDate				date
DECLARE @varPayGroupFilter			varchar(max)
DECLARE @varPegChoiceFilter			varchar(200)
DECLARE @varDivisionFilter			varchar(max)
DECLARE @varReportGroupFilter		varchar(200)
DECLARE @varReportLocationFilter	varchar(200)
DECLARE @varNoteCodeFilter			varchar(100)
DECLARE @varTakeovers				varchar(20)

DECLARE @bitAllPayGroups			bit
DECLARE @bitAllDivisions			bit
DECLARE @bitAllPegChoices			bit
DECLARE @bitAllReportGroups			bit
DECLARE @bitAllReportLocations		bit

DECLARE @varNoFilterDisplay			varchar(3) = 'All'

BEGIN TRY

/*************************************************************************
 Get mapSiReportConfigID and Filters
*************************************************************************/
SELECT 
	 @intSiReportConfigID		= AL.mapSiReportConfigID
	,@varPayGroupFilter			= RC.PayGroupFilter	
	,@varDivisionFilter			= RC.DivisionFilter
	,@varPegChoiceFilter		= RC.PegChoiceFilter
	,@varReportGroupFilter		= RC.ReportGroupFilter
	,@varReportLocationFilter	= RC.ReportLocationFilter
	,@varNoteCodeFilter			= RC.NoteCodeFilter
	,@intBASReportID			= RC.BASReportID
	,@dtBASRunDate				= RC.BASRunDate
	,@varTakeovers				= RC.Takeovers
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
SET @bitAllPayGroups		= CASE WHEN @varPayGroupFilter		= 'All' THEN 1 ELSE 0 END
SET @bitAllDivisions		= CASE WHEN @varDivisionFilter		= 'All' THEN 1 ELSE 0 END
SET @bitAllPegChoices		= CASE WHEN @varPegChoiceFilter		= 'All' THEN 1 ELSE 0 END
SET @bitAllReportGroups		= CASE WHEN @varReportGroupFilter	= 'All' THEN 1 ELSE 0 END
SET @bitAllReportLocations	= CASE WHEN @varReportLocationFilter= 'All' THEN 1 ELSE 0 END

SET @varPayGroupFilter		= CASE WHEN @varPayGroupFilter		= '' THEN @varNoFilterDisplay ELSE @varPayGroupFilter		END
SET @varDivisionFilter		= CASE WHEN @varDivisionFilter		= '' THEN @varNoFilterDisplay ELSE @varDivisionFilter		END
SET @varPegChoiceFilter		= CASE WHEN @varPegChoiceFilter		= '' THEN @varNoFilterDisplay ELSE @varPegChoiceFilter		END
SET @varReportGroupFilter	= CASE WHEN @varReportGroupFilter	= '' THEN @varNoFilterDisplay ELSE @varReportGroupFilter	END
SET @varReportLocationFilter= CASE WHEN @varReportLocationFilter= '' THEN @varNoFilterDisplay ELSE @varReportLocationFilter END

SET @varTakeovers = CASE 
	WHEN @varTakeovers = 'Include' THEN 'Y,N'
	WHEN @varTakeovers = 'Exclude' THEN 'N'
	WHEN @varTakeovers = 'Only' THEN 'Y'
END

/* lsh 11/16/15 - QC 204717 - Put notes information into temporary table, so that we can substitute the
07 NoteCode of ICD code & descriptions with the values from the ClaimDiagnosis tables */

create table #Notes
(
	ReportID int ,
	RunDate date ,
	ClaimID VarChar (64),
	NoteCode nvarchar(2) ,
	NoteDescription nvarchar(45)
)

insert into #Notes
SELECT N.ReportID ,
	N.RunDate ,
	N.ClaimID ,
	N.NoteCode ,
	N.NoteDescription 
FROM mapSiReportConfig RC
	INNER JOIN ociClaimSummary CS
		ON RC.BASReportID = CS.ReportID
		AND RC.BASRunDate = CS.RunDate
	inner join ociNote N
		on CS.ClaimID = N.ClaimID
			and CS.RunDate = N.RunDate
			and CS.ReportID = N.ReportID
--where N.NoteCode != '07'
where (isnull(N.NoteCode,'-1') != '07' or IsNull (CS.SourceSystem,'') = 'FNEOS')
and RC.mapSiReportConfigID = @intSiReportConfigID
	AND CS.TakeoverIndicator IN (SELECT * FROM Split(@varTakeovers,','))

insert into #Notes
select CS.ReportID ,
	CS.RunDate ,
	CS.ClaimID ,
	'07' , -- NoteCode
	left(RTRIM(CD.PrimaryDiagnosisCode) + convert(varchar(5),'-') + CDD.DiagnosisCodeDescription,45) as NoteDescription 
FROM mapSiReportConfig RC
	INNER JOIN ociClaimSummary CS
		ON RC.BASReportID = CS.ReportID
		AND RC.BASRunDate = CS.RunDate
	  inner join ociClaimDiagnosis CD
		on CS.ClaimID = CD.SourceClaimID
	  inner join carICDDiagnosisCodeDescriptions CDD
		on CD.PrimaryDiagnosisCode = CDD.DiagnosisCode
			and CD.PrimaryDiagnosisTypeID = CDD.DiagnosisTypeID
WHERE RC.mapSiReportConfigID = @intSiReportConfigID
	AND CS.TakeoverIndicator IN (SELECT * FROM Split(@varTakeovers,','))
	And IsNull (CS.SourceSystem,'') <> 'FNEOS'


/*************************************************************************
 Get Report Data and Filters
*************************************************************************/
SELECT 
	 Filters.PayGroupFilter
	,Filters.DivisionFilter
	,Filters.PegChoiceFilter
	,RTRIM(Filters.ReportGroupFilter) as ReportGroupFilter
	,RTRIM(Filters.ReportLocationFilter) as ReportLocationFilter
	,RTRIM(LastName) + ', ' + RTRIM(FirstName) + RTRIM(NewClaimIndicator) as "Claimant Name"
	,CASE RC.SSNDisplay
		WHEN 'Full' THEN RTRIM(TaxID) 
		WHEN 'Partial' THEN RIGHT(RTRIM(TaxID), 4)
		ELSE ''
	 END as "Tax ID"
	,EmployeeID as "Employee ID"
	,ISNULL(CONVERT(VARCHAR, LastWorkDate, 101), '') + RTRIM(LastWorkDateIndicator) as "Last Work Date"
	,ISNULL(CONVERT(VARCHAR, DisabilityDate, 101), '') + RTRIM(DisabilityDateIndicator) as "Disability Date"
	,ISNULL(CONVERT(VARCHAR, BenefitBeginDate, 101), '') + RTRIM(BenefitBeginDateIndicator) as "Benefit Begin Date"
	,ISNULL(CONVERT(VARCHAR, CertifiedThruDate, 101), '') + RTRIM(CertifiedThruDateIndicator) as "Certified Thru Date"
	,ISNULL(CONVERT(VARCHAR, EstimatedReturnToWorkDate, 101), '') + RTRIM(EstimatedReturnToWorkDateIndicator) as "Estimated RTW Date"
	,ISNULL(CONVERT(VARCHAR, BenefitLimitDate, 101), '') as "Benefit Limit Date"
	,ISNULL(STUFF(( SELECT Replace(NoteDescription, Char(26), '-') + CHAR(10) -- Production Fix QC:202344  
			 FROM #Notes N
				INNER JOIN (SELECT items as NoteCode FROM Split(@varNoteCodeFilter,',')) NoteCodes
					ON N.NoteCode = NoteCodes.NoteCode
			 WHERE CS.ReportID = N.ReportID
				AND CS.RunDate = N.RunDate
				AND CS.ClaimID = N.ClaimID		
			 ORDER BY N.NoteCode, NoteDescription
			 FOR XML PATH(''), type).value('.','varchar(max)'), 1, 0, ''), CHAR(10)) AS Notes
	,RTRIM(CS.ClaimStatus) as ClaimStatus
	,RTRIM(CS.PayGroupDescription) as PayGroupDescription
	,RTRIM(CS.DivisionName) as DivisionName
	,RTRIM(CS.EligibilityDescription) as EligibilityDescription
	,RTRIM(CS.ReportGroup) as ReportGroup
	,RTRIM(CS.ReportLocation) as ReportLocation
	,RTRIM(CS.ProductDescription) as ProductDescription
	,CS.ClaimID As 'Legacy Claim Number',
	RR.PolicyNumber As 'Policy#',
	CS.DivisionNumber As 'Division #',
	CS.ProductEligibilityGroup As 'Eligibility Group (PEG)',
	CS.Choice As 'Choice',
	CS.ClaimStatus As 'Status',
Null As 'Status Reason	',
Null As 'Work State',
	NDiag.NoteDescription As 'Primary ICD code-description',
	Replace (Replace (Replace (NAge.NoteDescription,'CURRENT AGE',''),' ',''),':','') As 'Current Age',
	Replace (Replace (Replace (NGen.NoteDescription,'GENDER',''),' ',''),':','') As Gender,
	LTrim (Rtrim (Replace (Replace (NTitle.NoteDescription,'JOB TITLE',''),':',''))) As 'Job Title',
	LTrim (Rtrim (NWR.NoteDescription)) As 'Work Related',
	LTrim (Rtrim (Replace (Replace (NDDate.NoteDescription,'DELIVERY DATE',''),':',''))) As 'Delivery Date',
	LTrim (Rtrim (Replace (Replace (NPRTW.NoteDescription,'PART TIME RTW',''),':',''))) As 'Part Time RTW date',
Null As 'Full Time RTW date',
	Rtrim (NMiss.NoteDescription) 'Missing Information'

FROM mapSiReportConfig RC
	INNER JOIN ociClaimSummary CS
		ON RC.BASReportID = CS.ReportID
		AND RC.BASRunDate = CS.RunDate
	  left join ociClaimDiagnosis CD
		on CS.ClaimID = CD.SourceClaimID
	  left join carICDDiagnosisCodeDescriptions CDD
		on CD.PrimaryDiagnosisCode = CDD.DiagnosisCode
			and CD.PrimaryDiagnosisTypeID = CDD.DiagnosisTypeID
	Left Join ociReportRequest RR
		On RR.ReportID = CS.ReportID
		And RR. RunDate = CS.RunDate
	Left Join ociNote NDDate
		on	NDDate.ClaimID = CS.ClaimID
		and NDDate.RunDate = CS.RunDate 
		and NDDate.ReportID = CS.ReportID
		And NDDate.NoteCode = '01'
	Left Join ociNote NMiss
		on	NMiss.ClaimID = CS.ClaimID
		and NMiss.RunDate = CS.RunDate 
		and NMiss.ReportID = CS.ReportID
		And NMiss.NoteCode = '02'
	Left Join ociNote NWR
		on	NWR.ClaimID = CS.ClaimID
		and NWR.RunDate = CS.RunDate 
		and NWR.ReportID = CS.ReportID
		And NWR.NoteCode = '03'
	Left Join ociNote NTitle
		on	NTitle.ClaimID = CS.ClaimID
		and NTitle.RunDate = CS.RunDate 
		and NTitle.ReportID = CS.ReportID
		And NTitle.NoteCode = '04'
	Left Join ociNote NPRTW
		on	NPRTW.ClaimID = CS.ClaimID
		and NPRTW.RunDate = CS.RunDate 
		and NPRTW.ReportID = CS.ReportID
		And NPRTW.NoteCode = '05'
	Left Join ociNote NDiag
		on	NDiag.ClaimID = CS.ClaimID
		and NDiag.RunDate = CS.RunDate 
		and NDiag.ReportID = CS.ReportID
		And NDiag.NoteCode = '07'
	Left Join ociNote NAge
		on	NAge.ClaimID = CS.ClaimID
		and NAge.RunDate = CS.RunDate 
		and NAge.ReportID = CS.ReportID
		And NAge.NoteCode = '08'
	Left Join ociNote NGen
		on	NGen.ClaimID = CS.ClaimID
		and NGen.RunDate = CS.RunDate 
		and NGen.ReportID = CS.ReportID
		And NGen.NoteCode = '09'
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
		ON  (CS.PayGroup									= Filters.PayGroupFilter		OR Filters.PayGroupFilter		= @varNoFilterDisplay)
		AND (CS.DivisionNumber								= Filters.DivisionFilter		OR Filters.DivisionFilter		= @varNoFilterDisplay)
		AND (CS.ProductEligibilityGroup + ' ' + CS.Choice	= Filters.PegChoiceFilter		OR Filters.PegChoiceFilter		= @varNoFilterDisplay)
		AND (CS.ReportGroupCode								= Filters.ReportGroupFilter		OR Filters.ReportGroupFilter	= @varNoFilterDisplay)
		AND (CS.ReportLocationCode							= Filters.ReportLocationFilter	OR Filters.ReportLocationFilter	= @varNoFilterDisplay)
WHERE RC.mapSiReportConfigID = @intSiReportConfigID
	AND CS.TakeoverIndicator IN (SELECT * FROM Split(@varTakeovers,','))
ORDER BY
	Filters.PayGroupFilter
	,Filters.DivisionFilter
	,Filters.PegChoiceFilter
	,RTRIM(Filters.ReportGroupFilter)
	,RTRIM(Filters.ReportLocationFilter)
	,RTRIM(LastName) + ', ' + RTRIM(FirstName) + RTRIM(NewClaimIndicator)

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
