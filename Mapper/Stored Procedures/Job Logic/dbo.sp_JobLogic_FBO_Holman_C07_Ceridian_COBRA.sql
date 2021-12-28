CREATE PROCEDURE stage.sp_JobLogic_FBO_Holman_C07_Ceridian_COBRA
		(
				@intEmployersID  as int,   
				@intJobsID    as int,  
				@intLogLoadID  as int,  
				@intTestMode  as int,  
				@intAuditMode  as int,  
				@intTrackChanges  as int  
		)


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the COBRA data
			feed from FBO Holman to Ceridian COBRA

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			03/16/2004

History:	Thuy Bui 			03/16/2004		Created
			Thuy Bui			07/09/2004		Modified
			
			Thuy Bui			08/12/2005		Cleaned up data for track changes, mark err records, and archive data			
			
			Richard W Collins	08/02/2006		Modified
												Converted to DP.NET 

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 50
SET		@intJobsID 			= 486
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_FBO_Holman_C07_Ceridian_COBRA] 		@intEmployersID, 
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
DECLARE @dteBeginDate			smalldatetime
DECLARE	@dteEndDate				smalldatetime

DECLARE @intCountParticipant	int
DECLARE @intCountDependent		int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 50
	SET		@intJobsID 			= 486
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_FBO_Holman_C07_Ceridian_COBRA'
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_FBO_Holman_C07_Ceridian_COBRA_2005'

exec sp_DATAOUT_FBO_Holman_C07_Ceridian_COBRA_2005	@intEmployersID, 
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
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRAParticipant'
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRADependent'

								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Foreign Country CONVERSION
*************************************************************************/
UPDATE	DOP
SET		[Street2] = ISNULL([City], '') + ' ' + ISNULL([CountryCode], '') + ' ' + ISNULL([Zip], '')
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[State] = 'XX'


/*************************************************************************
		Add Parens to Phone Number
*************************************************************************/
UPDATE 	DOP
SET 	[Phone] = '(' + SUBSTRING([Phone], 1, 3) + ')' + SUBSTRING([Phone], 5, 8)
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE 	[mapJobsID] = @intJobsID
AND		[Phone] IS NOT NULL 
AND		[Phone] NOT Like '%(%)%'


/*************************************************************************
		Marital
*************************************************************************/
UPDATE	DOP
SET 	[Marital] = 'C'
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
WHERE 	[mapJobsID] = @intJobsID
AND		[Marital] NOT IN 
		(
			SELECT 	DeCodeValue
			FROM 	Conversion
			WHERE 	[mapJobsID] = @intJobsID
			AND 	[TableName] = 'DataOutFBOHolmanC07CeridianCOBRAParticipant'
			AND 	[ColumnName] = 'Marital'
		)	


/*************************************************************************
		QECode
*************************************************************************/
UPDATE	DOP
SET 	[QECode] = '2'
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
		INNER JOIN ArchiveDataOutFBOHolmanC07CeridianCOBRAParticipant AS ADOP
			ON	ADOP.[mapJobsID] 	= 	DOP.[mapJobsID]
			AND	ADOP.[MapperID]		=	DOP.[MapperID]
			AND	ISNULL(ADOP.[eeClassID], 0) BETWEEN 9 AND 61
WHERE 	DOP.[mapJobsID] = @intJobsID
AND		DOP.[QECode] = '22'
AND		DOP.[eeClassID] BETWEEN 62 AND 63



/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRAParticipant', 'DOB', 		112
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRAParticipant', 'QEDate', 	112
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRAParticipant', 'BenTermDt', 112
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRAParticipant', 'HireDate', 112

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC07CeridianCOBRADependent', 	'DOB', 		112



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Delete People that we have already sent
UPDATE 	DOP
SET 	[ErrorFlag] = 7
FROM	DataOutFBOHolmanC07CeridianCOBRAParticipant AS DOP
		INNER JOIN ArchiveDataOutFBOHolmanC07CeridianCOBRAParticipant AS ADOP 
			ON 	ADOP.[mapJobsID] 	= 	DOP.[mapJobsID]
			AND	ADOP.[MapperID] 	= 	DOP.[MapperID]
			AND	ADOP.[SSN] 			= 	DOP.[SSN]
			AND ADOP.[QEDate] 		= 	DOP.[QEDate]
