CREATE PROCEDURE stage.sp_Interface_PTEK_C08_FSA_Ceridian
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

Authors	:	Thuy Bui	07/21/2003

History:	Thuy Bui	04/20/2006	Default EmployeeCost to NULL

			Thuy Bui	04/25/2006	File Date s/b mmddyy

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 1
SET		@intJobsID 		= 878

exec 	[dbo].[sp_Interface_PTEK_C08_FSA_Ceridian] 	@intEmployersID, 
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
	
	SET 	@intEmployersID 	= 1
	SET 	@intJobsID 			= 878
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


UPDATE	DO
SET		[AdditionalInformation] = 
			(
				SELECT	MAX(PROD.[ProductPlanStartDate])
				FROM	PersonCoverage50 AS PC		
						INNER JOIN camProducts AS PROD	ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
														AND	PROD.[EmployerKey] 	IN	('19', '20')
				WHERE	PC.[mapJobsID] 	= 	DO.[mapJobsID]
				AND		PC.[PersonsID] 	= 	DO.[PersonsID]			
			)
FROM 	DataOutPtekC08FSACeridianEMP AS DO
WHERE	DO.[mapJobsID] = @intJobsID 


UPDATE	DO
SET		[OriginalEffectiveDate] = [dbo].[mapMaxDate](
														CAST(DO.[HireDate] AS datetime),
														CAST(DO.[AdditionalInformation] AS datetime)
													)
FROM 	DataOutPtekC08FSACeridianEMP AS DO
WHERE	DO.[mapJobsID] = @intJobsID 


UPDATE	DO
SET		[Password] = REVERSE(RIGHT(DO.[EmployeeSSN], 4))
FROM 	DataOutPtekC08FSACeridianEMP AS DO
WHERE	DO.[mapJobsID] = @intJobsID 


/*
UPDATE	DO
SET		[OfferingClientMap] = 	OPT.[EmployerKey]
FROM 	DataOutPtekC08FSACeridianEEL AS DO
		INNER JOIN PersonCoverage50 AS PC	ON	PC.[mapJobsID]		=	DO.[mapJobsID]
											AND	PC.[PersonsID]		=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD		ON 	PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	=	'1'
		INNER JOIN camOptions AS OPT		ON 	OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND	OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND	OPT.[EmployerKey] 	IN	('17', '18', '19', '20')
WHERE	DO.[mapJobsID] = @intJobsID 
*/


