create procedure stage.sp_Interface_Sapient_C04_Monthly_LifeLTD_Unum_AUDIT
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Sapient C01 Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		08/22/2002

History:	Hung Bui		08/22/2002	Created
			Hung Bui		09/17/2002	Modified
										Changed date format to mm-dd-yyyy (110)
			Hung Bui		04/21/2003	Mofified
										AssignmentDate added to Record Layout in Column BM for 5.0 update
			Hung Bui		06/13/2003	Mofified
										Use ConsolidatedPersCoverage50 table now
			Thuy Bui		10/25/2004	Version 2004.05
										If Benefit Class changes TO 
											BAFF code 3 (PT Ineligible) or 
											6 (Transfer to Foreign Payroll)  or 
											5 (LOA-Unpaid) then IN
			Thuy Bui		11/17/2004	Correct record count in the header table
			Thuy Bui		11/30/2004	Revised by:  Eric Vaughn
										On:  11/29/04
										Details:  Updated record layout to send columns BJ-BK blank and send a value of 
										1000 or blank in column BL depending on which policy number is used on that record.
			Thuy Bui		12/06/2004	Revised by:  Eric Vaughn
										On:  12/06/04
										Details:  Updated record layout to send a value of TE in column AE anytime there’s 
										a term date in AD and none of the other conditions listed for AE are met.
			R.Collins		08/24/2005	Removed TRUNC. and replaced with Delete from
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 18
SET	@intJobsID 			= 229

exec 	sp_Interface_Sapient_C04_Monthly_LifeLTD_Unum_AUDIT @intEmployersID, @intJobsID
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

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 18
	SET 	@intJobsID 			= 229
*/


SET NOCOUNT ON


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


EXEC sp_br_Delete_Duplicate_Pending_Coverage_Records		@intEmployersID, 
															@intJobsID

exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

EXEC sp_br_Consolidate_Pending_And_PersonCoverage_Tables	@intEmployersID,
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
exec sp_DATAOUT_Sapient_C04_Monthly_Life_LTD_Unum	@intEmployersID, 
													@intJobsID,
													@intLogLoadID
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Additonal CONVERSION
		If Benefit Class changes TO 
			BAFF code 3 (PT Ineligible) or 
			6 (Transfer to Foreign Payroll)  or 
			5 (LOA-Unpaid) then IN
*************************************************************************/
/*
UPDATE	DO
SET		[ChildBenefitTerminationReason] = 'IN'
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
									AND	P.[MapperID]		=	DO.[MapperID]
		INNER JOIN camClasses AS C 	ON 	C.[EmployersID]		=	P.[EmployersID]
									AND	C.[eeClassID]		=	P.[eeClassID]
									AND	C.[EmployerKey]		IN	('3', '5', '6')	
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ChildBenefitTerminationDate] IS NOT NULL


UPDATE	DO
SET		[EEBenefitTerminationReason] = 'IN'
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
									AND	P.[MapperID]		=	DO.[MapperID]
		INNER JOIN camClasses AS C 	ON 	C.[EmployersID]		=	P.[EmployersID]
									AND	C.[eeClassID]		=	P.[eeClassID]
									AND	C.[EmployerKey]		IN	('3', '5', '6')	
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EEBenefitTerminationDate] IS NOT NULL
*/

UPDATE	DO
SET		[ReasonForTermination] = 'IN'
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
									AND	P.[MapperID]		=	DO.[MapperID]
		INNER JOIN camClasses AS C 	ON 	C.[EmployersID]		=	P.[EmployersID]
									AND	C.[eeClassID]		=	P.[eeClassID]
									AND	C.[EmployerKey]		IN	('3', '5', '6')	
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[TerminationDate] IS NOT NULL

