CREATE PROCEDURE [stage].[sp_CustomTrackChange_GBOPHB_S10]                                                  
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
 SET  @intJobID    = 2407                                                 
 SET  @intJobRunLogID  = -1                                                  
 SET  @intTestMode   = 0                                                  
 SET  @intAuditMode  = 0                                                  
 SET  @intTrackChanges = 1                                                  
*/                                                  
                                                  
BEGIN TRY                                                  
SET @varStoredProc = 'sp_CustomTrackChange_GBOPHB_S10'                                                  
                                                  
IF (@intTrackChanges=1)                                                  
BEGIN                                                  
               
           
            
--  /*************************************************************************                                
--      Add Benefit Deduction Records from DataIOBSwift Table                             
--*************************************************************************/                     
                                     
--SET @varLogMsg = 'Add Benefit Deduction Records from DataIOBSwift Table'                      
                            
                      
UPDATE DATAIOESO                       
SET           
[Event]='S',                       
[EmployeeBasicLIFECoverage]=CAST(ARC.Field5 AS DECIMAL(18,0)) - CAST(GEN.Field5 AS DECIMAL(18,0)),                      
[EmployeeBasicLIFEEffectiveDate]=ARC.Field3,                       
[EmployeeBasicLIFELossofCoverageDate]=GEN.Field4,                      
[EmployeeVolLIFECurrentElection]=CASE WHEN (GEN.Field6 IS NOT NULL) THEN GEN.Field7 END,                      
[SpouseVolLIFECurrentElection]=CASE WHEN (GEN.Field8 IS NOT NULL) THEN GEN.Field9 END,                      
[ChildVolLIFECurrentElection]=CASE WHEN (GEN.Field10 IS NOT NULL) THEN GEN.Field11 END,                      
[MiscField2]=          
CASE                       
WHEN (GEN.Field12 IS NOT NULL AND CAST(ARC.Field13 AS DECIMAL(18,0)) > CAST(GEN.Field13 AS DECIMAL(18,0))) THEN CAST(ARC.Field13 AS DECIMAL(18,0))-CAST(GEN.Field13 AS DECIMAL(18,0))                      
WHEN (GEN.Field12 IS NOT NULL ) THEN GEN.Field13                      
END,                      
[MiscField3]=          
CASE                       
WHEN (GEN.Field14 IS NOT NULL AND CAST(ARC.Field15 AS DECIMAL(18,0)) > CAST(GEN.Field15 AS DECIMAL(18,0))) THEN CAST(ARC.Field15 AS DECIMAL(18,0))-CAST(GEN.Field15 AS DECIMAL(18,0))                      
WHEN (GEN.Field14 IS NOT NULL ) THEN GEN.Field15                      
END,                    
[EmployeeVolADDCurrentElection]= CASE WHEN (GEN.Field16 IS NOT NULL) THEN GEN.Field17 END,                      
[EmployeeBasicADDCoverage]=          
CASE                       
WHEN (GEN.Field18 IS NOT NULL AND CAST(ARC.Field19 AS DECIMAL(18,0)) > CAST(GEN.Field19 AS DECIMAL(18,0)) ) THEN CAST(ARC.Field19 AS DECIMAL(18,0))-CAST(GEN.Field19 AS DECIMAL(18,0))                       
WHEN (GEN.Field18 IS NOT NULL ) THEN GEN.Field19                       
END,                      
[MiscField1]=ARC.Field20,                                     
[MiscField100] ='S'                         
                            
