CREATE PROCEDURE stage.sp_Interface_Ptek_Ceridain_FSA(	@intEmployersID as int,
							@intJobsID as int)
AS

/******************************************************************
Purpose :   This Proc will process most of the information for Ptek Ceridian  

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		10/10/2001

History:	Thuy Bui					07/09/2004
										Added FAST_FORWARD to cursor creation
										
			Richard W Collins			05/09/2005
										Per TD #3907 updated termination logic to include terms for 30 days.
										
			R.Collins					08/24/2005	
										Removed TRUNC. and replaced with Delete from per TD #4018
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @dteForSP		smalldatetime
DECLARE @dteDataAsOfDate	smalldatetime

DECLARE @dteBeginDate		smalldatetime
DECLARE	@dteEndDate		smalldatetime
DECLARE @intCount		int
DECLARE @intTotalAmount		int

DECLARE @varLSServerName	varchar(255)
DECLARE @varLSDatabaseName	varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int

DECLARE @varSQL			varchar(8000)
DECLARE @varFileName		varchar(255)

DECLARE @intPersonsID		int

DECLARE @varPlanYear		varchar(30)

SET NOCOUNT ON

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	SET @intEmployersID = 1
	SET @intJobsID = 15
*/


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID


/*************************************************************************
CAMPUS V2 Tables
Get the Information into the Person, PersonCoverage...Tables 
Move the information to tables that we have the interface built for
*************************************************************************/
exec sp_dt_Out_MapperCampusToMapper 	@intEmployersID, @intJobsID, 1, 1

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUTCeridianFSA	@intEmployersID, @intJobsID

/*************************************************************************
CONVERSION
*************************************************************************/
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber'

/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_Roundto2ImpliedDecimal 	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'AnnualEmployeePreTaxGoalAmount'
exec sp_br_SSN_To_AllNumeric 		@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'SocialSecurityNumber'

/*************************************************************************
EDIT CHECKS
*************************************************************************/
			
--Check People with Goal Amount > 5000
/******** DONT ERROR THEM OUT
Update DataOutCeridianFSASubscriber
SET ErrorFlag = 1
WHERE Cast(AnnualEmployeePreTaxGoalAmount as int) > 500000
	AND mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
*/

INSERT INTO mapErrors
Select mapJobsID, 50001, RecordID, 'AnnualEmployeePreTaxGoalAmount', 'DataOutCeridianFSASubscriber', NULL, 'E', 1,1
FROM DataOutCeridianFSASubscriber
WHERE Cast(AnnualEmployeePreTaxGoalAmount as int) > 500000
	AND mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID


-- People with FSA Coverage Dates Prior to this year
Update DataOutCeridianFSASubscriber
SET ErrorFlag = 1
WHERE DATEPART(yy, CAST(InitialBenefitEffectiveDate as datetime)) < DATEPART(yy,GetDate())
	AND mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	

INSERT INTO mapErrors
Select mapJobsID, 50002, RecordID, 'InitialBenefitEffectiveDate', 'DataOutCeridianFSASubscriber', NULL, 'E', 1,1
FROM DataOutCeridianFSASubscriber
WHERE DATEPART(yy, CAST(InitialBenefitEffectiveDate as datetime)) < DATEPART(yy,GetDate())
	AND mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID


Update DataOutCeridianFSASubscriber
SET ErrorFlag = 1
WHERE DATEPART(yy, CAST(CurrentBenefitEffectiveDate as datetime)) < DATEPART(yy,GetDate())
	AND mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID
	

INSERT INTO mapErrors
Select mapJobsID, 50002, RecordID, 'CurrentBenefitEffectiveDate', 'DataOutCeridianFSASubscriber', NULL, 'E', 1,1
FROM DataOutCeridianFSASubscriber
WHERE DATEPART(yy, CAST(CurrentBenefitEffectiveDate as datetime)) < DATEPART(yy,GetDate())
	AND mapEmployersID = @intEmployersID
	AND mapJobsID = @intJobsID



/*************************************************************************
BUSINESS RULES
*************************************************************************/

