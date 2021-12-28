CREATE PROCEDURE	stage.sp_PreJobLogic_HCAMercer_DW_Load
						(  
							@intClientID	  	as int,   
							@intJobID    		as int 
						)  


AS

/******************************************************************
Purpose :	This Proc will run logic prior to the core logic to setup
			the data correctly.  This job has a change file and a 
			full file as inputs, so it requires some special handling
			to convert the change file to a full data set.

Inputs  :   ClientID
			JobID
		
Returns :   None

Authors	:	Jeremy Gannaway			05/11/2010

History:	

Notes:		

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)
DECLARE	@vcRegValue				varchar(255)
DECLARE @intJobRunLogID			int

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID			int

	SET 	@intClientID		= 20018
	SET		@intJobID 			= 1584
*/

SET @varStoredProc	= 'sp_PreJobLogic_HCAMercer_DW_Load'

/*************************************************************************  
  Get JobRunLogID  
*************************************************************************/  
SET @varLogMsg = 'Get JobRunLogID'  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'CurrentJobRunLogID',  
       @vcRegValue OUTPUT  
         
SET  @intJobRunLogID = @vcRegValue  

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*************************************************************************  
  Delete Header And Trailer Records
*************************************************************************/  
SET @varLogMsg = 'Delete Header And Trailer Records' 

DELETE FROM DataIOGeneric
WHERE mapJobID = @intJobID
	AND LEFT(Field1, 1) IN ('H','T')

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*************************************************************************  
  Set KeyFields for Incoming Data
*************************************************************************/  
SET @varLogMsg = 'Set KeyFields for Incoming Data' 

INSERT INTO DataIOGeneric_1 (
	mapDataChangeDate, 
	mapJobID, 
	mapJobRunLogID, 
	mapDirectionFlag, 
	mapSystemID, 
	mapClientID, 
	mapRecordType, 
	mapActionCode, 
	mapErrorCode, 
	KeyField1, 
	KeyField2, 
	KeyField3, 
	Field1, 
	Field2, 
	Field3, 
	Field4, 
	Field5, 
	Field6, 
	Field7, 
	Field8, 
	Field9, 
	Field10, 
	Field11, 
	Field12, 
	Field13, 
	Field14, 
	Field15, 
	Field16, 
	Field17, 
	Field18, 
	Field19, 
	Field20, 
	Field21, 
	Field22, 
	Field23, 
	Field24, 
	Field25, 
	Field26, 
	Field27, 
	Field28, 
	Field29, 
	Field30, 
	Field31, 
	Field32, 
	Field33, 
	Field34, 
	Field35, 
	Field36)
SELECT DISTINCT
	mapDataChangeDate, 
	mapJobID, 
	mapJobRunLogID, 
	mapDirectionFlag, 
	mapSystemID, 
	mapClientID, 
	mapRecordType, 
	mapActionCode, 
	mapErrorCode, 
	Field3, 
	Field3, 
	Field3, 
	Field1, 
	Field2, 
	Field3, 
	Field4, 
	Field5, 
	Field6, 
	Field7, 
	Field8, 
	Field9, 
	Field10, 
	Field11, 
	Field12, 
	Field13, 
	Field14, 
	Field15, 
	Field16, 
	Field17, 
	Field18, 
	Field19, 
	Field20, 
	Field21, 
	Field22, 
	Field23, 
	Field24, 
	Field25, 
	Field26, 
	Field27, 
	Field28, 
	Field29, 
	Field30, 
	Field31, 
	Field32, 
	Field33, 
	Field34, 
	Field35, 
	Field36
FROM DataIOGeneric
WHERE mapJobID = @intJobID
	AND Field1 = 'D'

DELETE
FROM DataIOGeneric
WHERE mapJobID = @intJobID
	AND Field1 = 'D'
	
UPDATE DataIOGeneric
SET KeyField1 = Field2,
	KeyField2 = Field2,
	KeyField3 = Field2
WHERE mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*************************************************************************  
  Archive the Change File Data
*************************************************************************/  
SET @varLogMsg = 'Archive the Change File Data' 

EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'DisableArchiveDeletion',  
       @vcRegValue OUTPUT  

UPDATE mapJobsRegistry
SET Value = '1' 
WHERE mapJobsID = @intJobID
	AND KeyValue = 'DisableArchiveDeletion'

EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1531, 'KeyField1,KeyField2,KeyField3', 1, 1

UPDATE mapJobsRegistry
SET Value = @vcRegValue
WHERE mapJobsID = @intJobID
	AND KeyValue = 'DisableArchiveDeletion'
 
EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*************************************************************************  
  Populate a Full Data Set 
*************************************************************************/  
SET @varLogMsg = 'Populate a Full Data Set' 

DELETE FROM DataIOGeneric_1
WHERE mapJobID = @intJobID

INSERT INTO DataIOGeneric_1
   (mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID, 	
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13,
	Field14,
	Field15,
	Field16,
	Field17,
	Field18,
	Field19,
	Field20,
	Field21,
	Field22,
	Field23,
	Field24,
	Field25,
	Field26,
	Field27,
	Field28,
	Field29,
	Field30,
	Field31,
	Field32,
	Field33,
	Field34,
	Field35,
	Field36,
	Field37,
	Field38,
	Field39,
	Field40)
SELECT     
	@intJobID,
	@intJobRunLogID,
	1,
	1,
	@intClientID, 
	H.KeyField1,
	H.KeyField2,
	H.KeyField3,
	H.Field1,
	H.Field2,
	H.Field3,
	H.Field4,
	H.Field5,
	H.Field6,
	H.Field7,
	H.Field8,
	H.Field9,
	H.Field10,
	H.Field11,
	H.Field12,
	H.Field13,
	H.Field14,
	H.Field15,
	H.Field16, 
	H.Field17,
	H.Field18,
	H.Field19,
	H.Field20,
	H.Field21,
	H.Field22,
	H.Field23,
	H.Field24,
	H.Field25,
	H.Field26,
	H.Field27,
	H.Field28,
	H.Field29,
	H.Field30,
	H.Field31,
	H.Field32,
	H.Field33,
	H.Field34,
	H.Field35,
	H.Field36,
	H.Field37,
	H.Field38,
	H.Field39,
	H.Field40
FROM ArchiveDataIOGeneric_1History H
WHERE H.mapJobID = @intJobID
	AND H.mapDirectionFlag = 1 
	AND H.mapArchiveIsCurrent = 1

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


RETURN

ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)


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

