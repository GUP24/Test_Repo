CREATE PROCEDURE stage.sp_JobLogic_Unum_Record8_DW_Load
						(  
							@intClientID	  	as int,   
							@intJobID    		as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode  		as int,  
							@intAuditMode  		as int,  
							@intTrackChanges	as int  
						)  


AS

/******************************************************************
Purpose :	This Proc will run logic for Unum Record8 DW Load Jobs			

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Jeremy Gannaway			05/12/2011

History:	

Notes:		

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)
DECLARE @vcRegValue				varchar(255) 

/*
DECLARE	@intClientID		int
DECLARE	@intJobID			int
DECLARE	@intJobRunLogID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int
DECLARE @intSystemID		int

SET 	@intClientID		= 20026
SET		@intJobID 			= 1548
SET		@intJobRunLogID		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0
SEt		@intSystemID		= 3

exec sp_JobLogic_Unum_Record8_DW_Load
							@intClientID	  	,   
							@intJobID    		,
							@intSystemID		,
							@intJobRunLogID		,
							@intTestMode  		,  
							@intAuditMode  		,  
							@intTrackChanges	  
*/

SET @varSPName	= 'sp_JobLogic_Unum_Record8_DW_Load'	

/*************************************************************************
 Scrub DEV Data
*************************************************************************/ 
IF ((SELECT DatabaseName FROM mapServerAddresses WHERE mapServerAddressesID = 10) = 'DEVELOPMENT')
BEGIN
	
	SET @varLogMsg = 'Scrubb DEV Data'  
	
	UPDATE UnumTCSRecord8
	SET EmployeeID = EmployeeID + SPACE(20)
	WHERE mapJobID = @intJobID
	
	--scrubb empid		
	UPDATE DW
	SET EmployeeID = RIGHT(EmployeeID, 1) + 
							SUBSTRING(EmployeeID, 4, 1) + 
							SUBSTRING(EmployeeID, 2, 1) + 
							SUBSTRING(EmployeeID, 16, 1) + 
							SUBSTRING(EmployeeID, 18, 1) + 
							SUBSTRING(EmployeeID, 5, 1) + 
							SUBSTRING(EmployeeID, 3, 1) + 
							SUBSTRING(EmployeeID, 17, 1) + 
							SUBSTRING(EmployeeID, 19, 1) + 
							SUBSTRING(EmployeeID, 7, 1) + 
							SUBSTRING(EmployeeID, 9, 1) + 
							SUBSTRING(EmployeeID, 15, 1) + 
							SUBSTRING(EmployeeID, 13, 1) + 
							SUBSTRING(EmployeeID, 6, 1) + 
							SUBSTRING(EmployeeID, 8, 1) + 
							SUBSTRING(EmployeeID, 14, 1) + 
							SUBSTRING(EmployeeID, 12, 1) + 
							SUBSTRING(EmployeeID, 10, 1) + 
							SUBSTRING(EmployeeID, 11, 1) + 
							LEFT(EmployeeID, 1)
	FROM UnumTCSRecord8 DW
	WHERE mapJobID = @intJobID
		
	UPDATE UnumTCSRecord8
	SET EmployeeID = CASE 
		WHEN EmployeeID IS NOT NULL 
		THEN  REPLACE(EmployeeID, ' ', '') 
		END
	WHERE mapJobID = @intJobID	
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END	
END

/*************************************************************************
 Copy Data - Inbound to Outbound
*************************************************************************/ 
SET		@varLogMsg = 'Copy the UnumTCSHeader table - Inbound to Outbound'

SELECT	*
INTO	#tmpUnumTCSHeader
FROM	UnumTCSHeader
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= 1
	
UPDATE	#tmpUnumTCSHeader
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= 0

ALTER TABLE #tmpUnumTCSHeader DROP COLUMN mapRecordID

INSERT INTO	UnumTCSHeader
SELECT	*
FROM	#tmpUnumTCSHeader

DROP TABLE	#tmpUnumTCSHeader

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
----------------------------------------------------------------------------
SET		@varLogMsg = 'Copy the UnumTCSDemo table - Inbound to Outbound'

