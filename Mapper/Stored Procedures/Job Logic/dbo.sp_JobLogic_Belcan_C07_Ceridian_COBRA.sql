CREATE PROCEDURE [STAGE].[sp_JobLogic_Belcan_C07_Ceridian_COBRA]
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

Authors	:	Thuy Bui		06/26/2006

History:	Bobby Viall		05/06/2009		TD #3465 - QECode = BAFFID + OrgFieldValue		
			Sean Macklin	06-July-2011	QC #128768 - Fix Family Coverage Code	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 26
SET		@intJobsID 			= 524
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_Belcan_C07_Ceridian_COBRA] 	@intEmployersID, 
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
	SET		@intJobsID 			= 524
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Belcan_C07_Ceridian_COBRA'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'DataOut Stored Procedure'

exec sp_DATAOUT_Belcan_C07_Ceridian_COBRA	@intEmployersID, 
											@intJobsID,
											@intLogLoadID

						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*

	Update Coverage Level Code mapping per TD #1525
	
*/
/******************************************************************
		Store dependent relationship information for conversion
		of MedFamStat & DentFamStat
*******************************************************************/
UPDATE	DOD
SET		[Relt] = '1'
FROM	DataOutBelcanCeridianCobraDependent AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[Relt] IN ('24', '27')


UPDATE	DOP
SET		[ActionFlag] = 
		(
			SELECT	ISNULL(MAX([Relt]), 0)
			FROM	DataOutBelcanCeridianCobraDependent AS DOD
			WHERE	DOD.[mapJobsID] 		= 	@intJobsID
			AND		DOD.[ErrorFlag]			IS	NULL
			AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		)
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
/*

	End TD#1525 Mods

*/


/*************************************************************************
		TD #3465 - QECode = BAFFID + OrgFieldValue
*************************************************************************/
UPDATE	DO
SET		[QECode]			= CASE	OFV.[EmployerKey]
								WHEN '0' THEN '0'
								WHEN 'C' THEN 'C'
								ELSE '1'
							  END
FROM	DataOutBelcanCeridianCobraParticipant AS DO
INNER JOIN	PersonOrgValue50 POV
	ON	DO.[mapJobsID]		= POV.[mapJobsID]
	AND	DO.[PersonsID]		= POV.[PersonsID]
INNER JOIN camOrgFieldsValues31 ofv
	ON	POV.[OrgField1ID]	= OFV.[OrgFieldID]
WHERE	DO.[mapJobsID]		= @intJobsID	AND	DO.[QECode]			= 36	AND	OFV.[OrgFieldLabel]	= 'Termination Type'


/*************************************************************************
		MultiBenTerm = 'N'
*************************************************************************/
UPDATE	DO
SET		[MultiBenTerm] = 'N'
FROM	DataOutBelcanCeridianCobraParticipant AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		MedFamStat & DentFamStat conversion
*************************************************************************/
UPDATE	DOP
SET		[MedFamStat] = '14'				-- Individual + Child
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] = '15'				-- Employee + 1
AND		(SELECT	ISNULL(MAX([Relt]), 0)
		 FROM	DataOutBelcanCeridianCobraDependent AS DOD
		 WHERE	DOD.[mapJobsID] 		= 	@intJobsID
		 AND		DOD.[ErrorFlag]			IS	NULL
		 AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		 AND		DOD.MedCov				IS NOT NULL) = '1'   -- Child


UPDATE	DOP
SET		[MedFamStat] = '9'				-- Individual + Spouse
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] = '15'				-- Employee + 1
AND		(SELECT	ISNULL(MAX([Relt]), 0)
		 FROM	DataOutBelcanCeridianCobraDependent AS DOD
		 WHERE	DOD.[mapJobsID] 		= 	@intJobsID
		 AND		DOD.[ErrorFlag]			IS	NULL
		 AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		 AND		DOD.MedCov				IS NOT NULL) = '2'				-- Spouse


UPDATE	DOP
SET		[MedFamStat] = '15'				-- Individual + Children
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] = '5'				-- Family
AND		(SELECT	ISNULL(MAX([Relt]), 0)
		 FROM	DataOutBelcanCeridianCobraDependent AS DOD
		 WHERE	DOD.[mapJobsID] 		= 	@intJobsID
		 AND		DOD.[ErrorFlag]			IS	NULL
		 AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		 AND		DOD.MedCov				IS NOT NULL) = '1'				-- Child


