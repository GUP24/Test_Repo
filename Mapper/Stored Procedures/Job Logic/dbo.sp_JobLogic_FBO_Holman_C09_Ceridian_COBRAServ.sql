CREATE PROCEDURE stage.sp_JobLogic_FBO_Holman_C09_Ceridian_COBRAServ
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			03/22/2004

History:	Thuy Bui 			03/22/2004		Created

			Richard W Collins	08/03/2006		Modified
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
SET		@intJobsID 			= 490
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_FBO_Holman_C09_Ceridian_COBRAServ]	@intEmployersID, 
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
	SET		@intJobsID 			= 490
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_FBO_Holman_C09_Ceridian_COBRAServ'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_FBO_Holman_C09_Ceridian_CobraServ'

exec sp_DATAOUT_FBO_Holman_C09_Ceridian_CobraServ	@intEmployersID, 
													@intJobsID,
													@intLogLoadID
							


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

EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutFBOHolmanC09CeridianCobraServNoti'
								
	

							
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
SET		[Street2] = ISNULL([City], '') + ' ' + ISNULL([Zip], '')
FROM	DataOutFBOHolmanC09CeridianCobraServNoti AS DOP
WHERE	[mapJobsID] = @intJobsID
AND		[State] = 'XX'


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutFBOHolmanC09CeridianCobraServNoti', 'TermDate', 112

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

-- Delete People that we have already sent
UPDATE 	DOP
SET 	[ErrorFlag] = 1
FROM	DataOutFBOHolmanC09CeridianCobraServNoti AS DOP
		INNER JOIN ArchiveDataOutFBOHolmanC09CeridianCobraServNoti AS ADOP 
			ON 	ADOP.[SSN] 		= DOP.[SSN]
			AND ISNULL(ADOP.[TermDate], '') = ISNULL(DOP.[TermDate], '')
WHERE 	DOP.[mapJobsID] = @intJobsID
AND		(
			ADOP.[ErrorFlag] IS NULL 
		OR	ADOP.[ErrorFlag] = 0
		)



/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@mapEmployersId 	= @intEmployersID, 
											@mapJobsId 			= @intJobsID,
											@vcAdditionalClause = '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
SET @varLogMsg = 'HEADER / TRAILER'	

--Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC09CeridianCobraServHeader 
WHERE 	[mapJobsID] = @intJobsID
	

--Get the Date Of the Last Success
SELECT 	@dteBeginDate = ISNULL(MAX(CompletedDateTime), GetDate())	
FROM 	mapFileLoadLog
WHERE 	mapJobsID = @intJobsID 
AND 	LoadSuccess = 1


--Insert the New Header
INSERT 	INTO DataOutFBOHolmanC09CeridianCobraServHeader 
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
		[Database]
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
		'NO',
		'NOTIC'
		)


/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutFBOHolmanC09CeridianCobraServTrailer 
WHERE 	[mapJobsID] = @intJobsID


--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC09CeridianCobraServNoti
WHERE 	[mapJobsID] = @intJobsID
AND 	(
			[ErrorFlag] IS NULL 
		OR [ErrorFlag] = 0
		)
	

--Insert the new Trailer
INSERT INTO DataOutFBOHolmanC09CeridianCobraServTrailer 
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
		TotPartic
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
		@intCountParticipant,
		@intCountParticipant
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
