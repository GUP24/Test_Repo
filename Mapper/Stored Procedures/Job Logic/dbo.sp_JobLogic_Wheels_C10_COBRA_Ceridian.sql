CREATE PROCEDURE stage.sp_JobLogic_Wheels_C10_COBRA_Ceridian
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
Purpose :	This Proc will run Job specific logic for the COBRA data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			08/11/2006

History:				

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

EXEC 	[dbo].[sp_JobLogic_Wheels_C10_COBRA_Ceridian] 	@intEmployersID, 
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
	SET		@intJobsID 			= 927
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Wheels_C10_COBRA_Ceridian'

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'DataOut Stored Procedure'

exec sp_DATAOUT_Wheels_C10_COBRA_Ceridian	@intEmployersID, 
											@intJobsID,
											@intLogLoadID

						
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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC10COBRACeridianPart', 'DOB', 			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC10COBRACeridianPart', 'QEDate',			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC10COBRACeridianPart', 'BenTermDt',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC10COBRACeridianPart', 'PaidThruDate',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC10COBRACeridianPart', 'HireDate',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC10COBRACeridianPart', 'WaitBeginDt',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC10COBRACeridianPart', 'MedCovDt',		112


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC10COBRACeridianDep', 'DOB', 			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC10COBRACeridianDep', 'WaitBeginDt',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWheelsC10COBRACeridianDep', 'MedCovDt',		112


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/

/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
		SET @varLogMsg = 'Set COBRA Flags Logic'
	
		EXEC sp_br_UpdateCOBRAFlags_2	@intEmployersID			=	@intEmployersID,
										@intJobsID				=	@intJobsID,
										@varDOTableName 		= 	'DataOutWheelsC10COBRACeridianPart',
										@varErrorFlagFieldName 	= 	'ErrorFlag',
										@intDebugPrint			=	0

		
		EXEC sp_br_UpdateCOBRAFlags_2	@intEmployersID			=	@intEmployersID,
										@intJobsID				=	@intJobsID,
										@varDOTableName 		= 	'DataOutWheelsC10COBRACeridianDep',
										@varErrorFlagFieldName 	= 	'ErrorFlag',
										@intDebugPrint			=	0

		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		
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
FROM	DataOutWheelsC10COBRACeridianPart
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


SELECT	@iTotDep = COUNT(DOD.[PersonsID])
FROM	DataOutWheelsC10COBRACeridianDep AS DOD
		INNER JOIN DataOutWheelsC10COBRACeridianPart AS DOP	ON 	DOP.[mapJobsID] 		= 	DOD.[mapJobsID]
															AND DOP.[PersonsMapperID] 	= 	DOD.[PersonsMapperID]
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
