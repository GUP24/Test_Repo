CREATE PROCEDURE stage.sp_Interface_Northside_C12_Humana_BasicLife
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for CUTX P01 Payroll

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				11/12/2003

History:	Thuy Bui				11/12/2003	Created
			Thuy Bui				12/29/2003	Modified
												Version 2004.1 12/18/2003
												Change Benefit ID default 
												Some dates s/b the greater of ProductPlanStartDate and date
			Thuy Bui				01/27/2004	Modified
												Version 2004.2
												PrimaryBeneficiarySocialSecurityNumber s/b blank
			Thuy Bui				02/11/2004	Modified
												Version 2004.3
												PrimaryBeneficiarySocialSecurityNumber now is FN + ' ' + MN + ' ' + LN

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 24
SET		@intJobsID 		= 439

exec 	dbo.sp_Interface_Northside_C12_Humana_BasicLife @intEmployersID, 
														@intJobsID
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

DECLARE	@varTableName			varchar(100)

DECLARE	@dtProductPlanStartDate	datetime

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 439
*/

SET NOCOUNT ON

SET	@varTableName = 'DataOutNorthsideC12HumanaBasicLife'

SELECT	@dtProductPlanStartDate = [ProductPlanStartDate]
FROM	camProducts
WHERE	[EmployerKey] = '1'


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
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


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
									@intCampusEmployersID,
									0	--Include Pending Records from the App Table


--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
/*
exec sp_DATAOUT_Northside_C12_Humana_BasicLife	@intEmployersID, 
												@intJobsID,
												@intLogLoadID
*/
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END

/*
UPDATE	DO
SET		[TransactionType] = 
			CASE
				WHEN [ActionFlag] IN ('I', 'N') THEN 'A'
				WHEN [ActionFlag] IN ('C') 		THEN 'C'
				WHEN [ActionFlag] IN ('T') 		THEN 'T'
				ELSE [TransactionType]
			END
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
WHERE	[mapJobsID] = @intJobsID
*/

UPDATE	DO
SET		[MemberZipCodePlus] = 
			CASE
				WHEN LEN([MemberZipCode]) = 10 THEN RIGHT([MemberZipCode], 4)
				ELSE Null
			END
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[PCPNewPatientIndicator] = 
			CASE
				WHEN [ActionFlag] = 'N' THEN 'Y'
				ELSE 'N'
			END
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[PrimaryBeneficiarySocialSecurityNumber] 	= Null,
		[PrimaryBeneficiaryFirstName] 				= D.[FirstName],
		[PrimaryBeneficiaryMiddleName] 				= D.[MiddleName],
		[PrimaryBeneficiaryLastName] 				= D.[LastName],
		[PrimaryBeneficiaryStreet] 					= D.[Address],
		[PrimaryBeneficiaryCityName] 				= D.[City],
		[PrimaryBeneficiaryState] 					= D.[State],
		[PrimaryBeneficiaryZipCode] 				= D.[Zip],
		[PrimaryBeneficiaryZipCodePlus] = 
			CASE
				WHEN LEN(D.[Zip]) = 10 THEN RIGHT(D.[Zip], 4)
				ELSE Null
			END
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
		INNER JOIN Dependents50 AS D
			ON 	D.[MapperID] 		= DO.[DependentsMapperID]
			AND D.[IsBeneficiary] 	IN  (1, 3)
		INNER JOIN BeneficiaryCoveragePercents50 AS BCP
			ON	BCP.[DependentsID] 	= D.[DependentsID]
			AND	BCP.[ProductsID] 	= DO.[CampusProductsID]
			AND BCP.[IsPrimary] 	= 0
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[SecondaryBeneficiarySocialSecurityNumber] 	= Null,
		[SecondaryBeneficiaryFirstName] 			= D.[FirstName],
		[SecondaryBeneficiaryMiddleName] 			= D.[MiddleName],
		[SecondaryBeneficiaryLastName] 				= D.[LastName],
		[SecondaryBeneficiaryStreet] 				= D.[Address],
		[SecondaryBeneficiaryCityName] 				= D.[City],
		[SecondaryBeneficiaryState] 				= D.[State],
		[SecondaryBeneficiaryZipCode] 				= D.[Zip],
		[SecondaryBeneficiaryZipCodePlus] = 
			CASE
				WHEN LEN(D.[Zip]) = 10 THEN RIGHT(D.[Zip], 4)
				ELSE Null
			END
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
		INNER JOIN Dependents50 AS D
			ON 	D.[MapperID] 		= DO.[DependentsMapperID]
			AND D.[IsBeneficiary] 	IN  (1, 3)
		INNER JOIN BeneficiaryCoveragePercents50 AS BCP
			ON	BCP.[DependentsID] 	= D.[DependentsID]
			AND	BCP.[ProductsID] 	= DO.[CampusProductsID]
			AND BCP.[IsPrimary] 	= 1
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[MemberEnrollmentEventCode] = 'NH'
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[eeEventID] = 1


