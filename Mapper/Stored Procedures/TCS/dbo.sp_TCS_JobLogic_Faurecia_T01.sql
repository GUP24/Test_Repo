CREATE PROCEDURE stage.sp_TCS_JobLogic_Faurecia_T01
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
Purpose :	Perform custom job logic for the Faurecia T01
  
Inputs  :   

Returns :   None  
  
Authors :	Jeremy Gannaway		10/23/2011			QC# 140558
  
History:    Jeremy Gannaway		02/09/2012			QC# 140558
			-Added mapping for HoursWorkedInLast12Months and ReportingGroup
 
Notes:  
 
*******************************************************************/  

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID			int
	DECLARE @intSystemID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 22037
	SET		@intJobID 			= 1711
	SET		@intSystemID		= 1
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
	
	EXEC sp_TCS_JobLogic_Faurecia_T01	@intClientID,
									@intJobID,
									@intSystemID,
									@intJobRunLogID,
									@intTestMode,
									@intAuditMode,
									@intTrackChanges
*/

  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE	@vcRegValue			varchar(255)

SET  @varSPName = 'sp_TCS_JobLogic_Faurecia_T01' 

/******************************************************************  
  Error Out One of the Header Records
*******************************************************************/   
SET @varLogMsg = 'Error Out One of the Header Records'   
  
UPDATE H
SET mapErrorCode = '99'
FROM DataIOTCSHeader H
WHERE H.mapJobID = @intJobID
	AND H.mapDirectionFlag = 0
	AND H.mapRecordID = (SELECT TOP 1 mapRecordID
						 FROM DataIOTCSHeader
						 WHERE mapJobID = @intJobID
							AND mapDirectionFlag = 0)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
  Map Original Hire Date
*******************************************************************/   
SET @varLogMsg = 'Map Original Hire Date'   
  
UPDATE D
SET OriginalHireDate = RTRIM(LTRIM(F.Filler26))
FROM DataIOTCSDemo D
	INNER JOIN DataIOTCSFMLA2 F
		ON D.mapJobID = F.mapJobID
		AND D.mapDirectionFlag = F.mapDirectionFlag
		AND D.EmployeeID = F.EmployeeID
WHERE D.mapJobID = @intJobID
	AND D.mapDirectionFlag = 0
	
--Clear Filler
UPDATE F
SET Filler26 = NULL
FROM DataIOTCSFMLA2 F
WHERE F.mapJobID = @intJobID
	AND F.mapDirectionFlag = 0

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
  Map HoursWorkedInPast12Months 
*******************************************************************/   
SET @varLogMsg = 'Map HoursWorkedInPast12Months'   

UPDATE DataIOTCSFMLA2
SET HoursWorkedInPast12Months = '125000'
WHERE mapJobID = @intJobId
	AND mapDirectionFlag = 0

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
  Map ReportingGroup 
*******************************************************************/   
SET @varLogMsg = 'Map ReportingGroup'   

UPDATE F
SET ReportingGroup = '000999'
FROM DataIOTCSFMLA2 F
WHERE F.mapJobID = @intJobId
	AND F.mapDirectionFlag = 0

UPDATE F
SET ReportingGroup = RIGHT(REPLICATE('0',6) + C.Division, 6)
FROM DataIOTCSFMLA2 F
	INNER JOIN DataIOTCSCoverage C
		ON F.EmployeeID = C.EmployeeID
		AND F.mapJobID = C.mapJobId
		AND F.mapDirectionFlag = C.mapDirectionFlag
WHERE F.mapJobID = @intJobId
	AND F.mapDirectionFlag = 0
	AND C.Product = '0469'
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  

/******************************************************************  
  Update Trailer Record Counts
*******************************************************************/   
SET @varLogMsg = 'Update Trailer Record Counts'   
  
IF NOT EXISTS (SELECT * FROM DataIOTCSTrailer WHERE mapJobID = @intJobID)
BEGIN
	INSERT INTO DataIOTCSTrailer (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID, 	
		RecordType,
		CustomerNumber)
	SELECT
		@intJobID,
		@intJobRunLogID,
		0,
		1,
		@intClientID,
		'99',
		'330949696'		
END

EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID 

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  


RETURN  
  
ERRORHANDLER:  
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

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
