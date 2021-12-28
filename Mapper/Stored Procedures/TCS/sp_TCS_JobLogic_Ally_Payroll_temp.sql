Create Procedure [dbo].[sp_TCS_JobLogic_Ally_Payroll_temp] (    
       @intClientID    as int,    
       @intJobID      as int,    
       @intSystemID  as int,    
       @intJobRunLogID  as int,    
       @intTestMode    as int,    
       @intAuditMode    as int,    
       @intTrackChanges as int)    
As Begin    
    
/******************************************************************    
Purpose : This Proc will run job-specific logic for the All Financial SI STD Payroll    
    
Inputs  :   ClientID    
   JobID    
   TestMode    
   AuditMode    
   TrackChanges    
    
Returns :   None    
    
Authors : Sean Macklin 09-08-2013    
    
History:    
    
Notes:    
    
*******************************************************************/    
Declare @intError  int    
Declare @varMessage  varchar(255)    
Declare @varSPName  varchar(50)    
    
Declare @varStoredProc varchar(200)    
Declare @varLogMsg  varchar(500)    
Declare @vcRegValue  varchar(255)    
Declare @dteRunDate  DateTime    
    
/*    
 Declare @intClientID  int    
 Declare @intJobID   int    
 Declare @intJobRunLogID  int    
 Declare @intTestMode  int    
 Declare @intAuditMode  int    
 Declare @intTrackChanges int    
    
 Set  @intClientID  = 22054    
 Set  @intJobID    = 3057    
 Set  @intJobRunLogID  = -1    
 Set  @intTestMode   = 1    
 Set  @intAuditMode  = 0    
 Set  @intTrackChanges = 0    
*/    
    
    
Set @varStoredProc = 'sp_TCS_JobLogic_Ally_Payroll'     
/******************************************************************     
 Get Run Date     
*******************************************************************/     
Set @varLogMsg = 'Get Run Date'     
     
Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT     
     
If (@vcRegValue Is Null or IsDate (@vcRegValue) = 0)     
Begin    
 Set @dteRunDate = GetDate()    
End    
Else    
Begin    
 Set @dteRunDate = Convert (DateTime, @vcRegValue)     
End    
    
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
  
/******************************************************************    
  Mark Records for Exclusion  
*******************************************************************/    
Set @varLogMsg = 'Mark Records for Exclusion'     
  
UPDATE D  
SET mapErrorCode = CASE   
     WHEN C.Amount = 'REMOVE' THEN 50   
     ELSE 51   
       END  
FROM DataIOMember D  
 INNER JOIN Mapper_RT..AllyEPIPCorrections C  
  ON D.SSN = C.SSN  
WHERE D.mapJobID = @intJobID  
   
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
  
/******************************************************************    
  Detail Record Mapping    
*******************************************************************/    
Set @varLogMsg = 'Detail Record Mapping'     
    
Insert Into DataIOGeneric (    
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
 Field5)    
Select Distinct    
 @intJobID,             -- mapJobID    
 @intJobRunLogID,           -- mapJobRunLogID    
 0,               -- mapDirectionFlag    
 @intSystemID,            -- mapSystemID    
 @intClientID,            -- mapClientID    
 'DT',              -- mapRecordType    
 NULL,              -- mapActionCode    
 NULL,              -- mapErrorCode    
    
 ME.SubscriberID,           -- KeyField1    
 ME.SubscriberID,           -- KeyField2    
 ME.SubscriberID,           -- KeyField3    
 R8.PayGroupIdentifier,          -- Co Code    
 'UN' + Replace (Convert (VarChar,@dteRunDate,1),'/',''), -- Batch ID    
 R8.PayrollEmployeeIdentifier,        -- File #    
 'STD',              -- Earnings Code    
 Isnull(C.Amount, CP.ClaimPaymentAmount)   -- Earnings 3 Amount    
From DataIOClaim CL    
Inner Join DataIOMember ME    
  On CL.SubscriberID = ME.SubscriberID    
  And CL.mapJobID = ME.mapJobID    
Inner Join dwMapRecord8 R8    
 On R8.mapJobId = ME.mapJobId    
 And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')    
Left Join Mapper_RT..AllyEPIPCorrections C  
 On R8.mapJobID = @intJobID And R8.TaxpayerIdentifier = C.ssn2   
Left Outer Join (Select CP1.SubscriberId,  Sum (IsNull (CP1.ClaimPaymentAmount,0)) As ClaimPaymentAmount    
   From DataIOClaimPayment CP1    
   Inner Join DataIOClaimPaymentStatus CPS      
    On CP1.mapJobID = CPS.mapJobID      
    And CP1.ClaimID = CPS.ClaimID      
    And CP1.ClaimPaymentID = CPS.ClaimPaymentID      
   Where CP1.mapJobID = @intJobID    
    And CP1.ClaimPaymentAmount <> 0    
   Group By CP1.SubscriberId) CP    
 On CP.SubscriberID = ME.SubscriberID    
Where CL.mapJobID = @intJobID    
 AND ISNULL(ME.mapErrorCode, 51) <> 50  
 And Isnull(C.Amount, CP.ClaimPaymentAmount) Is Not Null    
    
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    
If @@ERROR != 0       
Begin    
 Set @intError = 1      
 Goto ERRORHANDLER      
End    
    
/******************************************************************      
Create Message If no records selected otherwise update BatchId in JobsRegistry    
*******************************************************************/      
If (Select count (*) From DataIOGeneric Where mapJobID = @intJobID) = 0    
Begin    
 Set @varLogMsg = 'Create Record for blank report'    
 Insert Into DataIOGeneric (    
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
  Field1)    
 Select Distinct    
  @intJobID,             -- mapJobID    
  @intJobRunLogID,           -- mapJobRunLogID    
  0,               -- mapDirectionFlag    
  @intSystemID,            -- mapSystemID    
  @intClientID,            -- mapClientID    
  'DT',              -- mapRecordType    
  NULL,              -- mapActionCode    
  NULL,              -- mapErrorCode    
  'BlankReport',            -- KeyField1    
  'BlankReport',            -- KeyField2    
  'BlankReport',            -- KeyField3    
  'No Records'            -- Co Code    
    
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
End    
    
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
    
If @@ERROR != 0       
Begin    
 Set @intError = 1      
 Goto ERRORHANDLER      
End    
    
Return    
    
ERRORHANDLER:    
 --Get the SP Name    
SELECT @varSPName = OBJECT_NAME(@@PROCID)


    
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
     
     
 RAISERROR(@varMessage, 16, 1)    
    
 Return    
    
End    

go
dba.stagetodbo
go