UPDATE	DO
SET		[MemberEnrollmentEventCode] = 'RH'
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
		INNER JOIN ArchiveDataOutNorthsideC12HumanaBasicLife AS ADO
			ON	ADO.[MapperID]			=	DO.[MapperID]
			AND	ADO.[ProductBAFFCode]	= 	DO.[ProductBAFFCode]
			AND	ADO.[eePersonStatusID] 	!= 	DO.[eePersonStatusID]
			AND	ADO.[DateOfHire] 		!= 	DO.[DateOfHire]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[eePersonStatusID] = 14
AND		ADO.[eePersonStatusID] = 1


UPDATE	DO
SET		[BenefitTerminationReason] = 'GR'
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[BenefitTerminationDate] IS NOT NULL


UPDATE	DO
SET		[DateOfEligibility] 		= [dbo].[mapMaxDate](
															CAST([DateOfEligibility] AS datetime), 
															@dtProductPlanStartDate
														),
		[CategoryEffectiveDate] 	= [dbo].[mapMaxDate](
															CAST([CategoryEffectiveDate] AS datetime), 
															@dtProductPlanStartDate
														),
		[BenefitEffectiveDate] 		= [dbo].[mapMaxDate](	CAST([BenefitEffectiveDate] AS datetime), 
															@dtProductPlanStartDate
														),
		[MemberEnrollmentEventDate]	= [dbo].[mapMaxDate](
															CAST([MemberEnrollmentEventDate] AS datetime), 
															@dtProductPlanStartDate
														),
		[CoverageTypeEffectiveDate]	= [dbo].[mapMaxDate](
															CAST([CoverageTypeEffectiveDate] AS datetime), 
															@dtProductPlanStartDate
														)
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
		MemberEnrollmentEventDate
*************************************************************************/
UPDATE	DO
SET		[MemberEnrollmentEventDate] = NULL
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MemberEnrollmentEventCode] IS NULL


/*************************************************************************
		PrimaryBeneficiarySocialSecurityNumber
*************************************************************************/
UPDATE	DO
SET		[PrimaryBeneficiarySocialSecurityNumber] = 
			[PrimaryBeneficiaryFirstName] + 
			' ' +
			ISNULL([PrimaryBeneficiaryMiddleName], '') +
			' ' +
			[PrimaryBeneficiaryLastName]
FROM	DataOutNorthsideC12HumanaBasicLife AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'FileCreationDate', 		102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'FileCreationTime', 		108
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TransactionCreationDate', 	102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TransactionCreationTime', 	108
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MemberDateOfBirth', 		102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfEligibility', 		102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfTermination', 		102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CategoryEffectiveDate', 	102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'BenefitEffectiveDate', 	102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MemberEnrollmentEventDate',102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'BenefitTerminationDate',	102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageTypeEffectiveDate',102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageTypeTerminationDate',102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MemberHomeAddressEffectiveDate',102
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DateOfHire',				102


EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'FileCreationDate', 		'.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'FileCreationTime', 		':', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'TransactionCreationDate', 	'.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'TransactionCreationTime', 	':', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'SubscriberID', 			'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'SubscriberSocSecNum', 		'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MemberID', 				'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MemberSocSecNum', 			'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MemberDateOfBirth', 		'.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'DateOfEligibility', 		'.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'DateOfTermination', 		'.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CategoryEffectiveDate', 	'.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'BenefitEffectiveDate', 	'.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MemberEnrollmentEventDate', '.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'BenefitTerminationDate', 	'.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CoverageTypeEffectiveDate', '.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CoverageTypeTerminationDate', '.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MemberHomeAddressEffectiveDate', '.', '-'
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'DateOfHire', 				'.', '-'


-- EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'PrimaryBeneficiarySocialSecurityNumber', 	'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'SecondaryBeneficiarySocialSecurityNumber', '-', ''


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Northside_C12_Humana_BasicLife	@intEmployersID, 
														@intJobsID, 
														@intTestMode, 
														@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	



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
