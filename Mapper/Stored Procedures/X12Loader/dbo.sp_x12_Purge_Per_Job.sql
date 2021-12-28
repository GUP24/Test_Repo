CREATE PROCEDURE stage.sp_x12_Purge_Per_Job 	
	(
		@intJobID int 	  
	)
AS

/******************************************************************  
Purpose : This Proc will clear the x12IO tables per mapJobID.  
  
Inputs  :   JobID  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		08/10/2011  
  
History	:	

Notes:  

DECLARE @intJobID int
SET @intJobID = 9999

EXEC sp_x12_Purge_x12_Per_Job @intJobID

*******************************************************************/  

DECLARE @intError   int  
DECLARE @varMessage   varchar(2000)  
DECLARE @varSPName   varchar(100)  
DECLARE @varLogMsg   varchar(255) 

DECLARE @varSQL     varchar(8000)  
DECLARE @recordCount   int  
DECLARE @recordPosition   int
DECLARE @varTableName   varchar(100) 

SET	@varSPName = 'sp_DataIO_Purge_Per_Job'  
  
SET	@varLogMsg = 'Purge the x12IO tables'

-- Create Temp table to hold table names
CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableName varchar(100))

INSERT INTO #tmpTables (TableName)  
SELECT DISTINCT Name 
FROM sys.objects 
WHERE type = 'U' 
AND Name LIKE 'x12IO%'

SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpTables 

-- Loop through all the tables   
WHILE (@recordPosition <= @recordCount)  
	BEGIN
		SELECT  @varTableName	= TableName 
		FROM	#tmpTables  
		WHERE	recordPosition	= @recordPosition  
		    
		SET @varSQL = 'DELETE FROM ' + @varTableName + ' WHERE mapJobId = ' + CAST(@intJobID as varchar)

		EXEC (@varSQL) 
		
		SET	@recordPosition = @recordPosition + 1
	END

DROP TABLE #tmpTables

EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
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
   WHEN 1 THEN 'Error - There was a problem deleting from the x12IO tables. '  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN 


go
dba.stagetodbo
go