UPDATE	DOP
SET		[MedFamStat] = '3'				-- Family
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] = '5'				-- Family
AND		(SELECT	ISNULL(MAX([Relt]), 0)
		 FROM	DataOutBelcanCeridianCobraDependent AS DOD
		 WHERE	DOD.[mapJobsID] 		= 	@intJobsID
		 AND		DOD.[ErrorFlag]			IS	NULL
		 AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		 AND		DOD.MedCov				IS NOT NULL) = '2'				-- Spouse


UPDATE	DOP
SET		[DentFamStat] = '14'			-- Individual + Child
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
--AND		[MedFamStat] = '15'				-- Employee + 1
AND		[DentFamStat] = '15'				-- Employee + 1
AND		(SELECT	ISNULL(MAX([Relt]), 0)
		 FROM	DataOutBelcanCeridianCobraDependent AS DOD
		 WHERE	DOD.[mapJobsID] 		= 	@intJobsID
		 AND		DOD.[ErrorFlag]			IS	NULL
		 AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		 AND		DOD.DentCov				IS NOT NULL) = '1'				-- Child


UPDATE	DOP
SET		[DentFamStat] = '9'				-- Individual + Spouse
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
--AND		[MedFamStat] = '15'				-- Employee + 1
AND		[DentFamStat] = '15'				-- Employee + 1
AND		(SELECT	ISNULL(MAX([Relt]), 0)
		 FROM	DataOutBelcanCeridianCobraDependent AS DOD
		 WHERE	DOD.[mapJobsID] 		= 	@intJobsID
		 AND		DOD.[ErrorFlag]			IS	NULL
		 AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		 AND		DOD.DentCov				IS NOT NULL)  = '2'				-- Spouse


UPDATE	DOP
SET		[DentFamStat] = '15'			-- Individual + Children
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
--AND		[MedFamStat] = '5'				-- Family
AND		[DentFamStat] = '5'				-- Family
AND		(SELECT	ISNULL(MAX([Relt]), 0)
		 FROM	DataOutBelcanCeridianCobraDependent AS DOD
		 WHERE	DOD.[mapJobsID] 		= 	@intJobsID
		 AND		DOD.[ErrorFlag]			IS	NULL
		 AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		 AND		DOD.DentCov				IS NOT NULL)  = '1'				-- Child


UPDATE	DOP
SET		[DentFamStat] = '3'				-- Family
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
--AND		[MedFamStat] = '5'				-- Family
AND		[DentFamStat] = '5'				-- Family
AND		(SELECT	ISNULL(MAX([Relt]), 0)
		 FROM	DataOutBelcanCeridianCobraDependent AS DOD
		 WHERE	DOD.[mapJobsID] 		= 	@intJobsID
		 AND		DOD.[ErrorFlag]			IS	NULL
		 AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		 AND		DOD.DentCov				IS NOT NULL)  = '2'				-- Spouse


-- Per TD #3608, set MedFamStat and DentFamStat = 1 if relationship=SELF
UPDATE	DOP
SET		[MedFamStat] = '1'
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] IS NOT NULL
AND		(SELECT	ISNULL(MAX([Relt]), 0)
		 FROM	DataOutBelcanCeridianCobraDependent AS DOD
		 WHERE	DOD.[mapJobsID] 		= 	@intJobsID
		 AND		DOD.[ErrorFlag]			IS	NULL
		 AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		 AND		DOD.MedCov				IS NOT NULL)  = '0'	-- SELF

UPDATE	DOP
SET		[DentFamStat] = '1'	
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[DentFamStat] IS NOT NULL
AND		(SELECT	ISNULL(MAX([Relt]), 0)
		 FROM	DataOutBelcanCeridianCobraDependent AS DOD
		 WHERE	DOD.[mapJobsID] 		= 	@intJobsID
		 AND		DOD.[ErrorFlag]			IS	NULL
		 AND		DOD.[PersonsMapperID] 	= 	DOP.[PersonsMapperID]
		 AND		DOD.DentCov				IS NOT NULL)  = '0'	-- SELF


-- Update MedFamStat to 1 if QECode = 6
UPDATE	DataOutBelcanCeridianCobraParticipant
SET		[MedFamStat] = '1'
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] IS NOT NULL
AND		[QECode] = '6'


-- Update DentFamStat to 1 if QECode = 6
UPDATE	DataOutBelcanCeridianCobraParticipant
SET		[DentFamStat] = '1'
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[DentFamStat] IS NOT NULL
AND		[QECode] = '6'