SELECT 	TOP 1 
		@dteDataAsOfDate = PayRollSnapDate
FROM 	camPayCalendar CAL
		INNER JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID	
WHERE 	CYC.EmployerKey = '1'
AND 	PayRollSnapDate > GetDate()
ORDER 	BY 
		PayRollSnapDate

IF @dteDataAsOfDate IS NULL
	BEGIN
	SELECT 	TOP 1 
			@dteDataAsOfDate = ISNULL(PayRollSnapDate,'1/4/2002')
	FROM 	camPayCalendar CAL
			INNER JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID	
	WHERE 	CYC.EmployerKey = '1'
	ORDER 	BY 
			PayRollSnapDate
	END
	
UPDATE 	DataOutCeridianFSASubscriber 
SET 	DataAsofDate = CONVERT(varchar, @dteDataAsOfDate, 112)
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
	

SELECT	@varPlanYear = SUBSTRING(CONVERT(varchar,ProductPlanStartDate,1),7,2)
FROM	camProducts
WHERE	EmployerKey = '19'


--Update Dates to the Correct format
UPDATE DataOutCeridianFSASubscriber
SET ActivePlanYear = @varPlanYear

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'EmployeeTerminationDate'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'InitialBenefitEffectiveDate'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'CurrentBenefitEffectiveDate'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'BenefitTerminationDate'		,112

--Change All the Char Fields to Upper Case
exec sp_br_CharToUpper	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'LastName'
exec sp_br_CharToUpper	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'FirstName'
exec sp_br_CharToUpper	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'MiddleInitial'
exec sp_br_CharToUpper	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'StreetAddress'
exec sp_br_CharToUpper	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'AddressSuplement'
exec sp_br_CharToUpper	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'City'
exec sp_br_CharToUpper	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'State'

--Remove dash from zip
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOutCeridianFSASubscriber', 'ZipCode', '-', ''


--UPDATE FILENAME
SET @varFileName = 'ptk' + SUBSTRING(CONVERT(varchar, GetDate(),1),1,2) + SUBSTRING(CONVERT(varchar, GetDate(),1),4,2) + SUBSTRING(CONVERT(varchar, GetDate(),1),7,2) + '.fsa'
UPDATE mapFileCreator
SET FileName = @varFileName
WHERE mapJobsID = @intJobsID


--Update ErrorTableName
UPDATE mapErrorReport
SET [FileName] = 'Ptek_FSA_' + CONVERT(varchar, GetDate(),112) + '_err.html'
WHERE mapJobsID = @intJobsID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
--Delete the people that we have already Terminated
/*
UPDATE 	S
SET 	ErrorFlag = 1
FROM 	DataOutCeridianFSASubscriber S
		INNER JOIN ArchiveDataOutCeridianFSASubscriberHistory A
				ON S.SocialSecurityNumber = A.SocialSecurityNumber
				AND S.EmployeeTerminationDate = A.EmployeeTerminationDate
WHERE 	(A.ErrorFlag IS NULL OR A.ErrorFlag <> 1)
AND 	S.mapEmployersID = @intEmployersID
AND 	S.mapJobsID = @intJobsID
*/

-- RWC Updated to set error flag only after 30 days
-- Per TD #3907
UPDATE 	S
SET 	ErrorFlag = 1
FROM 	DataOutCeridianFSASubscriber S
		INNER JOIN ArchiveDataOutCeridianFSASubscriber A
				ON S.SocialSecurityNumber = A.SocialSecurityNumber
				AND S.EmployeeTerminationDate = A.EmployeeTerminationDate
WHERE 	(A.ErrorFlag IS NULL OR A.ErrorFlag <> 1)
AND 	S.mapEmployersID = @intEmployersID
AND 	S.mapJobsID = @intJobsID
-- Send terms for 30 days
AND		DATEDIFF(d, CAST(S.[EmployeeTerminationDate] as datetime), GETDATE()) > 30
-- No matter how old the term is we want to sent it at least once
AND		A.[EmployeeTerminationDate] IS NOT NULL