FROM            
DataIOESO ESO                      
INNER JOIN DataIOGenericBSwift GEN ON Gen.KeyField2 = ESO.MemberID  AND GEN.mapJobId=  @intJobID                     
INNER JOIN ArchiveDataIOGenericBSwift ARC ON ARC.KeyField1 = GEN.KeyField1 AND ARC.KeyField2 = GEN.KeyField2 AND ARC.KeyField3 = GEN.KeyField3 AND ARC.mapJobID=@intJobID                         
INNER JOIN DataIOMember ME ON GEN.KeyField2 = ME.MemberID AND ME.mapJobID=@intJobID                                           
LEFT JOIN DataIOMemberAdditionalInfo MA ON ME.MemberID=MA.MemberID AND ME.mapJobID  = MA.mapJobID                                           
LEFT JOIN DataIOClientLocation CLO  ON ME.LocationCode2 = CLO.LocationID AND ME.mapJobID  = CLO.mapJobID                                    
LEFT JOIN DataIOSalary SA ON ME.MemberID = SA.MemberID  AND ME.mapJobID  = SA.mapJobID AND SA.mapErrorCode IS NULL AND SA.SalaryName='annualSalary'                                             
WHERE                         
GEN.mapJobID = @intJobID                        
AND                        
GEN.mapActionCode='C'                        
AND                        
GEN.Field2<>85032                      
AND                      
CAST(ARC.Field5 AS DECIMAL(18,0)) > CAST(GEN.Field5 AS DECIMAL(18,0))                        
AND           
ME.EmploymentStatusCode=1       
AND    
ESO.mapJobID = @intJobID                      
                        
                        
SET @iRowCount = @@ROWCOUNT                                                                        
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                              
                       
 END                      
                    
                    
                    
    
                     
/*************************************************************************                                
      Update Event ID                               
*************************************************************************/                                
SET @varLogMsg = 'Update Event ID '                                
                                
UPDATE                                
 DataIOESO                             
SET EVENT = LEFT(EVENT,1)                                    
WHERE                              
mapJobID=@intJobID                                           
                                        
                                          
/*************************************************************************                                
    Run Track Changes Again                               
*************************************************************************/                        
SET @varLogMsg = 'Need to run track changes again to include Ben Reduction Records'                     
                         
EXEC [dbo].[sp_BATL_TrackChange_Standard] @intClientID,@intJobID,0,@intJobRunLogID, @intTestMode,@intAuditMode,0                      
                     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                      
                  
                  
/*************************************************************************                                
    Update Location Code  for S, I Events Where the Location has changed               
*************************************************************************/                    
 SET @varLogMsg = 'Update Location Code  for S, I Events Where the Location has changed'      
                   
 UPDATE DataIOESO                                                  
 SET MiscField1 = ARC.Field20                                             
 FROM DataIOESO ESO                                            
 INNER JOIN ArchiveDataIOGenericBSwift  ARC ON ARC.MapJobId=ESO.mapJobID AND ARC.KeyField2=ESO.MemberID              
 INNER JOIN DataIOGenericBSwift  GEN ON ARC.MapJobId=GEN.mapJobID AND ARC.KeyField1=GEN.KeyField1 AND ARC.KeyField2=GEN.KeyField2                                 
 WHERE                  
 ESO.mapJobID=@intJobID  AND               
 ESO.[Event] IN ('S','I') AND              
 ESO.mapActionCode IS NOT NULL  AND                    
 GEN.mapActionCode='C'               
                    
                    
                    
/*************************************************************************                                
Error Out new  members or members with no event      
*************************************************************************/                    
                   
 UPDATE DataIOESO                                                  
 SET mapErrorCode= 99                                           
 WHERE                  
 mapJobID=@intJobID  AND               
 ([Event] IS NULL  OR mapActionCode='A'    )      
       
                                                  
END TRY                                                  
                                                  
 BEGIN CATCH                         
                                                  
                                                  
                                                  
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)                                               
                                                  
   -- Store the Error Message in the var                                         
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                  
                                                  
   --This will Raise the Error with the SP Name :: Error Message Set Above                                                  
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                  
                                                  
   /*************************************************************************                                                  
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                           
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                  
                                                  
                                                  
   RAISERROR(@varMessage, 16, 1)                                                  
                                                  
 END CATCH