-- Update MedFamStat to 1 if QECode = 4, 5
UPDATE	DataOutBelcanCeridianCobraParticipant
SET		[MedFamStat] = '1'
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[MedFamStat] IS NOT NULL
-- AND		[QECode] = '4'
AND		[QECode] IN ('4', '5')


-- Update DentFamStat to 1 if QECode = 4, 5
UPDATE	DataOutBelcanCeridianCobraParticipant
SET		[DentFamStat] = '1'
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[DentFamStat] IS NOT NULL
-- AND		[QECode] = '4'
AND		[QECode] IN ('4', '5')


-- Update MedBenTerm to BLANK
UPDATE	DOP
SET		[MedBenTerm] 	= 	NULL,
		[DentBenTerm] 	= 	NULL
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID


/***********************************************************************
		TD #3952, TNB 20050512

		27      BenTermDt       Char    239-246         
		Coverage End Date of Product 1 is not null, then Product 1 Coverage End Date. 
		Else if Coverage End Date of Product 2 is not null, then Product 2 Coverage End Date. 
		Else if Coverage End Date of Product 19 is not null, then Product 19 Coverage end Date.       
***********************************************************************/
UPDATE	DO
SET		[BenTermDt] = 
			CASE
				WHEN [CoverageEndDate1] 	IS NOT NULL THEN [CoverageEndDate1]
				WHEN [CoverageEndDate2] 	IS NOT NULL THEN [CoverageEndDate2]
				WHEN [CoverageEndDate19]	IS NOT NULL THEN [CoverageEndDate19]
				ELSE [BenTermDt]
			END
FROM	DataOutBelcanCeridianCobraParticipant AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		QEDate = CoverageEndDate
*************************************************************************/
UPDATE	DOP
SET		[QEDate] = DOP.[BenTermDt]
FROM	DataOutBelcanCeridianCobraParticipant AS DOP
WHERE	DOP.[mapJobsID]	= @intJobsID
AND		DOP.[QEDate] = DATEADD(d, 1, DOP.[BenTermDt])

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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraParticipant', 	'DOB',			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraParticipant', 	'QEDate',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraParticipant', 	'BenTermDt',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraParticipant', 	'MedBenTerm',	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraParticipant', 	'DentBenTerm',	112

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraDependent', 	'DOB',			112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraDependent', 	'MedCov',		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBelcanCeridianCobraDependent', 	'DentCov',		112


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
/***********************************************************
		Delete People that we have already sent
***********************************************************/
UPDATE 	DO
SET 	[ErrorFlag] = 1
FROM 	DataOutBelcanCeridianCobraParticipant AS DO
		INNER JOIN ArchiveDataOutBelcanCeridianCobraPart AS ADO 
			ON 	ADO.[mapJobsID]				=	DO.[mapJobsID]
			AND	ADO.[MapperID] 				= 	DO.[MapperID]
			AND ISNULL(ADO.[QEDate], '') 	= 	ISNULL(DO.[QEDate], '')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL


UPDATE 	DO
SET 	[ErrorFlag] = 1
FROM 	DataOutBelcanCeridianCobraDependent AS DO
		INNER JOIN ArchiveDataOutBelcanCeridianCobraDep AS ADO 
			ON 	ADO.[mapJobsID]				=	DO.[mapJobsID]
			AND	ADO.[MapperID] 				= 	DO.[MapperID]
			AND ISNULL(ADO.[MedCov], '') 	= 	ISNULL(DO.[MedCov], '')
			AND ISNULL(ADO.[DentCov], '') 	= 	ISNULL(DO.[DentCov], '')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL


/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
		SET @varLogMsg = 'Set COBRA Flags Logic'
	
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutBelcanCeridianCobraParticipant',
									@intCOBRAProducts 				= 3, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMed, TableRecordIDent, TableRecordIDFSA',
									@varErrorFlagFieldName 			= 'ErrorFlag'

		
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutBelcanCeridianCobraDependent',
									@intCOBRAProducts 				= 3, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMed, TableRecordIDent, TableRecordIDFSA',
									@varErrorFlagFieldName 			= 'ErrorFlag'

		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
	END
	
	
/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut_COBRA	@intEmployersID, 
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
FROM	DataOutBelcanCeridianCobraParticipant
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL


SELECT	@iTotDep = COUNT(DOD.[PersonsID])
FROM	DataOutBelcanCeridianCobraDependent AS DOD
		INNER JOIN DataOutBelcanCeridianCobraParticipant AS DOP
			ON 	DOP.[mapJobsID] 		= 	DOD.[mapJobsID]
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
	Select @varSPName = OBJECT_NAME(@@PROCID) 
	
	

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