/*****************************************************************************
ARCHIVE DATA
*****************************************************************************/
-- Update the People in the Archive Table that have been Termd
INSERT 	INTO
		DataOutCeridianFSASubscriber 
SELECT	A.[mapEmployersID],
		A.[mapJobsID],
		A.[mapFileLoadLogID],
		--[RecordID],
		A.[PersonsID],
		A.[PersonsCoverageID],
		A.[PersonsMapperID],
		A.[FileTypeIdentifier],
		A.[DataType],
		A.[DataAsofDate],
		A.[EmployerIdentificationNumber],
		A.[CeridianClientNumber],
		A.[Filler6],
		A.[GroupNumber],
		A.[PayPeriod],
		A.[DivisionCode],
		A.[ActivePlanYear],
		A.[IBCCode],
		A.[EmployerMappingCode],
		A.[SocialSecurityNumber],
		A.[PlanElectionCode],
		A.[EmployeeGroupCode],
		A.[UnionIdentifier],
		A.[BarterCode],
		A.[ExplanationOfBenefits],
		A.[EmployeeNumber],
		A.[LastName],
		A.[FirstName],
		A.[MIddleInitial],
		A.[StreetAddress],
		A.[AddressSuplement],
		A.[City],
		A.[State],
		A.[ZipCode],
		A.[ForeignAddress],
		A.[CountryCode],
		A.[AnnualSalary],
		A.[OfficerOfTheCompany],
		A.[OwnerOfTheCompany],
		A.[OwnerPercentage],
		A.[Sex],
		A.[DateOfBirth],
		A.[DateOfHire],
		A.[EmployeeTerminationDate],
		A.[BenefitEligibilityCode],
		A.[InitialBenefitEffectiveDate],
		A.[CurrentBenefitEffectiveDate],
		A.[BenefitTerminationDate],
		A.[EmployeePayCycle],
		A.[ContributionCode],
		A.[AnnualEmployerCreditGoalAmount],
		A.[EmployerCreditAmount],
		A.[AnnualEmployeePreTaxGoalAmount],
		A.[EmployeePreTaxAmount],
		A.[AnnualEmployeeAfterTaxGoalAmount],
		A.[EmployeeAfterTaxAmount],
		A.[ProductsID],
		A.[OptionsID],
		A.[ErrorFlag],
		'TERMD' AS [ActionFlag] 
FROM	ArchiveDataOutCeridianFSASubscriber A
		LEFT JOIN DataOutCeridianFSASubscriber D on A.SocialSecurityNumber = D.SocialSecurityNumber
												AND A.mapEmployersID = D.mapEmployersID
												AND	A.mapJobsID = D.mapJobsID
												AND	A.ProductsID = D.ProductsID
WHERE	A.mapEmployersID = @intEmployersID
AND		A.mapJobsID = @intJobsID
AND		D.mapEmployersID IS NULL

/*
UPDATE	A
SET		ActionFlag = 'TERMD'
FROM	ArchiveDataOutCeridianFSASubscriber A
		LEFT JOIN DataOutCeridianFSASubscriber D on A.SocialSecurityNumber = D.SocialSecurityNumber
												AND A.mapEmployersID = D.mapEmployersID
												AND	A.mapJobsID = D.mapJobsID
												AND	A.ProductsID = D.ProductsID
WHERE	A.mapEmployersID = @intEmployersID
AND		A.mapJobsID = @intJobsID
AND		D.mapEmployersID IS NULL
*/

-- Get the CoverageBeginDate
/*
UPDATE	A
SET		BenefitTerminationDate = CONVERT(varchar,DATEADD(d,-1,PC.CoverageBeginDate),112)
FROM	ArchiveDataOutCeridianFSASubscriber A
		INNER JOIN Persons P ON A.SocialSecurityNumber = P.SSN
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
								AND	A.ProductsID = PROD.EmployerKey
WHERE	A.mapEmployersID = @intEmployersID
AND		A.mapJobsID = @intJobsID
AND		A.ActionFlag = 'TERMD'
AND		PROD.EmployerKey = '19'
*/
UPDATE	A
SET		BenefitTerminationDate = CONVERT(varchar,DATEADD(d,-1,PC.CoverageBeginDate),112)
FROM	DataOutCeridianFSASubscriber A
		INNER JOIN Persons P ON SUBSTRING(A.SocialSecurityNumber,1,3) + '-' + SUBSTRING(A.SocialSecurityNumber,4,2) + '-' + SUBSTRING(A.SocialSecurityNumber,6,4) = P.SSN
		INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
		INNER JOIN camProducts PROD ON PC.ProductsID = PROD.ProductsID
								AND	A.ProductsID = PROD.EmployerKey