/************************************************************
		Insert the Data into DataOutPtekC08FSACeridianEMP
		for people selected either Medical or Dental
************************************************************/
INSERT	INTO DataOutPtekC08FSACeridianEEL
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[RecordType],
		[ClientID],
		[ClientCode],
		[DataDestination],
		[EmployeeSSN],
		[BenefitTypeClientMap],
		[OfferingClientMap],
		[OfferingLevelClientMap],
		[Increment],
		[PayDate],
		[DataType],
		[EmployeeVolume],
		[EmployeeCost],
		[EmployerVolume],
		[EmployerCost],
		[OriginalEffectiveDate],
		[ChangeEffectiveDate],
		[CreateDepElections],
		[TerminationDate],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				P.[MapperID],                                              -- [PersonsMapperID]
				NULL,    -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				'EEL',                                                   -- [RecordType]
				'97823',                                                     -- [ClientID]
				'PTK',                                                   -- [ClientCode]
				'0',                                              -- [DataDestination]
				P.[SSN],                                                  -- [EmployeeSSN]
				PROD.[EmployerKey],                                         -- [BenefitTypeClientMap]
				OPT.[EmployerKey],                                            -- [OfferingClientMap]
				PROD.[EmployerKey],                                       -- [OfferingLevelClientMap]
				'0',                                                    -- [Increment]
				PROD.[ProductPlanStartDate],                                                      -- [PayDate]
				'EM',                                                     -- [DataType]
				NULL,                                               -- [EmployeeVolume]
				NULL,                                                 -- [EmployeeCost]
				NULL,                                               -- [EmployerVolume]
				'0',                                                 -- [EmployerCost]
				PC.[CoverageBeginDate],                                        -- [OriginalEffectiveDate]
				PC.[CoverageChangeDate],                                          -- [ChangeEffectiveDate]
				'F',                                           -- [CreateDepElections]
				PC.[CoverageEndDate],                                              -- [TerminationDate]
				PROD.[EmployerKey],                                              -- [ProductBAFFCode]
				OPT.[EmployerKey],                                               -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                        -- [CoverageLevelBAFFCode]
				NULL,                                        -- [AdditionalInformation]
				PC.[ProductsID],                                             -- [CampusProductsID]
				PC.[OptionsID],                                              -- [CampusOptionsID]
				PC.[eeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				NULL,                                                 -- [ProcessOrder]
				1,                                                -- [IncludeInFile]
				1,                                                  -- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutPtekC08FSACeridianEEL AS DO
				INNER JOIN Persons50 AS P				ON 	P.[mapJobsID] 				= 	DO.[mapJobsID]
														AND	P.[PersonsID] 				= 	DO.[PersonsID]
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND EL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														AND	PC.[EmployersID] 			= 	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			=	'1'
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
														AND	OPT.[ProductsID]			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														AND	OPT.[EmployerKey] 			IN	('17', '18', '19', '20')
		WHERE	DO.[mapJobsID] = @intJobsID 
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
		ChangeEffectiveDate
*************************************************************************/
UPDATE	DOEMP
SET		[ChangeEffectiveDate] = DOEEL.[ChangeEffectiveDate]
FROM	DataOutPtekC08FSACeridianEMP AS DOEMP
		INNER JOIN DataOutPtekC08FSACeridianEEL AS DOEEL	ON	DOEEL.[mapJobsID]	=	DOEMP.[mapJobsID]
															AND	DOEEL.[MapperID]	=	DOEMP.[MapperID]
WHERE	DOEMP.[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'EmployeeSSN'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'LoginID'
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEEL', 'EmployeeSSN'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'HireDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'TerminationDate',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'OriginalEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'ChangeEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEMP', 'Birthdate',				101

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEEL', 'PayDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEEL', 'OriginalEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEEL', 'ChangeEffectiveDate',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC08FSACeridianEEL', 'TerminationDate',			101

EXEC [dbo].[sp_br_ReplaceField] 	@intEmployersId 	= 	@intEmployersID,  
									@intJobsId 			=	@intJobsID,  
									@varTableName 		=	'DataOutPtekC08FSACeridianEMP',  
									@varFieldName 		=	'HomePhone',  
									@varFindStr 		=	'(',  
									@varReplaceStr 		=	'',
									@intPrintSQLOnly	= 	0  

EXEC [dbo].[sp_br_ReplaceField] 	@intEmployersId 	= 	@intEmployersID,  
									@intJobsId 			=	@intJobsID,  
									@varTableName 		=	'DataOutPtekC08FSACeridianEMP',  
									@varFieldName 		=	'HomePhone',  
									@varFindStr 		=	'-',  
									@varReplaceStr 		=	'',
									@intPrintSQLOnly	= 	0  

EXEC [dbo].[sp_br_ReplaceField] 	@intEmployersId 	= 	@intEmployersID,  
									@intJobsId 			=	@intJobsID,  
									@varTableName 		=	'DataOutPtekC08FSACeridianEMP',  
									@varFieldName 		=	'BusinessPhone',  
									@varFindStr 		=	'(',  
									@varReplaceStr 		=	'',
									@intPrintSQLOnly	= 	0  

EXEC [dbo].[sp_br_ReplaceField] 	@intEmployersId 	= 	@intEmployersID,  
									@intJobsId 			=	@intJobsID,  
									@varTableName 		=	'DataOutPtekC08FSACeridianEMP',  
									@varFieldName 		=	'BusinessPhone',  
									@varFindStr 		=	'-',  
									@varReplaceStr 		=	'',
									@intPrintSQLOnly	= 	0  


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
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutPtekC08FSACeridianEEL',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutPtekC08FSACeridianEEL',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutPtekC08FSACeridianEEL',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'TerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
	END


/**********************************************************************************************	
		Do not send term
**********************************************************************************************/
EXEC sp_br_DoNotSendTerm	@intJobsID,
							@vcTableName	= 'DataOutPtekC08FSACeridianEMP',
							@vcColumnName	= 'TerminationDate',
							@intTimeOrDays	= 30


IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END


EXEC sp_br_DoNotSendTerm	@intJobsID,
							@vcTableName	= 'DataOutPtekC08FSACeridianEEL',
							@vcColumnName	= 'TerminationDate',
							@intTimeOrDays	= 30


IF @@ERROR != 0 
	BEGIN
		SET @intError = 14
		GOTO ERRORHANDLER
	END


UPDATE	DOEEL
SET		[ErrorFlag] = DOEMP.[ErrorFlag]
FROM	DataOutPtekC08FSACeridianEMP AS DOEMP
		INNER JOIN DataOutPtekC08FSACeridianEEL AS DOEEL	ON	DOEEL.[mapJobsID]	=	DOEMP.[mapJobsID]
															AND	DOEEL.[MapperID]	=	DOEMP.[MapperID]
															AND	DOEEL.[ErrorFlag]	IS	NULL
WHERE	DOEMP.[mapJobsID] = @intJobsID
AND		DOEMP.[ErrorFlag] IS NOT NULL


UPDATE	DOEMP
SET		[ErrorFlag] = DOEMP.[ErrorFlag]
FROM	DataOutPtekC08FSACeridianEEL AS DOEEL
		INNER JOIN DataOutPtekC08FSACeridianEMP AS DOEMP	ON	DOEMP.[mapJobsID]	=	DOEEL.[mapJobsID]
															AND	DOEMP.[MapperID]	=	DOEEL.[MapperID]
															AND	DOEMP.[ErrorFlag]	IS	NULL
WHERE	DOEEL.[mapJobsID] = @intJobsID
AND		DOEEL.[ErrorFlag] IS NOT NULL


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
*/

--	UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = REPLACE(CONVERT(varchar, GetDate(), 10), '-', '')
WHERE 	mapJobsID = @intJobsID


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
			WHEN 1 	THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 	THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 	THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 	THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 	THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 	THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 	THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 	THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 	THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
			WHEN 13 THEN 'Error There was a Problem with sp_br_DoNotSendTerm DataOutPtekC08FSACeridianEMP.'
			WHEN 14 THEN 'Error There was a Problem with sp_br_DoNotSendTerm DataOutPtekC08FSACeridianEEL.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
