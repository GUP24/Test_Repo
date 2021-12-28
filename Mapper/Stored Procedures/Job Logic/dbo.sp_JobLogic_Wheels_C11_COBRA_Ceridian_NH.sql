CREATE PROCEDURE stage.sp_JobLogic_Wheels_C11_COBRA_Ceridian_NH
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
Purpose :	This Proc will run Job specific logic for the COBRA data feed from 
			

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			08/11/2006

History:	Richard W Collins	10/16/2006 		TD #1569, BAEDI and ITG #43410
			Updated logic erroring spouse records for only marriage to include
			new hire event.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 22
SET		@intJobsID 			= 927
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_Wheels_C11_COBRA_Ceridian_NH] 	@intEmployersID, 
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

	SET 	@intEmployersID		= 22
	SET		@intJobsID 			= 928
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Wheels_C11_COBRA_Ceridian_NH'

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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC11COBRACeridianPart', 'DOB', 			112


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC11COBRACeridianDep', 'DOB', 			112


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


		SET @varLogMsg = 'Err new non spouse dependent'
		
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutWheelsC11COBRACeridianDep AS DO
				INNER JOIN Dependents50 AS D			ON	D.[mapJobsID]		=	DO.[mapJobsID]
														AND	D.[MapperID]		=	DO.[DependentsMapperID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[DependentsMapperID] IS NOT NULL
		AND		DO.[Relt] != 'SPO'
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		SET @varLogMsg = 'Err new spouse dependent w/ eeEventID != 10 (marriage) or 1 (new hire)'
		
		-- TD #1569
		UPDATE	DO
		SET		[ErrorFlag] = 2
		FROM	DataOutWheelsC11COBRACeridianDep AS DO
				INNER JOIN Dependents50 AS D			ON	D.[mapJobsID]		=	DO.[mapJobsID]
														AND	D.[MapperID]		=	DO.[DependentsMapperID]
				INNER JOIN DependentCoverage50 AS DC	ON	DC.[mapJobsID]		=	D.[mapJobsID]
														AND	DC.[EmployersID]	=	D.[EmployersID]
														AND	DC.[DependentsID]	=	D.[DependentsID]
														AND DC.[eeEventID]		not in (1,10)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[DependentsMapperID] IS NOT NULL
		AND		DO.[Relt] = 'SPO'
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


		SET @varLogMsg = 'Resend employee w/ new dependent - Spouse w/ eeEventID = 10'
		
		UPDATE	DOP
		SET		[ActionFlag] = 'N'
		FROM	DataOutWheelsC11COBRACeridianDep AS DOD
				INNER JOIN DataOutWheelsC11COBRACeridianPart AS DOP	ON	DOP.[mapJobsID]			=	DOD.[mapJobsID]
																	AND	DOP.[PersonsMapperID]	=	DOD.[PersonsMapperID]
																	AND	DOP.[ActionFlag]		IS	NULL
		WHERE	DOD.[mapJobsID] = @intJobsID
		AND		DOD.[ErrorFlag] IS NULL
		AND		DOD.[ActionFlag] IS NOT NULL
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	
	
/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
SET @varLogMsg = 'HEADER / TRAILER'	

DECLARE	@vcRptBegDat	varchar(20)


SELECT	@vcRptBegDat = [RptEndDat]
FROM	ArchiveDataOutBelcanCeridianCobraHeader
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
				'Wheels',                                                       -- [CoName]
				'362317983',                                                      -- [AcctNum]
				ISNULL(@vcRptBegDat, GETDATE()),                                                    -- [RptBegDat]
				GETDATE(),                                                    -- [RptEndDat]
				GETDATE(),                                                     -- [CreateDt]
				'QE',                                                     -- [DataType]
				'COBRA',                                                     -- [Database]
				NULL,                                                     -- [Reserved9]
				'Q',                                            -- [CobraServFormType]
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
FROM	DataOutWheelsC11COBRACeridianPart
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


SELECT	@iTotDep = COUNT(DOD.[PersonsID])
FROM	DataOutWheelsC11COBRACeridianDep AS DOD
		INNER JOIN DataOutWheelsC11COBRACeridianPart AS DOP	ON 	DOP.[mapJobsID] 		= 	DOD.[mapJobsID]
															AND DOP.[PersonsMapperID] 	= 	DOD.[PersonsMapperID]
															AND	DOP.[ErrorFlag] IS NULL
WHERE	DOD.[mapJobsID] = @intJobsID
AND		DOD.[ErrorFlag] IS NULL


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
				'Wheels',                                                       -- [CoName]
				'362317983',                                                      -- [AcctNum]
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


IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


UPDATE mapFileCreator SET [FileName] = GETDATE() WHERE mapJobsID = @intJobsID

EXEC sp_br_ChangeDateFormat @intEmployersID, @intJobsID, 'mapFileCreator', 'FileName', 997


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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
