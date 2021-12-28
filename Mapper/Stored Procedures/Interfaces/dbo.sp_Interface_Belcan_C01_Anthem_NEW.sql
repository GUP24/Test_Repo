   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Belcan_C01_Anthem]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Belcan_C01_Anthem]
GO



CREATE PROCEDURE dbo.sp_Interface_Belcan_C01_Anthem
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Belcan C01 Anthem Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		11/11/2002

History:	Hung Bui		11/11/2002	Created
			Hung Bui		01/08/2003	Modified
										Added code according to revision 1.5 & 1.6 
			Hung Bui		01/08/2003	Modified
										Added code according to revision 1.7
										Updated the effective date and coverage tiers logic in record layout 
										(field # 10 and # 20)
			Hung Bui		02/25/2003	Modified
										More code changes according to revision 1.11
										Field 7, 10, 20, 23, 47

			Hung Bui		02/26/2003	Created from scratch
			
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID		= 26
SET	@intJobsID 			= 260

exec 	sp_Interface_Belcan_C01_Anthem @intEmployersID, @intJobsID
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
DECLARE @intRowCount			int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 26
	SET 	@intJobsID 			= 260
*/

SET NOCOUNT ON

SET	@varTableName = 'DataOutBelcanC01AnthemSubscriber'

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

--Move the Data from Campus to ...45 Tables
exec sp_get_Mapper45_Tables			@intEmployersID,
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
exec sp_DATAOUT_Belcan_C01_Anthem	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, @varTableName


-- More conversion logic
-- Set FamilyIndicator for dependent records
-- Coverage Level BAFF = 15, ee + 1
/*
UPDATE	DO
SET		[FamilyIndicator] = 
			CASE
				WHEN [MemberRelationship] IN ('H', 'W') THEN 'B'
				
				ELSE 'D'
			END
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
-- AND		[DependentsMapperID] IS NOT NULL
AND		[eeCoverageLevelsID] = '15'
*/

UPDATE	DO
SET		[FamilyIndicator] = 
			CASE
				WHEN DODS.[PersonsMapperID] IS NULL THEN 'D'
				
				ELSE 'B'
			END
FROM	DataOutBelcanC01AnthemSubscriber AS DO
		LEFT JOIN DataOutBelcanC01AnthemSubscriber AS DODS
			ON 	DODS.[PersonsMapperID] 		= 	DO.[PersonsMapperID]
			AND	DODS.[MemberStatus]			= 	'ACTI'
			AND	DODS.[MemberRelationship]	IN	('H', 'W')
			AND	DODS.[eeCoverageLevelsID] 	= 	DO.[eeCoverageLevelsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[eeCoverageLevelsID] = '15'


-- Set FamilyIndicator to the value of the term dependent first
-- This is because all members could be term
-- Set member's FamilyIndicator to the value of term dependent's FamilyIndicator
/*
UPDATE	DO1
SET		[FamilyIndicator] =	DO2.[FamilyIndicator],
		[MedicalCoverageLevel] = DO2.[MedicalCoverageLevel]
FROM	DataOutBelcanC01AnthemSubscriber AS DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
			ON DO2.[PersonsID] = DO1.[PersonsID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[eeCoverageLevelsID] = '15'
AND		DO1.[MemberRelationShip] = 'M'
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[MemberRelationShip] IN ('S', 'D')					-- Son or Daughter
AND		DO2.[MemberEligibilityType] = 'TM'
*/

-- Set member's FamilyIndicator to the value of term dependent's FamilyIndicator
/*
UPDATE	DO1
SET		[FamilyIndicator] =	DO2.[FamilyIndicator],
		[MedicalCoverageLevel] = DO2.[MedicalCoverageLevel]
FROM	DataOutBelcanC01AnthemSubscriber AS DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
			ON DO2.[PersonsID] = DO1.[PersonsID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[eeCoverageLevelsID] = '15'
AND		DO1.[MemberRelationShip] = 'M'
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[MemberRelationShip] IN ('H', 'W')					-- Husband or Wife
AND		DO2.[MemberEligibilityType] = 'TM'
*/

-- Set FamilyIndicator to the value of the active dependent 
-- Set member's FamilyIndicator to the value of active dependent's non spouse FamilyIndicator
/*
UPDATE	DO1
SET		[FamilyIndicator] =	DO2.[FamilyIndicator],
		[MedicalCoverageLevel] = DO2.[MedicalCoverageLevel]
FROM	DataOutBelcanC01AnthemSubscriber AS DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
			ON DO2.[PersonsID] = DO1.[PersonsID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[eeCoverageLevelsID] = '15'
AND		DO1.[MemberRelationShip] = 'M'
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[MemberRelationShip] IN ('S', 'D')					-- Son or Daughter
AND		DO2.[MemberEligibilityType] IS NULL
*/

-- Set member's FamilyIndicator to the value of active dependent's spouse FamilyIndicator
/*
UPDATE	DO1
SET		[FamilyIndicator] =	DO2.[FamilyIndicator],
		[MedicalCoverageLevel] = DO2.[MedicalCoverageLevel]
FROM	DataOutBelcanC01AnthemSubscriber AS DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
			ON DO2.[PersonsID] = DO1.[PersonsID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[eeCoverageLevelsID] = '15'
AND		DO1.[MemberRelationShip] = 'M'
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[MemberRelationShip] IN ('H', 'W')					-- Husband or Wife
AND		DO2.[MemberEligibilityType] IS NULL
*/

-- Coverage Level BAFF = 5, Family
/*
UPDATE	DO
SET		[FamilyIndicator] = 
			CASE
				WHEN [MemberRelationship] IN ('H', 'W') THEN 'A'
				
				ELSE 'D'
			END
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
-- AND		[DependentsMapperID] IS NOT NULL
AND		[eeCoverageLevelsID] = '5'
*/


UPDATE	DO
SET		[FamilyIndicator] = 
			CASE
				WHEN DODS.[PersonsMapperID] IS NULL THEN 'D'
				
				ELSE 'A'
			END
FROM	DataOutBelcanC01AnthemSubscriber AS DO
		LEFT JOIN DataOutBelcanC01AnthemSubscriber AS DODS
			ON 	DODS.[PersonsMapperID] 		= 	DO.[PersonsMapperID]
			AND	DODS.[MemberStatus]			= 	'ACTI'
			AND	DODS.[MemberRelationship]	IN	('H', 'W')
			AND	DODS.[eeCoverageLevelsID] 	= 	DO.[eeCoverageLevelsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[eeCoverageLevelsID] = '5'


-- Set FamilyIndicator to the value of the term dependent first
-- This is because all members could be term
-- Set member's FamilyIndicator to the value of term dependent's FamilyIndicator
/*
UPDATE	DO1
SET		[FamilyIndicator] =	DO2.[FamilyIndicator],
		[MedicalCoverageLevel] = DO2.[MedicalCoverageLevel]
FROM	DataOutBelcanC01AnthemSubscriber AS DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
			ON DO2.[PersonsID] = DO1.[PersonsID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[eeCoverageLevelsID] = '5'
AND		DO1.[MemberRelationShip] = 'M'
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[MemberRelationShip] IN ('S', 'D')					-- Son or Daughter
AND		DO2.[MemberEligibilityType] = 'TM'
*/

-- Set member's FamilyIndicator to the value of term dependent's FamilyIndicator
/*
UPDATE	DO1
SET		[FamilyIndicator] =	DO2.[FamilyIndicator],
		[MedicalCoverageLevel] = DO2.[MedicalCoverageLevel]
FROM	DataOutBelcanC01AnthemSubscriber AS DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
			ON DO2.[PersonsID] = DO1.[PersonsID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[eeCoverageLevelsID] = '5'
AND		DO1.[MemberRelationShip] = 'M'
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[MemberRelationShip] IN ('H', 'W')					-- Husband or Wife
AND		DO2.[MemberEligibilityType] = 'TM'
*/

-- Set FamilyIndicator to the value of the active dependent 
-- Set member's FamilyIndicator to the value of active dependent's non spouse FamilyIndicator
/*
UPDATE	DO1
SET		[FamilyIndicator] =	DO2.[FamilyIndicator],
		[MedicalCoverageLevel] = DO2.[MedicalCoverageLevel]
FROM	DataOutBelcanC01AnthemSubscriber AS DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
			ON DO2.[PersonsID] = DO1.[PersonsID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[eeCoverageLevelsID] = '5'
AND		DO1.[MemberRelationShip] = 'M'
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[MemberRelationShip] IN ('S', 'D')					-- Son or Daughter
AND		DO2.[MemberEligibilityType] IS NULL
*/

-- Set member's FamilyIndicator to the value of active dependent's spouse FamilyIndicator
/*
UPDATE	DO1
SET		[FamilyIndicator] =	DO2.[FamilyIndicator],
		[MedicalCoverageLevel] = DO2.[MedicalCoverageLevel]
FROM	DataOutBelcanC01AnthemSubscriber AS DO1
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DO2
			ON DO2.[PersonsID] = DO1.[PersonsID]
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] IS NULL
AND		DO1.[eeCoverageLevelsID] = '5'
AND		DO1.[MemberRelationShip] = 'M'
AND		DO2.[ErrorFlag] IS NULL
AND		DO2.[MemberRelationShip] IN ('H', 'W')					-- Husband or Wife
AND		DO2.[MemberEligibilityType] IS NULL
*/

-- Set FamilyIndicator of remaining member records that have not been converted 'C'
/*
UPDATE	DO
SET		[FamilyIndicator] =	'C',								-- Single
		[MedicalCoverageLevel] =	'C'
FROM	DataOutBelcanC01AnthemSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[MemberRelationShip] = 'M'
AND		ISNUMERIC(DO.[FamilyIndicator]) = 1
*/

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'ID'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 'MemberSSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'HireDate',					101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EligibilityDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MemberDateOfBirth',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MemberEligibilityDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageBeginDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageChangeDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CoverageEndDate',			101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'TerminationDate',			101

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'Zip', 				'-', ''
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'HomePhone', 		'-', ''
exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MemberWorkPhone', 	'-', ''


-- Reinstatement
/*
UPDATE	DO
SET		[EligibilityType] = 'RI'
FROM	DataOutBelcanC01AnthemSubscriber AS DO
		INNER JOIN ArchiveDataOutBelcanC01AnthemSubscriberHistory AS ADOH
			ON ADOH.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DependentsMapperID] IS NULL
AND		ADOH.[DependentsMapperID] IS NULL
AND		ADOH.[EligibilityType] = 'TM'
AND		ADOH.[CoverageEndDate] IS NOT NULL
AND		CAST(ADOH.[CoverageBeginDate] AS datetime) != CAST(DO.[CoverageBeginDate] AS datetime)
*/

IF @intTrackChanges = 1 
	exec sp_TrackChanges_Belcan_C01_Anthem_NEW	@intEmployersID, 
												@intJobsID, 
												@intTestMode, 
												@intLogLoadID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


/***********************************************************
		Status field should be consistent for the whole family. 
		This is the status of the active/term subscriber
***********************************************************/
UPDATE	DOD
SET		[Status] = DOS.[Status]
FROM	DataOutBelcanC01AnthemSubscriber AS DOS
		INNER JOIN DataOutBelcanC01AnthemSubscriber AS DOD
			ON 	DOD.[PersonsMapperID] 		= 	DOS.[PersonsMapperID]
			AND	DOD.[MemberRelationShip] 	!= 	'M'							-- Dependent
			AND	DOD.[Status] 				!= 	DOS.[Status] 			
WHERE	DOS.[mapJobsID] = @intJobsID
AND		DOS.[MemberRelationShip] = 'M'										-- Subscriber
AND		DOS.[ErrorFlag] IS NULL 


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
DELETE
FROM	DataOutBelcanC01AnthemHeader
WHERE	mapJobsID = @intJobsID


SELECT	@intRowCount = COUNT(*)
FROM	DataOutBelcanC01AnthemSubscriber
WHERE	mapJobsID = @intJobsID
AND		ErrorFlag IS NULL

INSERT	INTO DataOutBelcanC01AnthemHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [PersonsID],
		-- [PersonsMapperID],
		-- [DependentsMapperID],
		-- [MapperID],
		[CreateDateLabel],
		[CreateDate],
		[NumberOfRows]
		-- [ErrorFlag],
		-- [ActionFlag]
		)
		(
		SELECT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                     -- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				-- [PersonsID],                                                 -- [PersonsID]
				-- [PersonsMapperID],                                           -- [PersonsMapperID]
				-- [DependentsMapperID],                                        -- [DependentsMapperID]
				-- [MapperID],                                                  -- [MapperID]
				'Create Date',                                              	-- [CreateDateLabel]
				GETDATE(),                                                  	-- [CreateDate]
				CAST(@intRowCount AS varchar)                                   -- [NumberOfRows]
				-- Null,                                                    	-- [ErrorFlag]
				-- Null                                                    		-- [ActionFlag]
		)


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanC01AnthemHeader', 'CreateDate', 101


DELETE
FROM	DataOutBelcanC01AnthemTrailer
WHERE	mapJobsID = @intJobsID

INSERT	INTO DataOutBelcanC01AnthemTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		-- [RecordID],
		-- [PersonsID],
		-- [PersonsMapperID],
		-- [DependentsMapperID],
		-- [MapperID],
		[EOF]
		-- [ErrorFlag],
		-- [ActionFlag]
		)
		(
		SELECT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                     -- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				-- [RecordID],                                                  -- [RecordID]
				-- [PersonsID],                                                 -- [PersonsID]
				-- [PersonsMapperID],                                           -- [PersonsMapperID]
				-- [DependentsMapperID],                                        -- [DependentsMapperID]
				-- [MapperID],                                                  -- [MapperID]
				'EOF'                                                          -- [EOF]
				-- [ErrorFlag],                                                 -- [ErrorFlag]
				-- [ActionFlag],                                                -- [ActionFlag]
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
SET 	FileName = NULL
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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
			ELSE 'Unknown error occured!!!!!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

