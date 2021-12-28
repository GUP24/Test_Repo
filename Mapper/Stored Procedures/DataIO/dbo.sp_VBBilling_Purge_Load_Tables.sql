CREATE PROCEDURE stage.sp_VBBilling_Purge_Load_Tables  
(
	@intJobID			int,
	@bitPrintSQLOnly	bit = 0   
)
  
AS  
  
/******************************************************************  
Purpose	:	This Proc will clear the VBBilling load tables (tables 
			filled by SSIS pacakge) per mapJobID.

Inputs	:	JobID  
    
Returns	:	None  
  
Authors	:	Jeremy Gannaway		02/13/2012
  
History	:	

Notes	:

*******************************************************************/  
  
DECLARE @intError		int  
DECLARE @varMessage		varchar(2000)  
DECLARE @varSPName		varchar(100)  
DECLARE @varLogMsg		varchar(255)  
   
DECLARE @varSQL			varchar(8000)  
DECLARE @recordCount	int  
DECLARE @recordPosition	int
DECLARE @varTableName	varchar(100) 
  
  
SET	@varSPName = 'sp_VBBilling_Purge_Load_Tables'  
  
SET	@varLogMsg = 'Purge the VBBilling Load tables'

CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableName varchar(100))

INSERT INTO #tmpTables (TableName)  
SELECT DISTINCT TABLE_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME LIKE 'voldm%'
	AND COLUMN_NAME IN ('mapJobID')

SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpTables 

-- Loop through all the tables   
WHILE (@recordPosition <= @recordCount)  
	BEGIN
		SELECT  @varTableName	= TableName 
		FROM	#tmpTables  
		WHERE	recordPosition	= @recordPosition  
		    
		SET @varSQL = 'DELETE FROM ' + @varTableName + ' WHERE mapJobId = ' + CAST(@intJobID as varchar)

		IF (@bitPrintSQLOnly = 1)
			PRINT (@varSQL)
		ELSE
			EXEC (@varSQL)
		
		SET	@recordPosition = @recordPosition + 1
	END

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
   WHEN 1 THEN 'Error - There was a problem deleting from the DataIO tables. '  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN 

go
dba.stagetodbo
go
