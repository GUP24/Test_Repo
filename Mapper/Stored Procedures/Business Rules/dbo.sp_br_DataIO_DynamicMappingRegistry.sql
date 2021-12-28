CREATE PROCEDURE stage.sp_br_DataIO_DynamicMappingRegistry
(
   @intJobID as int,
   @intJobRunLogID as int,
   @varSQL as varchar(8000) OUTPUT,
   @bitPrint as bit = 0
)

AS 

BEGIN TRY
/******************************************************************  
Purpose : This Proc will return all registry key values starting with DMR_<RegKeyValue>
          to replace any instances of @var<RegKeyValue>
          
          This is used to allow registry key modification for BA/EDI analysts on fields 
          updated occasionally via dynamic mapping (plan year constants for example)
  
Inputs  :   intJobID  
            intJobRunLogID

Outputs :   varSQL - SQL returned with all @var tokens replaced with Value field from KeyValue in JobRegistry            
   
    
Returns :   None  
  
Authors :   Richard W Collins    6/15/2016    QC #205687 and 205541-205543
  
History: 
  
 
Example:

DECLARE @intJobID as int = 2994
DECLARE @intJobRunLogID as int = -1
DECLARE @varSQL as varchar(8000) = ''


SET @varSQL = 'SELECT @varAthensClarke_FSA_Plan_ID as PlanID,* FROM mapJobs where mapJobsID = 2994'

EXEC sp_br_DataIO_DynamicMappingRegistry @intJobID, @intJobRunLogID, @varSQL, 1

PRINT @varSQL


******************************************************************/

SET NOCOUNT ON


DECLARE @intRecordCount as int = 0
DECLARE @intTotalRecords as int

DECLARE @v1 as varchar(8000)
DECLARE @v2 as varchar(8000)
DECLARE @r1 as varchar(8000)

DECLARE @varSPName as varchar(255)
DECLARE @varMessage as varchar(255)


SELECT @varSPName = OBJECT_NAME(@@PROCID)


CREATE TABLE #t1
(
	RecordID int identity(1,1) NOT NULL,
	RegKeyName varchar(255) NULL,
	TokenKeyName varchar(255) NULL
)


INSERT INTO #t1 (RegKeyName, TokenKeyName)
Select KeyValue as RegKeyName, '@var' + RIGHT(KeyValue,len(KeyValue)-4) as TokenKeyName
FROM mapJobsRegistry
WHERE mapJobsID in (-1,@intJobID)
and keyvalue like 'DMR_%'


SELECT   @intTotalRecords = count(*)
FROM #t1

WHILE (@intRecordCount < @intTotalRecords)
BEGIN

  SET @intRecordCount = @intRecordCount + 1

  SELECT @v1 = t.RegKeyName,
         @v2 = t.TokenKeyName
  FROM #t1 t
  WHERE RecordID = @intRecordCount

  IF(EXISTS(SELECT * FROM mapJobsRegistry WHERE mapJobsID = @intJobID and KeyValue = @v1))
  BEGIN
  
    SELECT @r1 = [Value]
    FROM mapJobsRegistry
    WHERE mapJobsID = @intJobID
    AND [KeyValue] = @v1

    IF(@bitPrint = 1)
    BEGIN
      PRINT 'PASS #' + CAST( @intRecordCount as varchar)
      PRINT 'SQL BEFORE = ' + @varSQL
      PRINT 'RegKey = ' + @v1
      PRINT 'TokenValue (REPLACE) = ' + @v2
      PRINT 'RegValue (WITH THIS) = ' + @r1
    END
    
    SELECT @varSQL = REPLACE(@varSQL,@v2,@r1)
    
    IF(@bitPrint = 1)
    BEGIN
    

    --  PRINT 'SQL AFTER = ' + @varSQL
      PRINT 'PASS #' + CAST( @intRecordCount as varchar) + ' End'
      PRINT '---------------------'
      
    END

    
  END
  

END


DROP TABLE #t1


 




END TRY

	Begin Catch
		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage =' - Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

		RaisError (@varMessage, 16, 1)
	End Catch

go
dba.stagetodbo
go
