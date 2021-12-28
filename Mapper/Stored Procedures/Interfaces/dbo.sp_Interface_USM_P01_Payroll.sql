CREATE PROCEDURE stage.sp_Interface_USM_P01_Payroll
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)


AS


/******************************************************************
Purpose :	This Proc will do a 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		01/19/2006

History:	Thuy Bui		02/14/2006		TD #1084

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 84
SET		@intJobsID 		= 833

exec 	dbo.sp_Interface_USM_P01_Payroll 	@intEmployersID, 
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

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 84
	SET 	@intJobsID 			= 833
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
EXEC sp_br_DynamicMapping			@intEmployersID, 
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
		If CoverageEndDate is null: PayPeriodCostPost 
		If CoverageEndDate is not null: Send all zeros
		Format 9(5)V99 with leading zeros.
*************************************************************************/
UPDATE	DO
SET		[Cost14]	=	
			CASE
				WHEN PC.[CoverageEndDate] IS NULL THEN CAST( PC.[PayPeriodCostPost] AS varchar )
				ELSE DO.[Cost14]
			END,
		[CoverageEndDate14] = PC.[CoverageEndDate]
FROM	DataOutUSMP01Life AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	=	'14'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '63'


UPDATE	DO
SET		[Cost16]	=	
			CASE
				WHEN PC.[CoverageEndDate] IS NULL THEN CAST( PC.[PayPeriodCostPost] AS varchar )
				ELSE DO.[Cost16]
			END,
		[CoverageEndDate16] = PC.[CoverageEndDate]
FROM	DataOutUSMP01Life AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	=	'16'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '63'


UPDATE	DO
SET		[Cost18]	=	
			CASE
				WHEN PC.[CoverageEndDate] IS NULL THEN CAST( PC.[PayPeriodCostPost] AS varchar )
				ELSE DO.[Cost18]
			END,
		[CoverageEndDate18] = PC.[CoverageEndDate]
FROM	DataOutUSMP01Life AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	=	'18'
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '63'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 13
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutUSMP01Life', 	'SSN'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutUSMP01LTD', 	'SSN'


/*************************************************************************
		If CoverageEndDate is null: PayPeriodCostPost 
		If CoverageEndDate is not null: Send all zeros
		Format 9(5)V99 with leading zeros.
*************************************************************************/
UPDATE	DO
SET		[Cost]	=	'0'
FROM	DataOutUSMP01LTD AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '6'
AND		DO.[CoverageEndDate] IS NOT NULL


UPDATE	DO
SET		[Cost]	=	CAST(
							CAST( (	CAST(DO.[Cost14] AS float) + 
									CAST(DO.[Cost16] AS float) + 
									CAST(DO.[Cost18] AS float)
									) AS decimal(18, 2)
								) AS varchar
						)
FROM	DataOutUSMP01Life AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '63'


EXEC sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutUSMP01Life', 	'Cost',	'.', ''
EXEC sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutUSMP01LTD', 	'Cost', '.', ''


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
											@vcAdditionalClause	= 
												'
													AND ISNULL(A.[AdditionalInformation], '''')	=	ISNULL(B.[AdditionalInformation], '''')
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutUSMP01LTD',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '6',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		UPDATE	DO
		SET		[Cost14] = '0',
				[CoverageEndDate14] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutUSMP01Life AS DO
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND	PROD.[EmployerKey] 	=	'14'
				INNER JOIN camOptions AS OPT 		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND	OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] 					= 	@intJobsID
		AND		ISNULL(DO.[ActionFlag], '''') 	= 	'T'


		UPDATE	DO
		SET		[Cost16] = '0',
				[CoverageEndDate16] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutUSMP01Life AS DO
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND	PROD.[EmployerKey] 	=	'16'
				INNER JOIN camOptions AS OPT 		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND	OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] 					= 	@intJobsID
		AND		ISNULL(DO.[ActionFlag], '''') 	= 	'T'


		UPDATE	DO
		SET		[Cost18] = '0',
				[CoverageEndDate18] = ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))
		FROM	DataOutUSMP01Life AS DO
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND	PC.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN camProducts AS PROD 		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
													AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
													AND	PROD.[EmployerKey] 	=	'18'
				INNER JOIN camOptions AS OPT 		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
													AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
													AND	OPT.[OptOutFlag] 	= 	1
		WHERE	DO.[mapJobsID] 					= 	@intJobsID
		AND		ISNULL(DO.[ActionFlag], '') 	= 	'T'


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
	END
	

/*************************************************************************
		If CoverageEndDate is null: PayPeriodCostPost 
		If CoverageEndDate is not null: Send all zeros
		Format 9(5)V99 with leading zeros.
*************************************************************************/
UPDATE	DO
SET		[Cost]	=	'0'
FROM	DataOutUSMP01LTD AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '6'
AND		DO.[CoverageEndDate] IS NOT NULL


UPDATE	DO
SET		[Cost]	=	CAST(
							CAST( (	CAST(DO.[Cost14] AS float) + 
									CAST(DO.[Cost16] AS float) + 
									CAST(DO.[Cost18] AS float)
									) AS decimal(18, 2)
								) AS varchar
						)
FROM	DataOutUSMP01Life AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '63'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 14

		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
		Do not send term - Send term once
**********************************************************************************************/
--	Life
UPDATE	DO
SET		[ErrorFlag] = 98
FROM	DataOutUSMP01Life AS DO
		INNER JOIN ArchiveDataOutUSMP01Life AS ADO 	ON 	ADO.[mapJobsID] = 	DO.[mapJobsID]
													AND	ADO.[MapperID] 	= 	DO.[MapperID]
													AND	CAST(ISNULL(ADO.[Cost], 0) AS float)	=  CAST('0' AS float)
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ErrorFlag]	IS	NULL
AND		CAST(ISNULL(DO.[Cost], 0) AS float)	=  CAST('0' AS float)


--	LTD
EXEC sp_br_DoNotSendTerm	@intJobsID,
							@vcTableName	= 'DataOutUSMP01LTD',
							@vcColumnName	= 'CoverageEndDate',
							@intTimeOrDays	= 1


EXEC sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutUSMP01Life', 	'Cost',	'.', ''
EXEC sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutUSMP01LTD', 	'Cost', '.', ''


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
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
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
			WHEN 13 THEN 'Error There was a Updating Costs.'
			WHEN 14 THEN 'Error There was a Totaling Costs.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
