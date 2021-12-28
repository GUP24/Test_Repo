CREATE PROCEDURE stage.sp_JobLogic_Ptek_C04_Ceridian_COBRA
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
			feed from Ptek to Ceridian

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Christopher Richards		8/2/01

History:	
10/1/01		Christopher Richards	Added More Filters - 
									Error's people who appear in the Archive Table
									Flag People that have been terminated more than 3 Months ago
									Insert the Records into the Archive Table when not in Test mode

07/09/2004	Thuy Bui				Added FAST_FORWARD to cursor creation

04/22/2005	Thuy Bui				Use distinct ErrorFlag value

05/09/2005	Thuy Bui				Deirdre Dwane <ddwane>, 5/9/2005: 
									Please remove logic preventing dependents without SSN to be sent.
									
05/17/2005	Jason Carden			Added script to populate Archive...Participant & Dependent...History tables				

08/01/2006	Richard W Collins		Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 1
SET		@intJobsID 			= 10
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Ptek_C04_Ceridian_COBRA] 		@intEmployersID, 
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

DECLARE @dteBeginDate 			datetime
DECLARE @intCountParticipant 	int
DECLARE @intCountDependent		int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 1
	SET		@intJobsID 			= 10
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Ptek_C04_Ceridian_COBRA'
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUTCeridianCOBRA'

exec sp_DATAOUTCeridianCOBRA	@intEmployersID, @intJobsID

						

						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--Make sure the QECode exists in the Coversion Table
UPDATE	DataOutPtekCeridianCOBRAParticipant
SET 	QECode = -1
WHERE 	QECode NOT IN 
		(
			Select 	CodeValue
			FROM 	Conversion
			WHERE 	TableName = 'DataOutPtekCeridianCOBRAParticipant'
			AND 	ColumnName = 'QECode'
			AND 	mapEmployersID = @intEmployersID
			AND 	mapJobsID = @intJobsID
		)	
AND 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

exec sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant'
exec sp_Conversion 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRADependent'


								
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

exec sp_br_AppendVarCharToField	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRADependent','PartSSN',' '

exec sp_br_Roundto2Decimal		@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'FSAAmount'

--Delete People that we have already sent
UPDATE 	P
SET 	[ErrorFlag] = 1
FROM	DataOutPtekCeridianCOBRAParticipant P
		INNER JOIN ArchiveDataOutPtekCeridianCOBRAParticipant AP 	ON 	P.SSN 		= 	AP.SSN
																	AND P.QEDate 	= 	AP.QEDate
WHERE 	P.mapJobsID = @intJobsID
AND		(
			AP.ErrorFlag IS NULL 
		OR	AP.ErrorFlag = 0
		)

UPDATE 	D
SET 	[ErrorFlag] = 1
FROM 	DataOutPtekCeridianCOBRADependent D
		INNER JOIN ArchiveDataOutPtekCeridianCOBRADependent DP 		ON 	D.PartSSN 	= 	DP.PartSSN
																	AND D.DOB 		= 	DP.DOB
WHERE 	D.mapJobsID = @intJobsID
AND		(
			DP.ErrorFlag IS NULL 
		OR	DP.ErrorFlag = 0
		)


--Update Date's Previous to 7/1/96 = 7/1/96
UPDATE 	DataOutPtekCeridianCOBRAParticipant 
SET 	WaitBeginDt = '7/1/96'
WHERE 	CAST(WaitBeginDt as datetime) < '7/1/96'
AND		mapJobsID = @intJobsID


UPDATE 	DataOutPtekCeridianCOBRAParticipant 
SET 	MedCovDt = '7/1/96'
WHERE 	CAST(MedCovDt as datetime) < '7/1/96'
AND		mapJobsID = @intJobsID


UPDATE 	DataOutPtekCeridianCOBRADependent 
SET 	WaitBeginDt = '7/1/96'
WHERE 	CAST(WaitBeginDt as datetime) < '7/1/96'
AND		mapJobsID = @intJobsID


UPDATE 	DataOutPtekCeridianCOBRADependent 
SET 	MedCovDt = '7/1/96'
WHERE 	CAST(MedCovDt as datetime) < '7/1/96'
AND		mapJobsID = @intJobsID


