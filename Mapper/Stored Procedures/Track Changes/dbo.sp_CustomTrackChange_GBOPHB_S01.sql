create procedure stage.sp_CustomTrackChange_GBOPHB_S01                        
      (                        
       @intClientID    as int,                        
       @intJobID      as int,                        
       @intJobRunLogID  as int,                        
       @intTestMode    as int,                        
       @intAuditMode    as int,                        
       @intTrackChanges as int                        
      )                        
                        
                        
AS                      
                    
--EXEC DBA.STAGETODBO                        
                        
/******************************************************************                        
Purpose :                        
                   
                        
Returns : None                        
                        
Authors : Gaye Finn 01/08/2012               
                        
                    
                       
                        
Notes:                        
                        
*******************************************************************/                        
                        
                        
DECLARE @varStoredProc   varchar(200)                        
DECLARE @varLogMsg    varchar(500)                        
DECLARE @vcRegValue    varchar(255)                        
DECLARE @varSPName  varchar(200)                        
DECLARE @varMessage  varchar(200)                        
DECLARE @iRowCount INT                        
/*                        
 DECLARE @intClientID  int                        
 DECLARE @intJobID   int                        
 DECLARE @intJobRunLogID  int                        
 DECLARE @intTestMode  int                        
 DECLARE @intAuditMode  int                        
 DECLARE @intTrackChanges int                        
                        
 SET  @intClientID  = 7024                        
 SET  @intJobID    = 2404                        
 SET  @intJobRunLogID  = -1                        
 SET  @intTestMode   = 0                        
 SET  @intAuditMode  = 0                        
 SET  @intTrackChanges = 1                        
*/                        
                        
BEGIN TRY                        
SET @varStoredProc = 'sp_CustomTrackChange_GBOPHB_S01'                        
                        
IF (@intTrackChanges=1)                        
BEGIN                        
                        
                 
                        
SET @varLogMsg = 'Add New and ChaNged records to the table grouped by Employee Info. This is done so that only 1 record is sent per SSN'                        
                           
INSERT INTO DataIOGenericBSwift           
  ([mapDataChangeDate],             
 [mapJobID],             
 [mapJobRunLogID],             
 [mapDirectionFlag],             
 [mapSystemID],             
 [mapClientID],             
 [mapRecordType],             
 [KeyField1],             
 [KeyField2],             
 [KeyField3],             
 [Field1],             
 [Field2],             
 [Field3],             
 [Field4],             
 [Field5],             
 [Field6],             
 [Field7],             
 [Field8],             
 [Field9],             
 [Field10],             
 [Field11],             
 [Field12],             
 [Field13],             
 [Field14],             
 [Field15],             
 [Field16],             
 [Field17],             
 [Field18],             
 [Field19],             
 [Field20],             
 [Field21],             
 [Field22],             
 [Field23],             
 [Field24],             
 [Field25],         
 [Field26],        
 [Field27],             
 [Field28],        
 [Field29],             
 [Field30],             
 [Field31],        
[Field32],
 [Field33]               
)        
                 
(SELECT DISTINCT             
 GetDate(),             
 [mapJobID],             
 [mapJobRunLogID],             
 [mapDirectionFlag],             
 [mapSystemID],    
 [mapClientID],             
 'F',             
 [KeyField1],             
 [KeyField1],             
'GRP',             
 [Field1],             
 [Field2],             
 [Field3],             
 [Field4],             
 [Field5],             
 [Field6],             
 [Field7],             
 [Field8],             
 [Field9],             
 [Field10],             
 [Field11],             
 [Field12],             
 [Field13],             
 [Field14],             
 [Field15],             
 [Field16],             
 [Field17],           
 [Field18],             
 [Field19],             
 [Field20],             
 [Field21],             
 [Field22],             
 [Field23],             
 SUM(CAST([Field24] AS INT)),             
 SUM(CAST([Field25] AS INT)),             
 SUM(CAST([Field26] AS INT)),             
 SUM(CAST([Field27] AS INT)),             
 SUM(CAST([Field28] AS INT)),             
 SUM(CAST([Field29] AS INT)),             
 SUM(CAST([Field30] AS INT)),            
 SUM(CAST([Field31] AS INT)),             
 SUM(CAST([Field32] AS INT)),
 [Field33]          
                       
  FROM DataIOGenericBSWIFT       
WHERE mapJobId=@intJobID         
AND mapActionCode='A'       
AND mapRecordType='D'        
             
GROUP BY        
  [mapJobID],             
 [mapJobRunLogID],             
 [mapDirectionFlag],             
 [mapSystemID],             
 [mapClientID],             
[KeyField1],                     
 [Field1],             
 [Field2],             
 [Field3],             
 [Field4],             
 [Field5],             
 [Field6],             
 [Field7],             
 [Field8],             
 [Field9],             
 [Field10],             
 [Field11],             
 [Field12],             
 [Field13],             
 [Field14],             
 [Field15],             
 [Field16],             
 [Field17],             
 [Field18],             
 [Field19],             
 [Field20],             
 [Field21],             
 [Field22],             
 [Field23], 
  [Field33]               
 )                   
            
                     
SET @iRowCount = @@ROWCOUNT                        
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                        
                
                  
                       
END                        
                        
                        
END TRY                        
                        
 BEGIN CATCH                        
                        
                        
                        
      --Get the SP Name                        
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                        
                        
   -- Store the Error Message in the var                        
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                        
                        
   --This will Raise the Error with the SP Name :: Error Message Set Above                        
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                        
                        
   /*************************************************************************                        
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/ 
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                        
                        
                        
   RAISERROR(@varMessage, 16, 1)                        
                        
 END CATCH; 

go
dba.stagetodbo
go
