Create Procedure stage.sp_JobLogic_DHL_STD_To_Sedgwick_232 (    
 @intClientID as int,    
 @intJobID as int,    
 @intSystemID as int,    
 @intJobRunLogID as int,    
 @intTestMode as int,    
 @intAuditMode as int,    
 @intTrackChanges as int)    
    
As    
Begin    
    
/******************************************************************    
Purpose : This Proc will run job-specific logic for the DHL STD Claim Data To Sedgwick    
    
Inputs : ClientID    
JobID    
TestMode    
AuditMode    
TrackChanges    
    
Returns : None    
    
Authors : Ray Shannon 21-Dec-2015 QC# 204807    
    
History :     
    
Notes :    
    
*******************************************************************/    
 Declare @intError int    
 Declare @varMessage varchar(255)    
 Declare @varSPName varchar(50)    
    
 Declare @varStoredProc varchar(200)    
 Declare @varLogMsg varchar(500)    
 Declare @vcRegValue varchar(255)    
 Declare @RunDate DateTime    
 Declare @NextMonday DateTime    
    
 /*    
 Declare @intClientID int    
 Declare @intJobID int    
 Declare @intJobRunLogID int    
 Declare @intTestMode int    
 Declare @intAuditMode int    
 Declare @intTrackChanges int    
    
 Set @intClientID = 22054    
 SET @intJobID = 3529    
 Set @intSystemID = 3    
 SET @intJobRunLogID = -1    
 SET @intTestMode = 1    
 SET @intAuditMode = 0    
 SET @intTrackChanges = 0    
 */    
    
    SET  @varStoredProc = object_name(@@procid)   

 Begin Try    
 /******************************************************************    
 Set Run Date, Pay Period Begin Date & Pay Period End Dates    
 *******************************************************************/    
  Set @varLogMsg = 'Set Run Date, Pay Period Begin Date & Pay Period End Dates'    
    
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
    
  /*******************************************************************************************    
  STD Detail Mapping    
  *******************************************************************************************/    
  Set @varLogMsg = 'STD Detail Mapping'    
    
  Insert Into DataIOGenericBAS_232 (    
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
   Field5,    
   Field6,    
   Field7,    
   Field8,    
   Field9,    
   Field10,    
   Field11,    
   Field12,    
   Field13,    
   Field14,    
   Field15)    
  Select Distinct    
   @intJobID,               -- mapJobID    
   @intJobRunLogID,             -- mapJobRunLogID    
   0,                  -- mapDirectionFlag    
   @intSystemID,               -- mapSystemID    
   @intClientID,               -- mapClientID    
   'DT',                -- mapRecordType    
   NULL,                -- mapActionCode    
   NULL,                -- mapErrorCode    
   CL.ClaimId,               -- KeyField1    
   CL.ClaimID,               -- KeyField2    
   CL.ClaimID,               -- KeyField3    
   CL.ClaimID,               -- Claim Number        
      Case When CS.ClaimStatusTypeCode = 'ADVPAY'        
     And Convert (VarChar,CS.ClaimStatusEffectiveDate,112) >= Convert (Varchar,GETDATE(),112) Then 'Open'        
   Else M.OCICurrentStatus        
   End ,                -- Current Status        
   M.SIStatusReason,             -- Status Reason        
   CONVERT (varchar, CS.BeginRowDate, 101) ,       -- Date Status        
   RTRIM(CCS.NameFirst) + ' ' + RTRIM(CCS.NameLast) ,     -- Disability Benefit Specialist Full Name        
   CONVERT (varchar, CLI.DisabilityCertifyEndDate,101) ,    -- Approved Through Date        
   RTrim (Me.NameLast) + ', ' + Me.NameFirst,       -- Claimant_Name        
   IsNull (R8.EmployeeIdentifier,II.EmployeeID),              -- Employee ID        
   CONVERT (varchar, CLI.DisabilityBeginDate, 101) ,     -- Disability Begin Date        
   CONVERT (varchar, Case When STD.UserEliminationPeriodEndDate is null Then DATEADD(day,1,STD.PlanEliminationPeriodEndDate)     
   Else DATEADD(day,1,STD.UserEliminationPeriodEndDate)        
    End, 101) ,              -- Benefit Begin Date        
   CONVERT (varchar, CS.ClaimStatusEffectiveDate, 101) ,    -- Initial Decision Date        
   CONVERT (varchar, CLI.PartTimeRTWDate, 101) ,      -- PT RTW Date        
   CONVERT (varchar, CLI.FullTimeRTWDate, 101) ,      -- FT RTW Date        
   ME.City ,               -- Residence City        
   ME.State                  -- Residence State    
    
  From DataIOClaim_232 CL    
  Inner Join DataIOMember_232 Me    
   On Me.mapJobId = CL.mapJobId    
   And ME.MemberId = CL.MemberID    
  Inner Join DataIOClaimantInfo_232 CLI    
   On CLI.SubscriberID = CL.SubscriberID    
   And CLI.ClaimID = CL.ClaimID    
   And CLI.mapJobID = CL.mapJobID    
  Inner Join DataIOClaimStatus_232 CS    
   On CL.SubscriberID = CS.SubscriberID    
   And CL.ClaimID = CS.ClaimID    
   And CL.mapJobID = CS.mapJobID    
  Inner Join carOCIBASClaimStatusMapping M    
   On M.BASEventCode = CS.ClaimStatusEventCode    
   And M.BASTypeCode = CS.ClaimStatusTypeCode    
   And M.BASReasonCode = CS.ClaimStatusReasonCode    
  Inner Join DataIOSTDClaimCoverage_232 STD    
   On STD.mapJobId = CL.mapJobId    
   And STD.ClaimId = CL.ClaimId    
  LEFT JOIN DataIOMember_232 CCS    
   ON CL.UserID = CCS.LoginUserName    
   AND CL.mapJobID = CCS.mapJobID    
  LEFT JOIN basInsuredClaimInfo_232 II    
   ON II.mapJobID = CL.mapJobID    
   AND II.ClaimID = CL.ClaimID    
  Left Join dwMapRecord8_232 R8
	On R8.mapJobId = CL.mapJobId
	And R8.TaxpayerIdentifier = Replace (Me.SSN,'-','')
  Where CL.mapjobId = @intJobID    
   And ((M.OCICurrentStatus != 'Closed')  
   OR M.SIStatusReason in ('Marked Up In Error')    
   or Convert (VarChar,CS.ClaimStatusEffectiveDate,112) < Convert (Varchar,DATEADD(dd,-14,@runDate),112))     
    
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
 End Try    
    
 Begin Catch    
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
    
  -- Store the Error Message in the var    
  Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)    
    
  --This will Raise the Error with the SP Name :: Error Message Set Above    
  Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
    
  /*************************************************************************    
  Log Error and Conclude Job Logging to mapDataProcessorMonitor    
  *************************************************************************/    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0    
    
  RaisError(@varMessage, 16, 1)    
 End Catch    
    
End