SELECT	*
INTO	#tmpUnumTCSDemo
FROM	UnumTCSDemo
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= 1
	
UPDATE	#tmpUnumTCSDemo
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= 0

ALTER TABLE #tmpUnumTCSDemo DROP COLUMN mapRecordID

INSERT INTO	UnumTCSDemo
SELECT	*
FROM	#tmpUnumTCSDemo

DROP TABLE	#tmpUnumTCSDemo

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
----------------------------------------------------------------------------
SET		@varLogMsg = 'Copy the UnumTCSCoverage table - Inbound to Outbound'

SELECT	*
INTO	#tmpUnumTCSCoverage
FROM	UnumTCSCoverage
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= 1
	
UPDATE	#tmpUnumTCSCoverage
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= 0

ALTER TABLE #tmpUnumTCSCoverage DROP COLUMN mapRecordID

INSERT INTO	UnumTCSCoverage
SELECT	*
FROM	#tmpUnumTCSCoverage

DROP TABLE	#tmpUnumTCSCoverage

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
----------------------------------------------------------------------------
SET		@varLogMsg = 'Copy the UnumTCSDeduction table - Inbound to Outbound'

SELECT	*
INTO	#tmpUnumTCSDeduction
FROM	UnumTCSDeduction
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= 1
	
UPDATE	#tmpUnumTCSDeduction
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= 0

ALTER TABLE #tmpUnumTCSDeduction DROP COLUMN mapRecordID

INSERT INTO	UnumTCSDeduction
SELECT	*
FROM	#tmpUnumTCSDeduction

DROP TABLE	#tmpUnumTCSDeduction

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
----------------------------------------------------------------------------
SET		@varLogMsg = 'Copy the UnumTCSFMLA1 table - Inbound to Outbound'

SELECT	*
INTO	#tmpUnumTCSFMLA1
FROM	UnumTCSFMLA1
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= 1
	
UPDATE	#tmpUnumTCSFMLA1
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= 0

ALTER TABLE #tmpUnumTCSFMLA1 DROP COLUMN mapRecordID

INSERT INTO	UnumTCSFMLA1
SELECT	*
FROM	#tmpUnumTCSFMLA1

DROP TABLE	#tmpUnumTCSFMLA1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
----------------------------------------------------------------------------
SET		@varLogMsg = 'Copy the UnumTCSFMLA2 table - Inbound to Outbound'

SELECT	*
INTO	#tmpUnumTCSFMLA2
FROM	UnumTCSFMLA2
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= 1
	
UPDATE	#tmpUnumTCSFMLA2
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= 0

ALTER TABLE #tmpUnumTCSFMLA2 DROP COLUMN mapRecordID

INSERT INTO	UnumTCSFMLA2
SELECT	*
FROM	#tmpUnumTCSFMLA2

DROP TABLE	#tmpUnumTCSFMLA2

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
----------------------------------------------------------------------------
SET		@varLogMsg = 'Copy the UnumTCSTrailer table - Inbound to Outbound'

SELECT	*
INTO	#tmpUnumTCSTrailer
FROM	UnumTCSTrailer
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= 1
	
UPDATE	#tmpUnumTCSTrailer
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= 0

ALTER TABLE #tmpUnumTCSTrailer DROP COLUMN mapRecordID

INSERT INTO	UnumTCSTrailer
SELECT	*
FROM	#tmpUnumTCSTrailer

DROP TABLE	#tmpUnumTCSTrailer

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
----------------------------------------------------------------------------
SET		@varLogMsg = 'Copy the UnumTCSRecord8 table - Inbound to Outbound'

SELECT	*
INTO	#tmpUnumTCSRecord8
FROM	UnumTCSRecord8
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= 1
	
UPDATE	#tmpUnumTCSRecord8
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= 0

ALTER TABLE #tmpUnumTCSRecord8 DROP COLUMN mapRecordID

INSERT INTO	UnumTCSRecord8
SELECT	*
FROM	#tmpUnumTCSRecord8

DROP TABLE	#tmpUnumTCSRecord8

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error: There was a problem with ' + @varLogMsg + '.'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
