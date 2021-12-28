Create Procedure [dbo].[sp_JobLogic_bSwift_Corbis_FSA_FSD] (      
 @intClientID  as int,      
 @intJobID   as int,    
 @intSystemID as int,      
 @intJobRunLogID  as int,      
 @intTestMode  as int,      
 @intAuditMode  as int,      
 @intTrackChanges as int)    
      
As Begin      
      
/******************************************************************      
Purpose : To pull multiple products onto the same record for an employee with more than one product.      
      
Returns : None      
      
Authors : Ray Shannon 25 April 2016      
      
History :       
      
Notes : Gets called from Core Logic and is a named parameter in the registry.    
This will roll up any products per employee to the one record on the file.    
      
*******************************************************************/      
      
 Declare @varStoredProc varchar(200)      
 Declare @varLogMsg  varchar(500)      
 Declare @vcRegValue  varchar(255)      
 Declare @varSPName  varchar(200)      
 Declare @varMessage  varchar(200)      
 Declare @varCount  Int      
 Declare @RunDate  DateTime      
 Declare @sRunDate  VarChar(8)    
      
 /*      
  DECLARE @intClientID  int      
  DECLARE @intJobID   int      
  DECLARE @intJobRunLogID int      
  DECLARE @intTestMode  int      
  DECLARE @intAuditMode  int      
  DECLARE @intTrackChanges int      
      
  SET  @intClientID  = 22054      
  SET  @intJobID   = 3060      
  SET  @intJobRunLogID = -1      
  SET  @intTestMode  = 0      
  SET  @intAuditMode  = 0      
  SET  @intTrackChanges = 1      
 */      
 BEGIN TRY    
      
 Set @varStoredProc = 'sp_JobLogic_bSwift_Corbis_FSA_FSD'      
      
  /******************************************************************      
    Set Run Date      
  *******************************************************************/       
  Set @varLogMsg = 'Set Run Date'       
      
  Exec sp_mapGetDBRegValue @intClientID,       
        @intJobID,       
        'JobRunDate',      
        @vcRegValue OUTPUT      
               
  If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)      
  Begin      
   Set @runDate = GetDate()      
  End      
  Else      
  Begin      
   Set @runDate = Convert (DateTime, @vcRegValue)      
  End      
      
  Set @sRunDate = Convert (VarChar(8),@RunDate,112)       
  Set @vcRegValue = NULL      
      
  Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate      
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
      
        
      
  /*************************************************************************      
  UPDATE DataIOGenericBSWIFT for HCFSA PlanID    
  *************************************************************************/       
  Set  @varLogMsg = 'Filtering out HCFSA to update relevant fields on DATAIOGENBSWIFT'      
        
   Update DIO      
 SET    
 DIO.Field16 = MC.PayPeriodCost1 ,    
 DIO.Field17 = MC.CoverageAmount1 ,    
 DIO.Field18 = CONVERT(VARCHAR(20),MC.CoverageBeginDate,101) ,     
 DIO.Field19 = CASE WHEN ME.EmploymentStatusCode = 0  Then CONVERT(VARCHAR(20),ME.TerminationDate,101)  
     WHEN CONVERT(VARCHAR,MC.CoverageEndDate, 101) <= GETDATE() THEN CONVERT(VARCHAR,MC.CoverageEndDate, 101)  
     ELSE NULL END    
   --DIO.Field19 = CASE    
   -- When ME.EmploymentStatusCode = 0    
   -- Then CONVERT(VARCHAR(20),ME.TerminationDate,101)    
   -- Else '' END    
   FROM DataIOGenericBSWIFT DIO    
   INNER JOIN DataIOMember ME    
   ON DIO.mapJobID = ME.mapJobID    
   AND DIO.KeyField1 = ME.MemberID     
    INNER JOIN mapJobsRegistry MR  ON ME.mapJobID = MR.mapJobsID    
 INNER JOIN DataIOMemberCoverage MC     
 ON ME.MemberID = MC.MemberID     
 AND ME.mapJobID = MC.mapJobID     
 AND MC.mapErrorCode IS NULL    
 AND MC.PlanID = MR.Value    
    
 WHERE ME.mapJobID = @intJobID    
 AND ME.RelationCode = 1    
 --AND ME.EmploymentStatusCode = 1    
 AND MR.KeyValue = 'HCFSAPlanID'    
       
            
  Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)      
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
      
    
  /*************************************************************************      
  UPDATE DataIOGenericBSWIFT for DCFSA PlanID    
  *************************************************************************/       
  Set  @varLogMsg = 'Filtering out DCFSA to update relevant fields on DATAIOGENBSWIFT'      
        
   Update DataIOGenericBSWIFT      
 SET DataIOGenericBSWIFT.Field22 = MC.PayPeriodCost2,    
 DataIOGenericBSWIFT.Field23 = MC.CoverageAmount2,    
 DataIOGenericBSWIFT.Field24 = CONVERT(VARCHAR(20),MC.CoverageBeginDate,101),     
 --DATAIOGenericBSWIFT.Field25 = CASE WHEN ME.TerminationDate >= GETDATE() AND ME.EmploymentStatusCode = 0 THEN ME.TerminationDate     
 --ELSE NULL END    
 DataIOGenericBSWIFT.Field25 = CASE WHEN ME.EmploymentStatusCode = 0  Then CONVERT(VARCHAR(20),ME.TerminationDate,101)  
         WHEN CONVERT(VARCHAR,MC.CoverageEndDate, 101) <= GETDATE() THEN CONVERT(VARCHAR,MC.CoverageEndDate, 101)  
         ELSE NULL END    
       
    FROM DataIOGenericBSWIFT DIO    
   INNER JOIN DataIOMember ME    
   ON DIO.mapJobID = ME.mapJobID    
   AND DIO.KeyField1 = ME.MemberID     
    INNER JOIN mapJobsRegistry MR  ON ME.mapJobID = MR.mapJobsID    
 AND MR.KeyValue = 'DCFSAPlanID'    
 INNER JOIN DataIOMemberCoverage MC     
 ON ME.MemberID = MC.MemberID     
 AND ME.mapJobID = MC.mapJobID     
 AND MC.mapErrorCode IS NULL    
 AND MC.PlanID = MR.Value    
    
 WHERE ME.mapJobID = @intJobID    
 AND ME.RelationCode = 1    
 --AND ME.EmploymentStatusCode = 1    
 AND MR.KeyValue = 'DCFSAPlanID'    
       
            
  Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)      
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
END TRY    
      
BEGIN CATCH    
    /*************************************************************************      
  Log Error and Conclude Job Logging to mapDataProcessorMonitor      
  *************************************************************************/      
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0      
      
    RAISERROR(@varMessage, 16, 1)      
END CATCH      
End      
    
    

go
dba.stagetodbo
go
