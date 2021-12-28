Create Procedure [dbo].[sp_ADP_VB_Billing_Job_Logic]                                                                                                                    
      (                                                                                                                    
       @intClientID  as int,                                                                                                                    
       @intJobID  as int,                                                                                                                    
       @intSystemID  as int,                                                                                                                    
       @intJobRunLogID  as int,                                                                                                                    
       @intTestMode  as int,                                                                                                                    
       @intAuditMode  as int,                                                                                                                    
       @intTrackChanges as int                                                                                                                   
      )                                                                                                                    
                                                                                                                    
                                                                                                                    
As                                                                                                                    
Begin                                                                                                                    
                                                                                                                    
/******************************************************************                                                                                                                    
Purpose : This Proc will run FML job-specific logic for ADP                                                                                                                  
                                                                                                                    
Inputs : ClientID                                                                                                                    
  JobID                                                                                                                    
  TestMode                                                                                                                    
  AuditMode                                                                                                                    
  TrackChanges                                                                                                                    
                                                                                                                      
Returns : None                                                                                                                    
                                                                                                                    
Authors : Ray Shannon  19-May-2017                                                                                                                    
                                                                                                                    
History :                                                                                                                     
                                                                                                                    
Notes : New Feed QC #207469                              
    
*******************************************************************/                                                             
                                
Declare @intError    int                                                                                         
Declare @varMessage    varchar(255)                                                                                  
Declare @varSPName    varchar(50)                                                                                                                                           
Declare @varStoredProc   varchar(200)                                                       
Declare @varLogMsg    varchar(500)                                                                                               
Declare @vcRegValue    varchar(255)     
                                                  
    
Declare @dteLastRunDate    DateTime                                                                                 
Declare @dteReportingPeriodStart  DateTime                                                                                                                   
Declare @dteReportingPeriodEnd   DateTime    
Declare @dteRunDate  DateTime                                                           
    
DECLARE @intEmployersID INT = @intClientID    
DECLARE @intJobsID INT = @intJobID    
DECLARE @intFileLoadLogID INT = @intJobRunLogID    
DECLARE @intCountOfDetailRecords   int    
    
                                                                                                                   
Begin Try                                                                                                                   
                                                                                                             
Set @varStoredProc = 'sp_ADP_VB_Billing_Job_Logic'                                                                                                                                                                                                            
   
                       
                                                                                                           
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
 Set @dteLastRunDate = GetDate()                                                                                                                    
End                                                                                                                    
Else                                                                                                          
Begin              
 Set @dteRunDate = Convert (DateTime, @vcRegValue)                                         
End                                                                                                 
                                                                  
SET @vcRegValue = NULL                                                                                                                    
                                                                                                       
/*                                                                                                                    
   Set Reporting Period Start/End                                                                                              
   to be 30 days in the past from run date                                                                                                                    
*/                                                                                                      
--SET @dteReportingPeriodEnd =DATEADD(DAY,-1,@dteRunDate)                                                                                                                          
--SET @dteReportingPeriodStart =DATEADD(DAY,-30,@dteReportingPeriodEnd)                                                                                                                  
                              
                                                     
SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112)                                                                                                                                           
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                        
    
    
                                                                                                           
/******************************************************************                                                                                 
  Get Last Run Date                                                       
*******************************************************************/                                                                                        
Set @varLogMsg = 'Get Last Run Date'                                                                                                                     
                                  
Exec sp_mapGetDBRegValue @intClientID,                                                       
      @intJobID,                                                                                                                   
      'LastRunDate',                                                                                             
      @vcRegValue OUTPUT                                                                                                                    
                                                              
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)                                                                                                     
Begin                                                                          
 Set @dteRunDate = GetDate()                                                                                                                    
End                                                                                                                    
Else                                                                                                          
Begin                                                  
 Set @dteRunDate = Convert (DateTime, @vcRegValue)                                                                                                                    
End                                                                                                 
    
SET @vcRegValue = NULL                                                                                                                    
                                                    
SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112)                                                                                                                                           
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                                
    
    
    
                                                                                                           
/******************************************************************                                                                                 
 Detail Logic                                                    
*******************************************************************/       
  INSERT INTO DataIOGenericVBBilling (   
  mapJobID  
  ,mapJobRunLogID  
  ,mapDirectionFlag  
  ,mapSystemID  
  ,mapClientID  
  ,KeyField1  
  ,KeyField2  
  ,KeyField3  
  ,Field1  
  ,Field2  
  ,Field3  
  ,Field4  
  ,Field5  
  ,Field6  
  ,Field7  
  ,Field8  
  ,Field9  
  ,Field10  
  ,Field11  
  ,Field12  
  ,Field13  
  ,Field14  
  ,Field15  
  ,Field16  
  ,Field17  
  ,Field18  
  ,Field19  
  ,Field20  
  ,Field21  
  ,Field22  
  ,Field23  
  ,Field24  
  ,Field25  
  ,Field26 )   
  SELECT DISTINCT    
  @intJobID  
  ,@intJobRunLogID  
  ,0  
  ,@intSystemID  
  ,@intClientID  
  ,D.SourcePolicyID  
  ,D.SourcePolicyID  
  ,D.SourcePolicyID  
  ,'DTL'  
  ,'028'  
  ,'  '  
  ,'  '   
  ,D.OriginalSourceGroupID  
  ,'9004'  
  ,D.SourcePolicyID  
  ,RIGHT('0000000000' + REPLACE(CAST(D.EmployerAssignedEmployeeID as varchar), '',''), 10)  
  ,D.OwnerLastName  
  ,D.OwnerFirstName  
  ,'12'  
  ,RIGHT('0000000000000' + REPLACE(CAST((CONVERT(DECIMAL(10,2),(D.AnnualPremiumAmount/12))) as varchar), '.', ''), 13)  ,'0000000000000'  ,'000000000'  ,'A'  ,'557'  ,CONVERT(VARCHAR(8),DATEADD(dd,-(DAY(DATEADD(mm,1,getdate()))-1),DATEADD(mm,1,getdate()))  ,112)  
  ,'01'  
  ,D.OwnerFirstLineAddress  
  ,D.OwnerSecondLineAddress  
  ,D.OwnerCityName  
  ,D.OwnerJurisdictionCode  
  ,D.OwnerPostalCode  
  ,'0000000000000'  
  ,NULL  
  ,'UNMADPTSST' 
  FROM DataIOPolicyCurrent D 
  WHERE D.mapJobID = @intJobID  
	AND D.mapErrorCode IS NULL   
	AND (D.OriginalPolicyEffectiveDate >= CONVERT(VARCHAR(8),DATEADD(dd,-(DAY(DATEADD(mm,1,getdate()))-1),DATEADD(mm,1,getdate())),112))  
	AND (D.OriginalPolicyEffectiveDate <= CONVERT(VARCHAR(8),DATEADD(dd, -1, DATEADD(mm, DATEDIFF(mm, 0, GETDATE()) + 2, 0)),112))  
   
END TRY                                                                                                               
Begin Catch                                                                                                                    
                                                                                                                  
  --Get the SP name                                                    
 Select @varSPName = object_name(@@procid)                                                                                                                    
                                                              
 -- Store the Error Message in the var                                                   
 Select @varMessage =                                                                                                                     
  Case @intError                                                              
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'                                                                                                                    
   Else 'General Error at ' + Cast(@intError as varchar)                             
  End                                                                                  
                                                                                                                    
 --This will Raise the Error with the SP Name :: Error Message Set Above                                                                                                                    
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                                                                    
                                                                                                                     
 /*************************************************************************                                                                                                                    
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                        
 *************************************************************************/                                                                                                                    
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                                                   
                                                                                                  
                                                                                               
 RaisError(@varMessage, 16, 1)                                                                                                                    
                                           
End Catch                                                                                                                   
End 



go
dba.stagetodbo
go
