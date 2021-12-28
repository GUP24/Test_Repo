CREATE PROCEDURE stage.sp_Interface_Northside_C06_Pending_EOI_Life_UP
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS


/******************************************************************
Purpose :	This Proc will do a pending EOI pull on UP Life for NISD

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		09/06/2005

History:	Richard W Collins		09/06/2005		Created

			Thuy Bui				09/26/2005		Nuchada Prypriroonrojn <nprypiroonrojn>, 9/26/2005:  
													Please make the following changes:
														1) field # 23 Salary Mode default to "1"
														2) Salary and Volume fields must be the whole dolloar amount - remove the last two digits. i.e. volume = $12,345.05, then send 12345.
														3) Only include active employees who have the volume in pending not EQ 0.00. If volume in pending = 0, then do not include in the file.
														4) If the volume in current table = 0.00, then send "0" in this field.
														The ISD has been updated.
			
			Thuy Bui				12/15/2005		TD #780
													Nuchada Prypriroonrojn <nprypiroonrojn>, 12/15/2005: 
													There is no Cov End Date on spec. Please do not send terms. The file 
													should only pull active employees.
Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@intJobsID		int

SET 		@intEmployersID	= 24
SET			@intJobsID 		= 741

exec 	dbo.sp_Interface_Northside_C06_Pending_EOI_Life_UP 	@intEmployersID, @intJobsID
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
	
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= 741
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
									@intCampusEmployersID,
									1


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
	Set Pending Volume
*************************************************************************/
UPDATE	DO
SET		[EEVoluntaryLifeRequestedVolume] = ISNULL(PC.[Volume], '0')
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PendingPersCoverage50 PC
			ON	DO.[mapJobsID] = PC.[mapJobsID]
			AND	DO.[PersonsID] = PC.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PC.[ProofDocument] = 'Evidence of Insurability'
AND		PROD.[EmployerKey] = '14'
AND		OPT.[OptOutFlag] = 0


/*************************************************************************
	Set Current Volume
*************************************************************************/
UPDATE	DO
SET		[EEVoluntaryLifeCurrentVolume] = ISNULL(PC.[Volume], '0')
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PersonCoverage50 PC
			ON	DO.[mapJobsID] = PC.[mapJobsID]
			AND	DO.[PersonsID] = PC.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] = PC.[EmployersID]
			AND PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] = PC.[EmployersID]
			AND OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] = '14'
AND		OPT.[OptOutFlag] = 0


UPDATE	DO
SET		[EEVoluntaryLifeCurrentVolume] 		= 	ISNULL(DO.[EEVoluntaryLifeCurrentVolume], '0'),
		[EEVoluntaryLifeRequestedVolume] 	= 	ISNULL(DO.[EEVoluntaryLifeRequestedVolume], '0')
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
WHERE 	DO.[mapJobsID] = @intJobsID


/*************************************************************************
	Calculate Amount to be underwriten
*************************************************************************/
UPDATE	DO
SET		DO.[EEVoluntaryLifeAmttobeUnderwritten] = Cast(Cast(DO.[EEVoluntaryLifeRequestedVolume] as float) - Cast(DO.[EEVoluntaryLifeCurrentVolume] as float) as varchar)
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
WHERE 	DO.[mapJobsID] = @intJobsID


/*************************************************************************
	Set SP Pending Volume
*************************************************************************/
UPDATE	DO
SET		[SPVoluntaryLifeRequestedVolume] = ISNULL(PC.[Volume], '0')
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PendingPersCoverage50 PC	ON	DO.[mapJobsID] 		= 	PC.[mapJobsID]
											AND	DO.[PersonsID] 		= 	PC.[PersonsID]
											AND	PC.[ProofDocument] 	= 	'Evidence of Insurability'
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	= 	'16'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag] 	= 	0
WHERE 	DO.[mapJobsID] = @intJobsID


/*************************************************************************
	Set SP Current Volume
*************************************************************************/
UPDATE	DO
SET		[SPVoluntaryLifeCurrentVolume] = ISNULL(PC.[Volume], '0')
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PersonCoverage50 PC		ON	DO.[mapJobsID] 		= 	PC.[mapJobsID]
											AND	DO.[PersonsID] 		= 	PC.[PersonsID]
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	= 	'16'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag] 	= 	0
WHERE 	DO.[mapJobsID] = @intJobsID


/*************************************************************************
	Calculate SP Amount to be underwriten
*************************************************************************/
UPDATE	DO
SET		[SPVoluntaryLifeAmttobeUnderwritten] = 
			CAST(
					CAST(ISNULL(DO.[SPVoluntaryLifeRequestedVolume], 0) as float) - 
					CAST(ISNULL(DO.[SPVoluntaryLifeCurrentVolume], 0) 	as float) 
						as varchar
					)
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(
			DO.[SPVoluntaryLifeRequestedVolume] IS NOT NULL OR
			DO.[SPVoluntaryLifeCurrentVolume] IS NOT NULL 
		)


/*************************************************************************
	Set CH Pending Volume
*************************************************************************/
UPDATE	DO
SET		[CHVoluntaryLifeRequestedVolume] = ISNULL(PC.[Volume], '0')
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PendingPersCoverage50 PC	ON	DO.[mapJobsID] 		= 	PC.[mapJobsID]
											AND	DO.[PersonsID] 		= 	PC.[PersonsID]
											AND	PC.[ProofDocument] 	= 	'Evidence of Insurability'
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	= 	'18'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag] 	= 	0
WHERE 	DO.[mapJobsID] = @intJobsID


/*************************************************************************
	Set CH Current Volume
*************************************************************************/
UPDATE	DO
SET		[CHVoluntaryLifeCurrentVolume] = ISNULL(PC.[Volume], '0')
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PersonCoverage50 PC		ON	DO.[mapJobsID] 		= 	PC.[mapJobsID]
											AND	DO.[PersonsID] 		= 	PC.[PersonsID]
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	= 	'18'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag] 	= 	0
WHERE 	DO.[mapJobsID] = @intJobsID



/*************************************************************************
	Calculate CH Amount to be underwriten
*************************************************************************/
UPDATE	DO
SET		[CHVoluntaryLifeAmttobeUnderwritten] = 
			CAST(
					CAST(ISNULL(DO.[CHVoluntaryLifeRequestedVolume], 0) as float) - 
					CAST(ISNULL(DO.[CHVoluntaryLifeCurrentVolume], 0) 	as float) 
						as varchar
					)
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		(
			DO.[CHVoluntaryLifeRequestedVolume] IS NOT NULL OR
			DO.[CHVoluntaryLifeCurrentVolume] IS NOT NULL 
		)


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
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EEBirthDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EEHireDate',	101


EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EESalary'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EEVoluntaryLifeCurrentVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EEVoluntaryLifeRequestedVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EEVoluntaryLifeAmttobeUnderwritten'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'SPVoluntaryLifeCurrentVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'SPVoluntaryLifeRequestedVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'SPVoluntaryLifeAmttobeUnderwritten'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'CHVoluntaryLifeCurrentVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'CHVoluntaryLifeRequestedVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'CHVoluntaryLifeAmttobeUnderwritten'


/***********************************************************
		EEVoluntaryLifeCurrentVolume
		3) Only include active employees who have the volume in pending not EQ 0.00. 
		If volume in pending = 0, then do not include in the file.
***********************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID
AND		CAST([EEVoluntaryLifeRequestedVolume] AS decimal(18, 2)) = CAST(0 AS decimal(18, 2))


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
				Set Coverage End Date for termed records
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
						Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/							
	END
	

/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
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
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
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
