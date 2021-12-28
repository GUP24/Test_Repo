CREATE PROCEDURE stage.sp_Interface_MaryKay_C07_Unum_ESO
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do an Annual Production Letter pull to ESO for MKI

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		09/07/2005

History:	Richard W Collins		09/07/2005	Created

			Thuy Bui				09/21/2005	Document Revision # 2005.07
												Created By: Eric Vaughn
												On: 09/20/2005
												Details: Updated Field #4 with new logic and updated Inclusion/Exclusion 
												Criteria to not exclude class 98 & 99 anymore.

			Thuy Bui				09/23/2005	Document Revision # 2005.08
												Created By: Deirdre Dwane
												On: 09/23/2005
												Details: Field #4 added logic regarding having coverage in 2005 - And 
												Coverage-end-date greater than 12/31/2004 OR NULL
Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 65
SET			@intJobsID 		= 742

exec 	dbo.sp_Interface_MaryKay_C07_Unum_ESO 	@intEmployersID, @intJobsID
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

	SET 	@intEmployersID 	= 65
	SET 	@intJobsID 			= 742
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
		SET		@intError = 1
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
		SET		@intError = 2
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
		SET		@intError = 3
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
		SET		@intError = 4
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
		SET		@intError = 5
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

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
BUSINESS RULE
*************************************************************************/


/*************************************************************************
Update Current Life Volume for those members with Product 13
*************************************************************************/
UPDATE	DO
SET		DO.[EEBasicLifeVolume] = PC.[Volume]
FROM	DataOutMaryKayC07UnumESO DO
		INNER JOIN	PersonCoverage50 PC ON 	DO.[mapJobsID] = PC.[mapJobsID]
										AND	DO.[PersonsID] = PC.[PersonsID]
		INNER JOIN camProducts AS PROD	ON  PROD.[EmployersID] = PC.[EmployersID]
										AND PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT	ON  OPT.[EmployersID] = PC.[EmployersID]
										AND OPT.[ProductsID] = PC.[ProductsID]
										AND OPT.[OptionsID] = PC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '13'
AND		OPT.OptOutFlag = 0


/*************************************************************************
		EventIndicator
		If OrgField1 is null, assume it is E and send one of those codes (M1 or M3) depending on the Salary4Value.
		
		For BAFF Product 13, Option 1-6 and Salary4Value < 48k
		And Coverage-end-date greater than 12/31/2004 OR NULL
		M1=OrgField1=E
		M2=OrgField1=S

		For BAFF Product 13, Option 7, or anyone without Product 13, and Salary4Value < 48k
		M3=OrgField1=E
		M4=OrgField1=S
*************************************************************************/
UPDATE	DO
SET		[EventIndicator] = 
			CASE
				WHEN DO.[EventIndicator] = 'E' THEN 'M1'
				ELSE 'M2'
			END,
		[ProductBAFFCode] = PROD.[EmployerKey]
FROM	DataOutMaryKayC07UnumESO DO
		INNER JOIN	PersonCoverage50 PC 		ON 	DO.[mapJobsID] 		= 	PC.[mapJobsID]
												AND	DO.[PersonsID] 		= 	PC.[PersonsID]
												AND	(
														PC.[CoverageEndDate] IS NULL 	OR
														CAST(PC.[CoverageEndDate] AS datetime) > CAST('12/31/2004' AS datetime)
													)
		INNER JOIN camProducts AS PROD			ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
												AND PROD.[ProductsID] 	= 	PC.[ProductsID]
												AND	PROD.[EmployerKey] 	= 	'13'
		INNER JOIN camOptions AS OPT			ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
												AND OPT.[ProductsID] 	= 	PC.[ProductsID]
												AND OPT.[OptionsID] 	= 	PC.[OptionsID]
												AND	OPT.[EmployerKey]	IN	('1', '2', '3', '4', '5', '6')
WHERE	DO.[mapJobsID] = @intJobsID
AND		CAST(DO.[MiscField1] AS decimal(18, 2)) < CAST(48000 AS decimal(18, 2))



UPDATE	DO
SET		[EventIndicator] = 
			CASE
				WHEN DO.[AdditionalInformation] = 'E' THEN 'M3'
				ELSE 'M4'
			END
FROM	DataOutMaryKayC07UnumESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		CAST(DO.[MiscField1] AS decimal(18, 2)) < CAST(48000 AS decimal(18, 2))
AND		DO.[ProductBAFFCode] IS NULL


EXEC sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'DataOutMaryKayC07UnumESO', 'EEBasicLifeVolume'
EXEC sp_br_RoundToWholeNumber @intEmployersID, @intJobsID, 'DataOutMaryKayC07UnumESO', 'MiscField1'


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		*/
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
	END
	

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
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

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