WHERE 	DOP.[mapJobsID] = @intJobsID
AND		(
			DOP.[ErrorFlag] IS NULL OR	
			DOP.[ErrorFlag] <= 0
		)


UPDATE 	DOD
SET 	[ErrorFlag] = 8
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent AS DOD
		INNER JOIN ArchiveDataOutFBOHolmanC07CeridianCOBRADependent AS ADOD
			ON 	ADOD.[mapJobsID] 		= 	DOD.[mapJobsID]
			AND	ADOD.[MapperID] 		= 	DOD.[MapperID]
			AND	ADOD.[PartSSN] 			= 	DOD.[PartSSN]
			AND ISNULL(ADOD.[DOB], '')	= 	ISNULL(DOD.[DOB], '')
WHERE 	DOD.[mapJobsID] = @intJobsID
AND		(
			DOD.[ErrorFlag] IS NULL OR	
			DOD.[ErrorFlag] <= 0
		)


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@mapEmployersId 	= @intEmployersID, 
									@mapJobsId 			= @intJobsID,
									@vcAdditionalClause = '',
									@intAddBackTerm		= 0,
									@intAddBackChange	= 0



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
	
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutFBOHolmanC07CeridianCOBRAParticipant',
									@intCOBRAProducts 				= 4, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMedicalUHC,TableRecordIDDental,TableRecordIDAetna,TableRecordIDFSA',
									@varErrorFlagFieldName 			= 'ErrorFlag'
	


		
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

--Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC07CeridianCOBRAHeader 
WHERE 	[mapJobsID] = @intJobsID
	

--Get the Date Of the Last Success
SELECT 	@dteBeginDate = ISNULL(MAX(CompletedDateTime), GetDate())	
FROM 	mapFileLoadLog
WHERE 	mapJobsID = @intJobsID 
AND 	LoadSuccess = 1


--Insert the New Header
INSERT 	INTO DataOutFBOHolmanC07CeridianCOBRAHeader 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecType],
		[CoName],
		[AcctNum],
		[RptBegDat],
		[RptEndDat],
		[CreateDT],
		[DataType],
		[Database],
		[CobraServFromType]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		'HOLMAN ENTERPRISES',
		'210610247',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		'QE',
		'COBRA',
		'Q'
		)


/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutFBOHolmanC07CeridianCOBRATrailer 
WHERE 	[mapJobsID] = @intJobsID


--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRAParticipant
WHERE 	[mapJobsID] = @intJobsID
AND 	(
			[ErrorFlag] IS NULL 
		OR [ErrorFlag] = 0
		)
	
SELECT 	@intCountDependent = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC07CeridianCOBRADependent
WHERE 	[mapJobsID] = @intJobsID
AND 	(
			[ErrorFlag] IS NULL 
		OR [ErrorFlag] = 0
		)


--Insert the new Trailer
INSERT INTO DataOutFBOHolmanC07CeridianCOBRATrailer 
		(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		RecType,
		CoName,
		AcctNum,
		RptBegDat,
		RptEndDat,
		CreateDT,
		TotRecords,
		TotPartic,
		TotDepend
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'T',
		'HOLMAN ENTERPRISES',
		'210610247',
		CONVERT(varchar, @dteBeginDate, 112),
		CONVERT(varchar, GetDate(), 112),
		CONVERT(varchar, GetDate(), 112),
		@intCountParticipant + @intCountDependent,
		@intCountParticipant,
		@intCountDependent
		)








IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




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
