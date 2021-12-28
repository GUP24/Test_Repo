CREATE PROCEDURE stage.sp_TrackChanges_Unum_Record8_DW_Load  
        (    
          @intClientID		 as int,     
          @intJobID			 as int, 
          @intJobRunLogID	 as int,    
          @intTestMode		 as int,    
          @intAuditMode		 as int,
          @intTrackChanges	 as int         
        )    
  
  
AS  

/******************************************************************  
Purpose :	This Proc will perform post-track change logic to the
			Unum Record8 DW Loads
  
Inputs  :   ClientID  
			JobID  
			LoadLogID  
			TestMode  
			AuditMode  
			Print SQL Only    
  
Returns :   None  
  
Authors :	Jeremy Gannaway   05/12/2011
  
History:   
  
Notes:   

Example:	EXEC dbo.[sp_TrackChanges_Unum_Record8_DW_Load]	@intClientID=20036, 
														@intJobID=1590, 
														@intJobRunLogID =-1,
														@intTestMode=0,
														@intAuditMode=0,
														@intTrackChanges=1
														
*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

SET  @varSPName = 'sp_TrackChanges_Unum_Record8_DW_Load'  

/*************************************************************************  
 Update Terms Already Reported  
*************************************************************************/  
SET @varLogMsg = 'Update Terms Already Reported'  

UPDATE dw
SET mapErrorCode = 99
FROM UnumTCSRecord8 dw
	INNER JOIN ArchiveUnumTCSRecord8History dwA
		ON dw.mapJobID = dwA.mapJobID
		AND dw.mapDirectionFlag = dwA.mapDirectionFlag
		AND dw.EmployeeID = dwA.EmployeeID 
		AND dw.mapActionCode = dwA.mapActionCode
WHERE dw.mapJobID = @intJobID
	AND dw.mapDirectionFlag = 0
	AND dw.mapActionCode = 'T'
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************  
 Dynamic Mapping 2
*************************************************************************/  
SET @varLogMsg = 'Dynamic Mapping 2'  
  
EXEC sp_br_DataIO_DynamicMapping @intClientID,  
         @intJobID,  
         1,  
         @intJobRunLogID,  
         2

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Archive Data - sp_BATL_Archive_Table
*************************************************************************/ 
IF(@intTestMode = 0)
BEGIN

UPDATE dw
SET mapErrorCode = NULL
FROM UnumTCSRecord8 dw
WHERE dw.mapJobID = @intJobID
	AND dw.mapDirectionFlag = 0
	AND dw.mapActionCode = 'T'  

SET  @varLogMsg = 'sp_BATL_Archive_Table'

EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 0, 1626, 'EmployeeID'		--Demo
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 0, 1627, 'EmployeeID,Policy' --Coverage
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 0, 1628, 'EmployeeID'		--Deduction
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 0, 1629, 'EmployeeID'		--FMLA1
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 0, 1630, 'EmployeeID'		--FMLA2
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 0, 1632, 'EmployeeID'		--Record 8

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
END

--Clear Temp Archive Data
DELETE FROM ArchiveUnumTCSCoverage WHERE mapJobID = @intJobID
DELETE FROM ArchiveUnumTCSDeduction WHERE mapJobID = @intJobID
DELETE FROM ArchiveUnumTCSDemo WHERE mapJobID = @intJobID
DELETE FROM ArchiveUnumTCSFMLA1 WHERE mapJobID = @intJobID
DELETE FROM ArchiveUnumTCSFMLA2 WHERE mapJobID = @intJobID
DELETE FROM ArchiveUnumTCSHeader WHERE mapJobID = @intJobID
DELETE FROM ArchiveUnumTCSRecord8 WHERE mapJobID = @intJobID
DELETE FROM ArchiveUnumTCSTrailer WHERE mapJobID = @intJobID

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
