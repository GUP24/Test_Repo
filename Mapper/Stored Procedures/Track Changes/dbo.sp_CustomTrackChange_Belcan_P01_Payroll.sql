CREATE PROCEDURE stage.sp_CustomTrackChange_Belcan_P01_Payroll 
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
Update Employers ActionCode to 1 if their coverage is termed                                    
Update first 3 chars of StatusCode to TRX if their coverage is termed                                    
Update Field6 TerminationDate from MemberCoverage Table instead of Archive                                    
Update dates where ElectionTypeCode has been changed                   
Update Error out records where Field13 or Field16 or Field40 changes for specific PlanID's for AE File                                
                                    
Returns : None                                    
                                    
Authors : Patrick Killalea 03/June/2011                                    
                                    
History:                                    
P Killalea 11/August/2011  Added logic to update Field6 TerminationDate from MemberCoverage Table instead of Archive                                    
P Killalea 12/August/2011  Converted date logic where greatest date of 2 required to use MAXDATE function                                    
J Gannaway 24/August/2011  Changes to TRX mapping for field5 and field6                                  
P Killalea 14/September/2011  Changes to TRX mapping for Field33                               
P Killalea 20/September/2011  Added logic to error out employees who are Termed so they don't appear on the change file as per Dawns request                                   
P Killalea 10/October/2011  Added additional Election Type Code for Newhires                            
P Killalea 28/October/2011  Changed Update logic to update terms ActionCode and StatusCode with TRX even if their Plan is no longer coming into our tables                         
P Killalea 28/November/2011  Error out records where Field13 or Field16 changes for specific PlanID's        
P Killalea 30/December/2011  Error out records where Field40 changes for specific PlanID's             
P Killalea 04/January/2012  Update ACTO and TRXO records to ACT and TRX
                                    
Notes:                 
This is the AE SP for Belcan P01                                   
                                    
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
                                    
 SET  @intClientID  = 7006                                    
 SET  @intJobID    = 1792                                    
 SET  @intJobRunLogID  = -1                                    
 SET  @intTestMode   = 0                                    
 SET  @intAuditMode  = 0                                    
 SET  @intTrackChanges = 1                                    
*/                                    
                         
                                   
BEGIN TRY                                    
SET @varStoredProc = 'sp_CustomTrackChange_Belcan_P01_Payroll'                                    
                          
IF (@intTrackChanges=1)                                    
BEGIN                         
                        
                        
--Update fields 1 and 2, Termed StatusCode and ActionCode                       
SET @varLogMsg = 'Update field1 with 1 and first 3 chars of StatusCode to TRX if their coverage is termed'                          
                        
UPDATE                        
 DataIOGen                        
 SET                   
 Field1 = '1',                       
 Field2 = REPLACE(Field2,'ACT','TRX')                        
FROM DataIOGeneric DataIOGen                        
WHERE                                    
   (DataIOGen.mapActionCode = 'T'  AND DataIOGen.mapJobID = @intJobID)                                    
   OR                                    
   (DataIOGen.mapActionCode = 'TC'  AND DataIOGen.mapJobID = @intJobID)                         
                       
                           
SET @iRowCount = @@ROWCOUNT                                    
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

--Update field 2 for ACTO AE records                       
SET @varLogMsg = 'Update field 2 for ACTO AE records '                          
                        
UPDATE                        
 DataIOGen                        
 SET                                        
 Field2 = 'ACT'                        
FROM DataIOGeneric DataIOGen                        
WHERE                                    
Field2 = 'ACTO'   
AND mapjobid = @intJobID                               
                           
SET @iRowCount = @@ROWCOUNT                                    
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                        
                           

--Update field 2 for TRXO AE records                       
SET @varLogMsg = 'Update field 2 for TRXO AE records '                          
                        
UPDATE                        
 DataIOGen                        
 SET                                        
 Field2 = 'TRX'                        
FROM DataIOGeneric DataIOGen                        
WHERE                                    
Field2 = 'TRXO'   
AND mapjobid = @intJobID                               
                           
SET @iRowCount = @@ROWCOUNT                                    
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                        
                           
               
                                                            
--Update Termed fields                                    
                                    