WHERE	A.mapEmployersID = @intEmployersID
AND		A.mapJobsID = @intJobsID
AND		A.ActionFlag = 'TERMD'

UPDATE	A
SET		BenefitTerminationDate = CONVERT(varchar,GetDate(),112)
FROM	DataOutCeridianFSASubscriber A
WHERE	A.mapJobsID = @intJobsID
AND		A.ActionFlag = 'TERMD'
AND		BenefitTerminationDate IS NULL

--	Update the People that we did not find the BenTermDate
/*
UPDATE	A
SET		ActionFlag = NULL
FROM	ArchiveDataOutCeridianFSASubscriber A
WHERE	A.mapEmployersID = @intEmployersID
AND		A.mapJobsID = @intJobsID
AND		CAST(BenefitTerminationDate as int) = 0
*/
DELETE	
FROM	DataOutCeridianFSASubscriber
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID
AND		CAST(BenefitTerminationDate as int) = 0
AND		ActionFlag = 'TERMD'

--Anyone that has a BenTermDate < BenEffDate, set to the EffDate
/*
UPDATE	A
SET		BenefitTerminationDate = CurrentBenefitEffectiveDate
FROM	ArchiveDataOutCeridianFSASubscriber A
WHERE	A.mapEmployersID = @intEmployersID
AND		A.mapJobsID = @intJobsID
AND		CAST(BenefitTerminationDate as int) <  CAST(CurrentBenefitEffectiveDate as int)
*/

UPDATE	A
SET		BenefitTerminationDate = CurrentBenefitEffectiveDate
FROM	DataOutCeridianFSASubscriber A
WHERE	A.mapEmployersID = @intEmployersID
AND		A.mapJobsID = @intJobsID
AND		CAST(BenefitTerminationDate as int) <  CAST(CurrentBenefitEffectiveDate as int)
AND		A.ActionFlag = 'TERMD'

-- Insert those records back to the DataOut Table
/*
INSERT 	INTO
		DataOutCeridianFSASubscriber 
SELECT	[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsCoverageID],
		[PersonsMapperID],
		[FileTypeIdentifier],
		[DataType],
		[DataAsofDate],
		[EmployerIdentificationNumber],
		[CeridianClientNumber],
		[Filler6],
		[GroupNumber],
		[PayPeriod],
		[DivisionCode],
		[ActivePlanYear],
		[IBCCode],
		[EmployerMappingCode],
		[SocialSecurityNumber],
		[PlanElectionCode],
		[EmployeeGroupCode],
		[UnionIdentifier],
		[BarterCode],
		[ExplanationOfBenefits],
		[EmployeeNumber],
		[LastName],
		[FirstName],
		[MIddleInitial],
		[StreetAddress],
		[AddressSuplement],
		[City],
		[State],
		[ZipCode],
		[ForeignAddress],
		[CountryCode],
		[AnnualSalary],
		[OfficerOfTheCompany],
		[OwnerOfTheCompany],
		[OwnerPercentage],
		[Sex],
		[DateOfBirth],
		[DateOfHire],
		[EmployeeTerminationDate],
		[BenefitEligibilityCode],
		[InitialBenefitEffectiveDate],
		[CurrentBenefitEffectiveDate],
		[BenefitTerminationDate],
		[EmployeePayCycle],
		[ContributionCode],
		[AnnualEmployerCreditGoalAmount],
		[EmployerCreditAmount],
		[AnnualEmployeePreTaxGoalAmount],
		[EmployeePreTaxAmount],
		[AnnualEmployeeAfterTaxGoalAmount],
		[EmployeeAfterTaxAmount],
		[ProductsID],
		[OptionsID],
		[ErrorFlag],
		[ActionFlag] 
FROM	ArchiveDataOutCeridianFSASubscriber
WHERE	ActionFlag = 'TERMD'
*/

