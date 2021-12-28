CREATE PROCEDURE stage.sp_JobLogic_Belcan_C06_Ceridian_COBRA_New_Hire
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui		06/26/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 26
SET		@intJobsID 			= 523
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Belcan_C06_Ceridian_COBRA_New_Hire]	@intEmployersID, 
																@intJobsID,
																@intLogLoadID,
																@intTestMode,
																@intAuditMode,
																@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 26
	SET		@intJobsID 			= 523
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Belcan_C06_Ceridian_COBRA_New_Hire'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

/*

	 Map unknown Relationships in Dependents table to DEP per ISD

*/
UPDATE	DataOutBelcanCeridianCobraNewHireDependent
SET		[Relt] = 'DEP'
WHERE	[Relt] Not In ('SPO','SON','DAU')
AND		[mapJobsID] = @intJobsID


/* 

	Add Dental Coverages to Dental fields in Participant Record.

*/
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant 
SET		DentFamStat = CL.eeCoverageLevelsID
FROM 	DataOutBelcanCeridianCobraNewHireParticipant DO
		INNER JOIN Persons50 AS P 
			ON DO.PersonsMapperID = P.MapperID
		INNER JOIN camEmployersLocation AS EL
			ON EL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL
			ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
WHERE	P.[mapJobsID] = @intJobsID 
AND 	EL.[LocationFlag] = 0
AND		PROD.[EmployerKey] = '2'
AND		OPT.[OptOutFlag] = 0


/* 

	Add FSA MonthCostPre to FSAAmount field in Participant Record.

*/
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant 
SET		FSAAmount = PC.MonthlyCostPre
FROM 	DataOutBelcanCeridianCobraNewHireParticipant DO
		INNER JOIN Persons50 AS P 
			ON DO.PersonsMapperID = P.MapperID
		INNER JOIN camEmployersLocation AS EL
			ON EL.[EmployersLocationID] = P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]
		INNER JOIN cameeCoverageLevels AS CL
			ON CL.[eeCoverageLevelsID] = PC.[eeCoverageLevelsID]
WHERE	P.[mapJobsID] = @intJobsID 
AND 	EL.[LocationFlag] = 0
AND		PROD.[EmployerKey] = '2'
AND		OPT.[OptOutFlag] = 0


/* 

	Conversions for MedFamStat

*/
-- Update for Individual And Spouse (#9)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		MedFamStat = '9'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all Spouse Only PersonsMapperIDs
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt = 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) = 1
		)
AND		MedFamStat ='15'
AND		mapJobsID = @intJobsID


-- Update for Individual And Child (#14)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		MedFamStat = '14'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all PersonsMapperIDs which are non-spouse (i.e. single child or single dependent)
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt <> 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) = 1
		)
AND		MedFamStat ='15'
AND		mapJobsID = @intJobsID


-- Update for Individual And Children (#15)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET	MedFamStat = '15'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all PersonsMapperIDs with 2 or more dependents (non spouse)
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt <> 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) > 1
		)
AND		MedFamStat ='5'
AND		mapJobsID = @intJobsID
AND		mapFileLoadLogID = @intLogLoadID


-- Update for Family (#3)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		MedFamStat = '3'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	MedFamStat = '5'
AND		mapJobsID = @intJobsID


/* 

	Conversions for DentFamStat

*/
-- Update for Individual And Spouse (#9)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		DentFamStat = '9'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all Spouse Only PersonsMapperIDs
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt = 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) = 1
		)
AND		DentFamStat ='15'
AND		mapJobsID = @intJobsID


-- Update for Individual And Child (#14)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		DentFamStat = '14'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all PersonsMapperIDs which are non-spouse (i.e. single child or single dependent)
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt <> 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) = 1
		)
AND		DentFamStat ='15'
AND		mapJobsID = @intJobsID