SET @varLogMsg = 'Update Termed fields 5 and 6'                                    
                                    
UPDATE                                    
  DataIOGen                                    
  SET                                                          
   Field5 =                                    
   CASE                                 
    WHEN SCM.ElectionTypeCode IN (3,31,41,91,66) THEN CONVERT(VARCHAR(20),[dbo].[mapMaxDate](ME.HireDate,ME.RehireDate),112)                                    
    WHEN SCM.ElectionTypeCode IN (6,11,62,130) THEN CONVERT(VARCHAR(20),[dbo].[mapMaxDate](ME.ClassEffectiveDate,MC.CoverageEndDate),112)                                    
    WHEN SCM.ElectionTypeCode IN (15,16,64) THEN CONVERT(VARCHAR(20),ME.DeathDate,112)                                    
    WHEN SCM.ElectionTypeCode = 26 THEN CONVERT(VARCHAR(20),ME.ClassEffectiveDate,112)                 
    WHEN SCM.ElectionTypeCode = 1 THEN CONVERT(VARCHAR(20),MC.CoverageBeginDate,112)                                  
    ELSE CONVERT(VARCHAR(20),[dbo].[mapMaxDate](MC.CoverageBeginDate,MC.CoverageChangeDate),112)                                                      
   END,                                    
   Field6 =                                    
   CASE                                    
    WHEN SCM.ElectionTypeCode IN (3,31,41,91) THEN CONVERT(VARCHAR(20),DATEADD(DAY,-1,([dbo].[mapMaxDate](ME.HireDate,ME.RehireDate))),112)                                        
    WHEN MC.CoverageEndDate IS NULL THEN CONVERT(VARCHAR(20),DATEADD(dd, -1, [dbo].[mapMaxDate](MC.CoverageBeginDate,MC.CoverageChangeDate)),112)                
    WHEN (SCM.ElectionTypeCode = 1 AND MC.CoverageEndDate IS NULL) THEN CONVERT(VARCHAR(20),DATEADD(dd, -1,MC.CoverageBeginDate),112)                              
    ELSE CONVERT(VARCHAR(20),MC.CoverageEndDate,112)                                    
   END                                    
                                    
  FROM                                     DataIOGeneric DataIOGen                                    
 INNER JOIN                                    
 dbo.DataIOMemberCoverage MC                                    
  ON DataIOGen.mapJobId = MC.mapJobId                                    
  AND DataIOGen.KeyField1 = MC.MemberID                                    
  AND DataIOGen.KeyField2 = MC.PlanId                                    
  AND MC.mapErrorCode IS NULL                                    
  INNER JOIN dbo.DataIOMember ME                                    
  ON ME.MemberID = MC.MemberID                                    
  AND ME.MapJobID = MC.MapJobID                                
  LEFT JOIN CARBelcanP01_StatusCodeMapping SCM                                    
  ON MC.ElectionTypeCode = SCM.ElectionTypeCode                                    
                                    
  WHERE                                    
   (DataIOGen.mapActionCode = 'T'  AND DataIOGen.mapJobID = @intJobID)                                    
   OR                                    
   (DataIOGen.mapActionCode = 'TC'  AND DataIOGen.mapJobID = @intJobID)                                  
                                    
SET @iRowCount = @@ROWCOUNT                                  
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                    
                                    
--Update Dates Where ElectionTypeCode Differs                    
SET @varLogMsg = 'Update dates where ElectionTypeCode has been changed'                                    
                                 
UPDATE                                    
  DataIOGen                                    
  SET                                    
   Field33 =                                    
                                    
   (                                    
CASE                                    
 WHEN SCM.ElectionTypeCode IN (3,31,41,91,66)                                    
 THEN CONVERT(VARCHAR(20),[dbo].[mapMaxDate](ME.HIREDATE,ME.REHIREDATE),112)                                    
                  
 WHEN SCM.ElectionTypeCode IN (6,11,62,130)                                    
 THEN CONVERT(VARCHAR(20),[dbo].[mapMaxDate](ME.CLASSEFFECTIVEDATE,MC.COVERAGEENDDATE),112)                                    
 WHEN SCM.ElectionTypeCode = 26                                    
 THEN CONVERT(VARCHAR(20),ME.CLASSEFFECTIVEDATE,112)                                    
 WHEN SCM.ElectionTypeCode IN (15,16,64)                                    
 THEN CONVERT(VARCHAR(20),ME.DEATHDATE,112)               
 WHEN SCM.ElectionTypeCode = 1               
 THEN CONVERT(VARCHAR(20),MC.CoverageBeginDate,112)                                 
 ELSE CONVERT(VARCHAR(20),[dbo].[mapMaxDate](MC.COVERAGEBEGINDATE,MC.COVERAGECHANGEDATE),112)                                    
                                    
END)                                    
                                    
