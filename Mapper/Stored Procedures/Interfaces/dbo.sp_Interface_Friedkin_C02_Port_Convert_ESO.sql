create procedure stage.sp_Interface_Friedkin_C02_Port_Convert_ESO
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do pull a Port/Convert file for Friedkin to ESO

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		01/24/2006		

History:	Richard W Collins		01/24/2006		Created (TD #443)

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 80
SET		@intJobsID 		= 837

exec 	sp_Interface_Friedkin_C02_Port_Convert_ESO 	@intEmployersID, @intJobsID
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
	SET 	@intEmployersID 	= 80
	SET 	@intJobsID 			= 837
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
/*
exec sp_DATAOUT_$							@intEmployersID, 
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
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
		Product 13, Basic Life
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_Life_Volume] 					= 	PC.[Volume],
		[EE_Basic_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Basic_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode13]						=	PROD.[EmployerKey],
		[OptionBAFFCode13]						=	OPT.[EmployerKey]

FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID


/*************************************************************************
		Product 13, Basic AD&D - Use Product Code 7 to hold these values
		since Product 13 is two products and we only have a single ProductBAFFCodexx 
		and OptionBAFFCodexx to hold the results per Product.	
*************************************************************************/
UPDATE	DO
SET		[EE_Basic_ADD_Volume] 					= 	PC.[Volume],
		[EE_Basic_ADD_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Basic_ADD_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode7]						=	PROD.[EmployerKey],
		[OptionBAFFCode7]						=	OPT.[EmployerKey]
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'13'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID

/*************************************************************************
		Product 8, Additional AD&D
*************************************************************************/
UPDATE	DO
SET		[EE_Voluntary_ADD_Current_Volume] 			= 	PC.[Volume],
		[EE_Voluntary_ADD_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Voluntary_ADD_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode8]							=	PROD.[EmployerKey],
		[OptionBAFFCode8]							=	OPT.[EmployerKey],
		[MiscField1]								=	CASE WHEN PC.[eeCoverageLevelsID] = '1' THEN '1'
														     WHEN PC.[eeCoverageLevelsID] = '8' THEN '2'
														END
FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC		ON	PC.[mapJobsID]		=	DO.[mapJobsID]
												AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD		ON	PROD.[EmployersID]	=	PC.[EmployersID]
												AND	PROD.[ProductsID]	=	PC.[ProductsID]
												AND	PROD.[EmployerKey]	=	'8'
		INNER JOIN camOptions		AS OPT		ON	OPT.[EmployersID]	=	PC.[EmployersID]
												AND	OPT.[ProductsID]	=	PC.[ProductsID]
												AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID


/*************************************************************************
		Product 14, Optional Life
*************************************************************************/
UPDATE	DO
SET		[EE_Voluntary_Life_Current_Volume] 			= 	PC.[Volume],
		[EE_Voluntary_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[EE_Voluntary_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode14]							=	PROD.[EmployerKey],
		[OptionBAFFCode14]							=	OPT.[EmployerKey]

FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'14'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID
	

/*************************************************************************
		Product 16, Spouse Life
*************************************************************************/
UPDATE	DO
SET		[SP_Life_Current_Volume] 			= 	PC.[Volume],
		[SP_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[SP_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode16]					=	PROD.[EmployerKey],
		[OptionBAFFCode16]					=	OPT.[EmployerKey]

FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'16'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID



/*************************************************************************
		Product 18, Child Life
*************************************************************************/
UPDATE	DO
SET		[CH_Life_Current_Volume] 			= 	PC.[Volume],
		[CH_Life_Effective_Date] 			= 	PC.[CoverageChangeDate],
		[CH_Life_Loss_of_Coverage_Date] 	= 	PC.[CoverageEndDate],
		[ProductBAFFCode18]					=	PROD.[EmployerKey],
		[OptionBAFFCode18]					=	OPT.[EmployerKey]

FROM	DataOutMaryKayC02UnumESO AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts 		AS PROD	ON	PROD.[EmployersID]	=	PC.[EmployersID]
											AND	PROD.[ProductsID]	=	PC.[ProductsID]
											AND	PROD.[EmployerKey]	=	'18'
		INNER JOIN camOptions		AS OPT	ON	OPT.[EmployersID]	=	PC.[EmployersID]
											AND	OPT.[ProductsID]	=	PC.[ProductsID]
											AND	OPT.[OptionsID]		=	PC.[OptionsID]
WHERE	DO.[mapJobsID] 			= 	@intJobsID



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
		EE_Country
*************************************************************************/
UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [EE_State] = 'FC' THEN [EE_Country]
				ELSE 'USA'
			END
FROM	DataOutMaryKayC02UnumESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	
/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Birth_Date',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Hire_Date',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Termination_Date',						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Loss_of_Coverage_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Effective_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Effective_Date',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Loss_of_Coverage_Date',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Effective_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Loss_of_Coverage_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Loss_of_Coverage_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_ADD_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_ADD_Loss_of_Coverage_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Loss_of_Coverage_Date',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_ADD_Effective_Date',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_ADD_Loss_of_Coverage_Date',			101


EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_Life_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_Life_Current_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Basic_ADD_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Voluntary_ADD_Current_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'SP_Life_Current_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'CH_Life_Current_Volume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutMaryKayC02UnumESO', 'EE_Salary'



/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		/*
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

		*/
		/*********************************************
		Error Out records not meeting requirement for inclusion
		1. Current Employee status is not Terminated or Previous Employee Status is terminated
		2. Previous: Employee had no active Elections 
		3. Person Termination date is prior to 2/1/2006 
		*********************************************/
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutMaryKayC02UnumESO DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]		=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]		=	DO.[PersonsID]
				INNER JOIN	Persons50 P								ON		P.[mapJobsID]		=	DO.[mapJobsID]
																	AND		P.[PersonsID] 		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND
			(
					DO.[eePersonStatusID] != 1
				OR	ISNULL(P.[TerminationDate],cast('1-1-2000' as datetime)) < Cast('2-1-2006' as datetime)
				OR	ADO.[eePersonStatusID] = 1
				OR
						(
								ADO.[OptionBAFFCode13] = '99'
							AND	ADO.[OptionBAFFCode7] = '99'
							AND	ADO.[OptionBAFFCode8] = '99'
							AND	ADO.[OptionBAFFCode14] = '99'
							AND	ADO.[OptionBAFFCode16] = '99'
							AND	ADO.[OptionBAFFCode18] = '99'
						)
				)	
				
				
		UPDATE	DO
		SET		[ErrorFlag] = '2'
		FROM	DataOutMaryKayC02UnumESO DO
				INNER JOIN	Persons50 P								ON		P.[mapJobsID]		=	DO.[mapJobsID]
																	AND		P.[PersonsID] 		=	DO.[PersonsID]		
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(P.[TerminationDate],cast('1-1-2000' as datetime)) < Cast('2-1-2006' as datetime)			
		
		/*********************************************
			Space fill all volume and Coverage Dates for each product which was previously opt-out
		*********************************************/		
		
		/*************************************************************************
			Product 13, Basic Life
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Basic_Life_Volume] 					= 	NULL,
				[EE_Basic_Life_Effective_Date] 			= 	NULL,
				[EE_Basic_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode13]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		

		/*************************************************************************
		Product 13, Basic AD&D - Use Product Code 7 to hold these values
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Basic_ADD_Volume] 					= 	NULL,
				[EE_Basic_ADD_Effective_Date] 			= 	NULL,
				[EE_Basic_ADD_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode7]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		

		/*************************************************************************
				Product 8, Additional AD&D
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Voluntary_ADD_Current_Volume] 			= 	NULL,
				[EE_Voluntary_ADD_Effective_Date] 			= 	NULL,
				[EE_Voluntary_ADD_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode8]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		
		
		
		/*************************************************************************
				Product 14, Optional Life
		*************************************************************************/
		UPDATE	DO
		SET		[EE_Voluntary_Life_Current_Volume] 			= 	NULL,
				[EE_Voluntary_Life_Effective_Date] 			= 	NULL,
				[EE_Voluntary_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode14]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		
		
		
		/*************************************************************************
				Product 16, Spouse Life
		*************************************************************************/
		UPDATE	DO
		SET		[SP_Life_Current_Volume] 			= 	NULL,
				[SP_Life_Effective_Date] 			= 	NULL,
				[SP_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode16]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
		
		

		/*************************************************************************
			Product 18, Child Life
		*************************************************************************/
		UPDATE	DO
		SET		[CH_Life_Current_Volume] 			= 	NULL,
				[CH_Life_Effective_Date] 			= 	NULL,
				[CH_Life_Loss_of_Coverage_Date] 	= 	NULL
		FROM	DataOutMaryKayC02UnumESO AS DO
				INNER JOIN	ArchiveDataOutMaryKayC02UnumESO ADO 	ON		ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND		ADO.[PersonsID]			=	DO.[PersonsID]
																	AND		ADO.[OptionBAFFCode18]	=	'99'
		WHERE	DO.[mapJobsID] 			= 	@intJobsID
					
		

		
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