--Set MedOpt = NULL and Option is Dental Only
UPDATE 	DataOutPtekCeridianCOBRAParticipant 
SET 	MedOpt = null, MedFamStat = Null 
WHERE 	MedCar IS NULL OR MedCar = ''
AND		mapJobsID = @intJobsID


-- Change Middle Name to Middle Initial --
UPDATE 	DataOutPtekCeridianCOBRAParticipant
SET 	MI = SUBSTRING(MI, 1, 1)
WHERE	mapJobsID = @intJobsID


UPDATE 	DataOutPtekCeridianCOBRADependent
SET 	MI = SUBSTRING(MI,1,1)
WHERE	mapJobsID = @intJobsID


--Add Parens to Phone Number
UPDATE 	DataOutPtekCeridianCOBRAParticipant
SET 	Phone = '(' + SUBSTRING(Phone,1,3) + ')' + SUBSTRING(Phone,5,8)
WHERE 	Phone IS NOT NULL 
AND		Phone NOT Like '%(%)%'
AND		mapJobsID = @intJobsID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
--Identify the people whose CoverageBeginDate > CoverageEndDate

-- Flag people that were termd more than 3 months ago
Update 	DataOutPtekCeridianCOBRAParticipant
SET 	ErrorFlag = -1
WHERE 	CAST(QEDate as datetime) < DATEADD(m, -3, GetDate())
AND 	(
			ErrorFlag IS NULL 
		OR	ErrorFlag = 0
		)
AND		mapJobsID = @intJobsID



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
	
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutPtekCeridianCOBRAParticipant',
									@intCOBRAProducts 				= 1, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordID',
									@varErrorFlagFieldName 			= 'ErrorFlag'
	


		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutPtekCeridianCOBRADependent',
									@intCOBRAProducts 				= 1, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordID',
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

/*************************************************************************
HEADER / TRAILER
*************************************************************************/
/**********************
*****	Header  *******
**********************/
--Delete the Old Header
DELETE 
FROM 	DataOutPtekCeridianCOBRAHeader 
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID

	
--Get the Date Of the Last Success
SELECT 	@dteBeginDate = ISNULL(MAX(CompletedDateTime), GetDate())	
FROM 	mapFileLoadLog
WHERE 	mapJobsID = @intJobsID 
AND 	LoadSuccess = 1


--Insert the New Header
INSERT INTO DataOutPtekCeridianCOBRAHeader 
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
		[DataType],
		[Database]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'H',
		'PTEK HOLDINGS INC',
		'593090113',
		CONVERT(varchar,@dteBeginDate,112),
		CONVERT(varchar,GetDate(),112),
		CONVERT(varchar,GetDate(),112),
		'ALL',
		'COBRA'
		)


/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutPtekCeridianCOBRATrailer 
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID


--Get Counts of the Records
SELECT 	@intCountParticipant = ISNULL(Count(*),0)
FROM 	DataOutPtekCeridianCOBRAParticipant
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(
			ErrorFlag IS NULL 
		OR ErrorFlag <= 0
		)

	
SELECT 	@intCountDependent = ISNULL(Count(*),0)
FROM 	DataOutPtekCeridianCOBRADependent
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(
			ErrorFlag IS NULL 
		OR ErrorFlag <= 0
		)


--Insert the new Trailer
INSERT INTO DataOutPtekCeridianCOBRATrailer 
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
		'PTEK HOLDINGS INC',
		'593090113',
		CONVERT(varchar,@dteBeginDate,112),
		CONVERT(varchar,GetDate(),112),
		CONVERT(varchar,GetDate(),112),
		@intCountParticipant + @intCountDependent,
		@intCountParticipant,
		@intCountDependent
		)


/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_ZeroPad	@intEmployersID, @intJobsID

--Update Dates to the Correct format
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'DOB'			,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'QEDate'		,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'BenTermDt'		,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'HireDate'		,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'WaitBeginDt'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRAParticipant', 'MedCovDt'		,112

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRADependent', 	'DOB'			,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRADependent', 	'WaitBeginDt'	,112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekCeridianCOBRADependent', 	'MedCovDt'		,112




SET @varLogMsg = 'HEADER / TRAILER'	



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