/*
UPDATE	DO
SET		[SpouseBenefitTerminationReason] = 'IN'
FROM	DataOutSapientC04LifeLTDUnum AS DO
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	DO.[mapJobsID]
									AND	P.[MapperID]		=	DO.[MapperID]
		INNER JOIN camClasses AS C 	ON 	C.[EmployersID]		=	P.[EmployersID]
									AND	C.[eeClassID]		=	P.[eeClassID]
									AND	C.[EmployerKey]		IN	('3', '5', '6')	
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SpouseBenefitTerminationDate] IS NOT NULL
*/

/***********************************************************
		Details:  Updated record layout to send columns BJ-BK blank and send a value of 
		1000 or blank in column BL depending on which policy number is used on that record.
***********************************************************/
UPDATE	DO
SET		[FillerBL] = '1000'
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[PolicyNumber] = '568568'


/***********************************************************
		Revised by:  Eric Vaughn
		On:  12/06/04
		Details:  Updated record layout to send a value of TE in column AE anytime there’s a term date 
		in AD and none of the other conditions listed for AE are met.
***********************************************************/
UPDATE	DO
SET		[ReasonForTermination] = 'TE'
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] 				= 	@intJobsID
AND		DO.[TerminationDate] 		IS 	NOT NULL
AND		DO.[ReasonForTermination] 	IS 	NULL


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'DateOfHire', 						110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'TerminationDate', 				110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEDateOfBirth', 					110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBirthDate', 				110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SignatureDate', 					110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EffectiveDate', 					110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitEffectiveDate', 			110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitQualifyingDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitSignatureDate', 			110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitTerminationDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitEffectiveDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitQualifyingDate', 	110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitSignatureDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitTerminationDate', 	110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitEffectiveDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitQualifyingDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitSignatureDate', 		110
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitTerminationDate', 	110


EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'Salary'
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'EEBenefitSelectionAmount'
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'SpouseBenefitSelectionAmount'
EXEC sp_br_Roundto2Decimal 		@intEmployersID, @intJobsID, 'DataOutSapientC04LifeLTDUnum', 'ChildBenefitSelectionAmount'


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_Sapient_C04_Unum	@intEmployersID, 
											@intJobsID, 
											@intTestMode, 
											@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/***********************************************************
		Eric Vaughn <evaughn>, 3/14/2005: 
		File looks good except it has terminations on it. According to Sharon's note above this should be a full file 
		without terms. I believe she confirmed this with the carrier last week when she was working on this for me. 
		Also, the filename extension should be .xls instead of .sap for this file. I had that changed on the other job 
		but it didn't get copied when you created this new Audit job.

		Please change the query to pull a full audit w/o terms and run a new test file. Thanks.
***********************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutSapientC04LifeLTDUnum AS DO
WHERE	DO.[mapJobsID] 				= 	@intJobsID
AND		DO.[TerminationDate] 		IS 	NOT NULL


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
DELETE FROM DataOutSapientC04LifeLTDUnumHeader

INSERT	INTO DataOutSapientC04LifeLTDUnumHeader	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[HeaderName],
		[RecordCount],
		[ErrorFlag],
		[ActionFlag] 
		)
		(
		SELECT
				@intEmployersID,					-- [mapEmployersID],
				@intJobsID,							-- [mapJobsID],
				@intLogLoadID,						-- [mapFileLoadLogID],
													-- [RecordID],
				Null,								-- [PersonsID],
				Null,								-- [PersonsMapperID],
				Null,								-- [DependentsMapperID],
				'eEnroll1',							-- [HeaderName],
				(
					SELECT 	CAST(COUNT(*) AS varchar)
					FROM 	DataOutSapientC04LifeLTDUnum 
					WHERE 	[mapJobsID] = @intJobsID
					AND 	(
								[ErrorFlag] IS NULL OR 
								[ErrorFlag] <= 0
							) 
					AND 	(ISNULL([ActionFlag], '') NOT LIKE 'T%') 
					AND		[ProcessOrder] = '4'
				),									-- [RecordCount],
				Null,								-- [ErrorFlag],
				Null								-- [ActionFlag] 
		)


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID


--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID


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