-- Update for Individual And Children (#15)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		DentFamStat = '15'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	PersonsMapperID In
		(
			-- Select all PersonsMapperIDs with 2 or more dependents (non spouse)
			SELECT 	PersonsMapperID
			FROM	DataOutBelcanCeridianCobraNewHireDependent
			WHERE	Relt <> 'SPO'
			GROUP BY PersonsMapperID
			HAVING	Count(PersonsID) > 1
		)
AND		DentFamStat ='5'
AND		mapJobsID = @intJobsID


-- Update for Family (#3)
UPDATE	DataOutBelcanCeridianCobraNewHireParticipant
SET		DentFamStat = '3'
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	DentFamStat = '5'
AND		mapJobsID = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraNewHireParticipant', 	'DOB',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraNewHireParticipant', 	'QEDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraNewHireParticipant', 	'HireDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraNewHireDependent', 		'DOB',		112


-- Phone format
EXEC [dbo].[sp_br_FormatPhoneField_Paren] 	@intEmployersId = @intEmployersID,
											@intJobsId 		= @intJobsID,
											@varTableName 	= 'DataOutBelcanCeridianCobraNewHireParticipant',
											@varFieldName 	= 'Phone'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0

											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999
		*/


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Track Changes Logic'

		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
/*
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/


/**********************************************************************************************	
		Err record if coverage level is employee + dependent but dependent is not a Spouse
**********************************************************************************************/
UPDATE	DOP
SET		[ErrorFlag] = 1
FROM 	[DataOutBelcanCeridianCobraNewHireParticipant] AS DOP
WHERE 	DOP.[mapJobsID] 		= 	@intJobsID
AND 	DOP.[ErrorFlag] 		IS 	NULL
AND		DOP.[ActionFlag] 		= 	'C'
AND		DOP.[MedFamStat]		!= 	'9'
AND		DOP.[PersonsMapperID] 	NOT IN
		(
			SELECT 	DISTINCT [PersonsMapperID]
			FROM 	[DataOutBelcanCeridianCobraNewHireDependent] AS DOD
			WHERE 	DOD.[mapJobsID] 	= 	@intJobsID
			AND 	DOD.[ErrorFlag] 	IS 	NULL
			AND		DOD.[ActionFlag] 	IS	NOT NULL
			AND		DOD.[Relt] 			= 	'SPO'
		)


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
DECLARE	@vcRptBegDat	varchar(20)


SELECT	@vcRptBegDat = [RptEndDat]
FROM	DataOutBelcanCeridianCobraHeader
WHERE	[mapJobsID] = @intJobsID


--Purge the data for the load
DELETE
FROM	DataOutBelcanCeridianCobraHeader
WHERE	mapJobsID = @intJobsID


/************************************************************
		Insert Data into  -- DataOutBelcanCeridianCobraHeader --
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraHeader(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDt],
		[DataType],
		[Database],
		[Reserved9],
		[CobraServFormType],
		[Reserved11],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'H',                                                      -- [RecType]
				'Belcan Corporation',                                                       -- [CoName]
				'311312684',                                                      -- [AcctNum]
				ISNULL(@vcRptBegDat, GETDATE()),                               -- [RptBegDat]
				GETDATE(),                                                    -- [RptEndDat]
				GETDATE(),                                                     -- [CreateDt]
				'QE',                                                     -- [DataType]
				'COBRA',                                                     -- [Database]
				NULL,                                                     -- [Reserved9]
				'C',                                            -- [CobraServFormType]
				NULL,                                                   -- [Reserved11]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraHeader', 	'RptBegDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraHeader', 	'RptEndDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraHeader', 	'CreateDt',		112


--Purge the data for the load
DELETE
FROM	DataOutBelcanCeridianCobraTrailer
WHERE	mapJobsID = @intJobsID


DECLARE	@iTotPart	int
DECLARE	@iTotDep	int


SELECT	@iTotPart = COUNT(*)
FROM	DataOutBelcanCeridianCobraNewHireParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL


SELECT	@iTotDep = COUNT(*)
FROM	DataOutBelcanCeridianCobraNewHireDependent
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] IS NOT NULL


/************************************************************
		Insert the Data into  -- DataOutBelcanCeridianCobraTrailer --
************************************************************/
INSERT	INTO DataOutBelcanCeridianCobraTrailer(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDt],
		[TotRecords],
		[TotPartic],
		[TotDepend],
		[Reserved10],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'T',                                                      -- [RecType]
				'Belcan Corporation',                                                       -- [CoName]
				'311312684',                                                      -- [AcctNum]
				ISNULL(@vcRptBegDat, GETDATE()),                                                    -- [RptBegDat]
				GETDATE(),                                                    -- [RptEndDat]
				GETDATE(),                                                     -- [CreateDt]
				CAST((@iTotPart + @iTotDep) AS varchar),                                                   -- [TotRecords]
				CAST(@iTotPart AS varchar),                                                    -- [TotPartic]
				CAST(@iTotDep AS varchar),                                                    -- [TotDepend]
				NULL,                                                   -- [Reserved10]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraTrailer', 	'RptBegDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraTrailer', 	'RptEndDat',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraTrailer', 	'CreateDt',		112





RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