--Do Not Perform this section if We are in TEST MODE
IF @intTestMode = 0
BEGIN
	
	-- Purge the Archive Table
	DELETE FROM ArchiveDataOutCeridianFSASubscriber
	
	-- Insert the current Data into the Archive Table
	INSERT 	INTO 
			ArchiveDataOutCeridianFSASubscriber
	SELECT	*
	FROM	DataOutCeridianFSASubscriber
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	AND		ActionFlag IS NULL
	AND		ErrorFlag IS NULL
	
	-- Move the items to the Archive Table
	INSERT 	INTO 
			ArchiveDataOutCeridianFSASubscriberHistory 
	SELECT 	* 
	FROM 	DataOutCeridianFSASubscriber 
	WHERE 	CAST(EmployeeTerminationDate as int) > 0
	AND 	(ErrorFlag IS NULL OR ErrorFlag <> 1)
	AND 	mapEmployersID = @intEmployersID
	AND 	mapJobsID = @intJobsID
	
END

/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Trailer  ******
**********************/

DECLARE Csr CURSOR FAST_FORWARD FOR
SELECT	DISTINCT 
		DivisionCode, 
		PlanElectionCode
FROM	DataOutCeridianFSASubscriber
WHERE	mapJobsID = @intJobsID
AND 	(
			ErrorFlag IS NULL 
		OR 	ErrorFlag <= 0
		)

DECLARE	@varDivCode varchar(50)
DECLARE	@varPlan	varchar(50)

SET NOCOUNT ON
OPEN Csr
FETCH NEXT FROM Csr INTO @varDivCode, @varPlan
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN

	--Get Counts of the Records
	SELECT 	@intCount = ISNULL(Count(*),0)
	FROM 	DataOutCeridianFSASubscriber
	WHERE 	mapJobsID = @intJobsID
	AND 	PlanElectionCode = @varPlan
	AND		DivisionCode = @varDivCode
	AND 	(
				ErrorFlag IS NULL 
			OR 	ErrorFlag <= 0
			)

	SELECT 	@intTotalAmount = ISNULL(Sum(CAST(AnnualEmployeePreTaxGoalAmount as int)),0)
	FROM 	DataOutCeridianFSASubscriber
	WHERE 	mapJobsID = @intJobsID
	AND 	PlanElectionCode = @varPlan
	AND		DivisionCode = @varDivCode
	AND 	AnnualEmployeePreTaxGoalAmount IS NOT NULL
	AND 	(
				ErrorFlag IS NULL 
			OR 	ErrorFlag <= 0
			)



	--Insert the new Trailer
	INSERT INTO DataOutCeridianFSATrailer
			([mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DivisionCode],
			[ActivePlanYear],
			[PlanElectionCode],
			[ItemCount],
			[AnnualEmployeePreTaxAmountTotal])
		VALUES
			(@intEmployersID,
			@intJobsID,
			@intLogLoadID,
			--SUBSTRING(CONVERT(varchar, Cast(GetDate() as datetime),1),7,2),
			@varDivCode,
			@varPlanYear,
			@varPlan,
			CAST(@intCount as varchar),
			CAST(@intTotalAmount as varchar))


    END
    FETCH NEXT FROM Csr INTO @varDivCode, @varPlan
    
END
CLOSE Csr
DEALLOCATE Csr

/*************************************************************************
BUSINESS RULES
*************************************************************************/
UPDATE	DataOutCeridianFSASubscriber
SET		EmployeePayCycle = 'B'
WHERE	mapJobsID = @intJobsID

exec sp_br_ZeroPad	@intEmployersID, @intJobsID
	
/*************************************************************************
CONVERSION
*************************************************************************/
--Do the Trailer Record
exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutCeridianFSATrailer'


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE mapFileLoadLog 
SET CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE mapFileLoadLogID = @intLogLoadID	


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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
