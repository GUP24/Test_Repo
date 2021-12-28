CREATE PROCEDURE stage.sp_CustomTrackChange_Standard_V02    
(    
 @intClientID  as int,    
 @intJobID   as int,    
 @intJobRunLogID  as int,    
 @intTestMode  as int,    
 @intAuditMode  as int,    
 @intTrackChanges as int    
)    
    
AS    
    
/************************************************************************************************    
Purpose : This Proc will join to an archive table and compare changes for SSN And LastName,    
     relevant fields will be updated if necessary.It will also compare remaining fields    
     and change their values to null if they are the same.    
    
Returns : None    
    
Authors : Rebecca Curran 10/07/13    
    
History:    
    
Notes:    
    
************************************************************************************************/    
    
    
DECLARE @varStoredProc varchar(200)    
DECLARE @varLogMsg  varchar(500)    
DECLARE @vcRegValue  varchar(255)    
DECLARE @varSPName  varchar(200)    
DECLARE @varMessage  varchar(200)    
DECLARE @iRowCount  INT    
/*    
 DECLARE @intClientID  int    
 DECLARE @intJobID   int    
 DECLARE @intJobRunLogID  int    
 DECLARE @intTestMode  int    
 DECLARE @intAuditMode  int    
 DECLARE @intTrackChanges int    
    
 SET  @intClientID  = 7002    
 SET  @intJobID    = 3125    
 SET  @intJobRunLogID  = -1    
 SET  @intTestMode   = 0    
 SET  @intAuditMode  = 0    
 SET  @intTrackChanges = 1    
*/    
    
BEGIN TRY    
SET @varStoredProc = 'sp_CustomTrackChange_Standard_V02'    
    
IF (@intTrackChanges=1)    
BEGIN    
    
--join to an archive table and compare changes for SSN    
SET @varLogMsg = 'join to an archive table and compare changes for SSN'    
    
UPDATE DI    
SET DI.Field2 = ARC.Field1    
    
FROM DataIOGenericbSwift DI    
INNER JOIN ArchiveDataIOGenericbSwift ARC    
ON DI.KeyField1 = ARC.KeyField1 AND DI.mapJobID = ARC.mapJobID AND DI.Field1 != ARC.Field1    
WHERE DI.mapJobID = @intJobID    
    
SET @iRowCount = @@ROWCOUNT    
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
--join to an archive table and compare changes for LASTNAME    
SET @varLogMsg = 'join to an archive table and compare changes for Lastname'    
    
UPDATE DI    
SET DI.Field6 = ARC.Field5    
    
FROM DataIOGenericbSwift DI    
INNER JOIN ArchiveDataIOGenericbSwift ARC    
ON DI.KeyField1 = ARC.KeyField1 AND DI.mapJobID = ARC.mapJobID AND DI.Field5 != ARC.Field5    
WHERE DI.mapJobID = @intJobID    
    
SET @iRowCount = @@ROWCOUNT    
    
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
--Set Field to NULL if archive value is the same    
SET @varLogMsg = 'Set Field to NULL if archive value is the same  '    
    
INSERT INTO DataIOGeneric_5    
 ([mapJobID]    
 ,[mapJobRunLogID]    
 ,[mapDirectionFlag]    
 ,[mapSystemID]    
 ,[mapClientID]    
 ,[mapRecordType]    
 ,[mapActionCode]    
 ,[mapErrorCode]    
    
 ,[KeyField1]    
 ,[KeyField2]    
 ,[KeyField3]    
 ,[Field1]    
 ,[Field2]    
 ,[Field3]    
 ,[Field4]    
 ,[Field5]    
 ,[Field6]    
 ,[Field7]    
 ,[Field8]    
 ,[Field9]    
 ,[Field10]    
 ,[Field11]    
 ,[Field12]    
 ,[Field13]    
 ,[Field14]    
 ,[Field15]    
 ,[Field16]    
 ,[Field17])    
SELECT DISTINCT     
  D.mapJobID    
 ,D.mapJobRunLogID    
 ,D.mapDirectionFlag -- **could set to 1 to avoid archiving data**    
 ,D.mapSystemID    
 ,D.mapClientID    
 ,D.mapRecordType    
 ,D.mapActionCode    
 ,D.mapErrorCode    
    
 ,D.KeyField1    
 ,D.KeyField2    
 ,D.KeyField3    
 ,D.Field1    
 ,CASE WHEN ISNULL(D.Field2,'') = ISNULL(A.Field2,'') THEN '' ELSE D.Field2 END    
 ,CASE WHEN ISNULL(D.Field3,'') = ISNULL(A.Field3,'') THEN '' ELSE D.Field3 END    
 ,CASE WHEN ISNULL(D.Field4,'') = ISNULL(A.Field4,'') THEN '' ELSE D.Field4 END    
 ,D.Field5    
 ,CASE WHEN ISNULL(D.Field6,'') = ISNULL(A.Field6,'') THEN '' ELSE D.Field6 END    
 ,D.Field7    
 ,CASE WHEN ISNULL(D.Field8,'') = ISNULL(A.Field8,'') THEN '' ELSE D.Field8 END    
 ,CASE WHEN ISNULL(D.Field9,'') = ISNULL(A.Field9,'') THEN '' ELSE D.Field9 END    
 ,CASE WHEN ISNULL(D.Field10,'') = ISNULL(A.Field10,'') THEN '' ELSE D.Field10 END    
 ,CASE WHEN ISNULL(D.Field11,'') = ISNULL(A.Field11,'') THEN '' ELSE D.Field11 END    
 ,CASE WHEN ISNULL(D.Field12,'') = ISNULL(A.Field12,'') THEN '' ELSE D.Field12 END    
 ,CASE WHEN ISNULL(D.Field13,'') = ISNULL(A.Field13,'') THEN '' ELSE D.Field13 END    
 ,CASE WHEN ISNULL(D.Field14,'') = ISNULL(A.Field14,'') THEN '' ELSE D.Field14 END    
 ,CASE WHEN ISNULL(D.Field15,'') = ISNULL(A.Field15,'') THEN '' ELSE D.Field15 END    
 ,CASE WHEN ISNULL(D.Field16,'') = ISNULL(A.Field16,'') THEN '' ELSE D.Field16 END    
 ,CASE WHEN ISNULL(D.Field17,'') = ISNULL(A.Field17,'') THEN '' ELSE D.Field17 END    
FROM DataIOGenericBSWIFT D    
INNER JOIN ArchiveDataIOGenericBSWIFT A    
 ON D.mapJobID = A.mapJobID    
 AND D.KeyField1 = A.KeyField1    
 AND D.KeyField2 = A.KeyField2    
 AND D.KeyField3 = A.KeyField3    
WHERE D.mapJobID = @intJobID    
 AND ( D.mapActionCode = 'C'  OR D.mapActionCode = 'T' )  
 AND D.mapErrorCode IS NULL    
    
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
 Log Error and Conclude Job Logging to mapDataProcessorMonitor    
 *************************************************************************/    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0    
    
 RAISERROR(@varMessage, 16, 1)    
     
END CATCH; 

go
dba.stagetodbo
go