FROM                                    
   DataIOGeneric DataIOGen                                    
INNER JOIN                                    
      dbo.DataIOMemberCoverage MC                                    
ON DataIOGen.mapJobId = MC.mapJobId AND DataIOGen.KeyField1 = MC.MemberID AND DataIOGen.KeyField2 = MC.PlanId AND MC.mapErrorCode IS NULL                                    
INNER JOIN dbo.DataIOMember ME                                    
ON ME.MemberID = MC.MemberID AND ME.MapJobID = MC.MapJobID                                    
INNER JOIN CARBelcanP01_StatusCodeMapping SCM                                    
 ON MC.ElectionTypeCode = SCM.ElectionTypeCode                                    
                                    
WHERE                                    
   (DataIOGen.mapActionCode = 'T'                                    
   OR                                    
   DataIOGen.mapActionCode = 'TC'   )                                    
AND DataIOGen.mapJobID = @intJobID                               
AND MC.mapErrorCode IS NULL                                    
                                    
SET @iRowCount = @@ROWCOUNT                                    
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                    
                                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                    
                                    
--Error out employees who are Termed so they don't appear on the change file                                   
SET @varLogMsg = 'Error out employees who are Termed so they dont appear on the change file'                                    
                                    
UPDATE                                    
  DataIOGen                                    
  SET                     
   DataIOGen.mapErrorCode = 1                                  
                                    
FROM                                    
   DataIOGeneric DataIOGen                                    
INNER JOIN                                    
      dbo.DataIOMember ME                                    
ON DataIOGen.mapJobId = ME.mapJobId AND DataIOGen.KeyField1 = ME.MemberID                                    
                     
                                    
WHERE                                    
DataIOGen.mapActionCode = 'T'             
AND DataIOGen.mapJobID = @intJobID                                    
AND ME.EmploymentStatusCode != 1                                    
                                    
SET @iRowCount = @@ROWCOUNT                                    
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                    
                                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                      
                
                
--Error out records where Field13 or Field16 changes for specific PlanID's                   
            
INSERT INTO  [dbo].[CARBelcanValidChangeRecordIds](CmapRecordID ,TCmapRecordID )          
          
SELECT DISTINCT DataIOGen.mapRecordID , DataIOGen2.mapRecordID          
FROM DataIOGeneric DataIOGen          
INNER JOIN                                
      DataIOGeneric DataIOGen2             
      ON             
      DataIOGen.KeyField1 = DataIOGen2.KeyField1             
      AND DataIOGen.KeyField2 = DataIOGen2.KeyField2               
      AND DataIOGen.KeyField3 = DataIOGen2.KeyField3                
      AND DataIOGen.MapJobID = DataIOGen2.MapJobID             
      AND DataIOGen2.mapActionCode = 'TC'           
      
WHERE DataIOGen.mapActionCode='C'          
AND DataIOGen.MapJobID=@intJobID         
AND(          
(ISNULL(DataIOGen.Field16,'') <> ISNULL(DataIOGen2.Field16,'') AND DataIOGen.KeyField2 IN (64977, 65016, 65017, 60518, 64978, 64984, 64988, 64989, 64991, 64992, 64986, 64996, 64997, 64976, 64990))            
OR           
(ISNULL(DataIOGen.Field13,'') <> ISNULL(DataIOGen2.Field13,'') AND DataIOGen.KeyField2 IN (64996))        
OR      
(ISNULL(DataIOGen.Field40,'') <> ISNULL(DataIOGen2.Field40,''))      
)         
          
          
                  
                                   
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
