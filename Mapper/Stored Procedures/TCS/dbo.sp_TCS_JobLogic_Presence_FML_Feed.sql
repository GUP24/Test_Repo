Create Procedure stage.sp_TCS_JobLogic_Presence_FML_Feed  ( 
 @intClientID as int, 
 @intJobID as int, 
 @intSystemID as int, 
 @intJobRunLogID as int, 
 @intTestMode as int, 
 @intAuditMode as int, 
 @intTrackChanges as int) 
 
As Begin 
 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for the Presence FML Feed 
 
Inputs  :   ClientID 
   JobID 
   SystemId 
   JobRunLogID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns :   None 
 
Authors : Séamus Cunningham QC#202220 27-April-2015 
 
History: 
		Larry Huse 5/9/16 - QC 205708 
 
Notes: 
-- EXEC DBA.StageToDBO 
 
Sample: 
 
Declare @intClientID as int 
Declare @intJobID as int 
Declare @intSystemID as int 
Declare @intJobRunLogID as int 
Declare @intTestMode as int 
Declare @intAuditMode as int 
Declare @intTrackChanges as int 
 
Set @intClientID = 22046 
Set @intJobID  = 3903 
Set @intSystemID = 3 
Set @intLogLoadID   = -1 
Set @intJobRunLogID = 1 
Set @intAuditMode = 0 
Set @intTrackChanges = 0 
 
 
EXEC  dbo.sp_TCS_JobLogic_Presence_FML_Feed @intClientID, 
              @intJobID, 
              @intSystemId, 
              @intJobRunLogID, 
              @intTestMode, 
              @intAuditMode, 
              @intTrackChanges 
*******************************************************************/ 
 
 Declare @intError  int 
 Declare @varMessage  varchar(255) 
 Declare @varSPName  varchar(50) 
 Declare @varStoredProc varchar(200) 
 Declare @varLogMsg  varchar(200) 
 
 Declare @vcRegValue  varchar(255) 
 Declare @dteRunDate  DateTime 
 Declare @ReportBeginDate VarChar(8) 
 Declare @iRunLogId    Int 
 
 /*                                      DECLARE @intEmployersID  int 
  DECLARE @intJobsID   int 
  DECLARE @intLogLoadID  int 
  DECLARE @intTestMode  int 
  DECLARE @intAuditMode  int 
  DECLARE @intTrackChanges int 
 
  SET  @intEmployersID  = 20001 
  SET  @intJobsID    = 1382 
  SET  @intLogLoadID   = -1 
  SET  @intTestMode   = 1 
  SET  @intAuditMode  = 0 
  SET  @intTrackChanges = 0 
 */ 
 
 Set NoCount On 
 
 Set @varStoredProc = OBJECT_NAME(@@PROCID) 
 Begin Try 
 
/****************************************************************** 
 Get Run Date 
*******************************************************************/ 
Set @varLogMsg = 'Get Report Begin Date' 
 
Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT 
 
 If (@vcRegValue Is Null or IsDate (@vcRegValue) = 0) 
 Begin 
  Set @dteRunDate = GetDate() 
 End 
 Else 
 Begin 
  Set @dteRunDate = Convert (DateTime, @vcRegValue) 
 End 
 
 Set @vcRegValue = null 
 Set @ReportBeginDate = Convert(Varchar,DATEADD(dd, -(DATEPART(dw, @dteRunDate)-1), @dteRunDate),112) 
 Set @varLogMsg =  @varLogMsg + ': ' + @ReportBeginDate 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
-- First 2 steps of the Track Change Logic 
-- This is due to us needing some of the logic completed at this point 
*******************************************************************/ 
SET @varLogMsg = 'First 2 steps of the Track Change Logic' 
 
DECLARE @intArchiveLoadLogID INT 
 
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'RestoreArchiveFromLoadLogID', @vcRegValue OUTPUT 
SET @intArchiveLoadLogID = ISNULL(@vcRegValue,-1) 
 
DELETE FROM ArchiveDataIOGenericFMLA 
WHERE mapJobId = @intJobID 
 
INSERT INTO ArchiveDataIOGenericFMLA 
SELECT * 
FROM ArchiveDataIOGenericFMLAHistory 
WHERE 
       mapArchiveBeginLogID <= @intArchiveLoadLogID 
       AND mapArchiveEndLogID >= @intArchiveLoadLogID 
       AND mapRecordType = 'D' 
       AND mapJobId = @intJobID 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Detail Record Mapping - (2) Build Current Leave List 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - 2 Build Current Leave List ' 
 
 Select Distinct 
  LPPS.EventID, 
  LPPS.PeriodID, 
  RLC.LongDescription, 
  L.BeginDate, 
  L.EndDate, 
  SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription 
   When 'Approved' Then '6'+LPPS.ProtectionStatusDescription 
   When 'APPROVED-NON COUNT' Then '5Approved' 
   When 'Pending' Then '4'+LPPS.ProtectionStatusDescription 
   When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription 
   When 'Denied' Then '2'+LPPS.ProtectionStatusDescription            When 'Cancelled-Error' Then '1Cancelled' 
  Else '4Pending' 
  End),6,25) As LeaveStatus, 
  0 As CurrentLeave, 
  0 As LastApproved 
 Into #TmpLeaveStatus 
 From DataIOFMLLeaveProtectionStatus LPPS 
 
 Inner Join DataIOFMLLeave L 
  On L.mapJobId = LPPS.mapJobId 
  And L.EventID  = LPPS.EventID 
  And L.PeriodID = LPPS.PeriodID 
  And L.mapErrorCode Is Null 
 
  Join DataIOFMLRefLeaveClassification RLC 
  On RLC.mapJobID = L.mapJobID 
  and RLC.ClassificationID = L.ClassificationID 
 
 Where LPPS.mapJobID = @intJobID 
  --------------------------- 
  And L.BeginDate <= @dteRunDate 
  --------------------------- 
  -- lsh 5/9/16 - QC 205708 - Removed exclusion of Cancelled status. 
  --And LPPS.ProtectionStatusDescription not Like '%Cancelled%' 
  And L.PeriodTypeCode = 'Full' 
 Group By 
  LPPS.EventID, 
  LPPS.PeriodID, 
  RLC.LongDescription, 
  L.BeginDate, 
  L.EndDate 
 Order By 
  LPPS.EventID, 
  LPPS.PeriodID 
 
----------------------------------------- 
Update #TmpLeaveStatus 
Set CurrentLeave = 1 
From #TmpLeaveStatus T 
Where T.PeriodID = (Select max (T2.PeriodID) From #TmpLeaveStatus T2 
     Where T2.BeginDate = (Select max (T3.BeginDate) From #TmpLeaveStatus T3 Where T3.EventID = T2.EventID) 
     and T2.EventID = T.EventID) 
 
----------------------------------------- 
Update #TmpLeaveStatus 
Set LastApproved = 1 
From #TmpLeaveStatus T 
Where T.PeriodID = (Select max (T2.PeriodID) From #TmpLeaveStatus T2 
     Where T2.BeginDate = (Select max (T3.BeginDate) From #TmpLeaveStatus T3 Where T3.EventID = T2.EventID 
     And T3.LeaveStatus = 'APPROVED') 
     and T2.EventID = T.EventID 
     and T2.LeaveStatus = 'APPROVED') 
 And T.LeaveStatus = 'APPROVED' 
 
------------------------------------------- 
-- Update #TmpLeaveStatus 
-- Set CurrentLeave = 1 
-- From #TmpLeaveStatus T 
-- Where T.PeriodID = (Select max (T2.PeriodID) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID) 
 
------------------------------------------- 
-- Update #TmpLeaveStatus 
-- Set LastApproved = 1 
-- From #TmpLeaveStatus T 
-- Where T.PeriodID = (Select max (T2.PeriodID) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID 
--       And LeaveStatus = 'APPROVED' ) 
 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/******************************************************************************************* 
Build Approved Leave List 
 
This will give a list of all leaves that occur after a gap in Begin and End Date. 
*******************************************************************************************/ 
Set @varLogMsg = 'Build Approved Leave List' 
 
 Select 
 Lv.EventId, 
 Lv.BeginDate, 
 Row_Number () Over (Partition By Lv.EventId Order By Lv.EndDate Desc) As Latest 
 Into #TmpApprovedLeaves 
 From DataIOFMLLeave Lv 
 Left Outer Join DataIOFMLLeave Lv2 
 On Lv2.mapJobID = Lv.mapJobID 
 And Lv2.EventID = Lv.EventID 
 And Lv2.EndDate = DATEADD (dd,-1,Lv.BeginDate) 
 And Lv2.PeriodTypeCode = 'Full' 
 And Lv2.CurrentStatus = 'Approved' 
 And Lv2.BeginDate <= @dteRunDate 
 Where Lv.mapJobID = @intJobID 
 And Lv.PeriodTypeCode = 'Full' 
 And Lv.CurrentStatus = 'Approved' 
 And Lv.BeginDate <= @dteRunDate 
 And Lv2.EventID Is Null 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
Load Data to DataIOGenericFMLA 
*******************************************************************/ 
Set @varLogMsg = 'Load Data to DataIOGenericFMLA' 
INSERT INTO DataIOGenericFMLA ( 
 mapDataChangeDate, 
 mapJobID, 
 mapJobRunLogID, 
 mapDirectionFlag, 
 mapSystemID, 
 mapClientID, 
 mapRecordType, 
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
 Field50 
) 
Select Distinct 
 --convert(Varchar,CurrentLeave.EventID) + '-' + convert(Varchar,CurrentLeave.PeriodID),   --( ) LEAVE Number 
 
 getdate() as mapDataChangeDate, 
 @intJobID as mapJobID, 
 @intJobRunLogID as  mapJobRunLogID, 
 0 as mapDirectionFlag, 
 @intSystemID as mapSystemID, 
 @intClientID as mapClientID, 
 'D' as  mapRecordType, 
 
 Ev.EventId as KeyField1, 
 -- Convert (VarChar, CurrentLeave.BeginDate, 112) as KeyField2, 
 -- Convert (VarChar, CurrentLeave.EndDate, 112) as KeyField3, 
 
------------------------------------------------------------------------------------------------ 
 
 Case When EV.RTWDate is not null and EV.RTWDateTypeCode = 'C' Then 'RFL' 
   When Ev.OpenLeaveIndicatorCode = 'C' and FirstApprovedLeave.BeginDate is not null then 'RFL' 
 Else 'PLA' 
 End as KeyField2, --  KeyField2 >>  File Action 
 
------------------------------------------------------------------------------------------------ 
 Case 

-- lsh 5/9/16 - QC 205708 - Added cancelled
  When CurrentLeave.LeaveStatus in ('DENIED','Cancelled') Then 'LDN' 
--  When CurrentLeave.LeaveStatus = 'DENIED' Then 'LDN' 
  When EV.RTWDate is not null and EV.RTWDateTypeCode = 'C' Then 'RFL' 
  when Ev.OpenLeaveIndicatorCode = 'C' and FirstApprovedLeave.BeginDate is not null then 'LDN' 
  when CurrentLeave.LeaveStatus = 'PENDING' and Ev.OpenLeaveIndicatorCode = 'C' and EV.LastWorkDate is not null then 'LDN' 
 Else 
 
  Case 
   when CurrentLeave.LeaveStatus = 'PENDING' Then 'PENDING' 
   when CurrentLeave.LeaveStatus = 'APPROVED' Then 'APPROVED' 
  Else '' 
  End 
 
  End as KeyField3, -- KeyField3 
 ------------------------------------------------------------------------------------------------ 
 
 Ind.EmployeeID, 
 --Emp.TaxPayerID,              --( 1) EEID 
 CurrentLeave.EventID,     --( 2) EventID 
 Emp.FirstName,     --( 3) First Name 
 Emp.LastName,     --( 4) Last Name 
 
 ------------------------------------------------------------------------------------------------ 
 -- EffectiveDate 
 -- A Return from leave row and date will only be sent when a RTW date that has been confirmed 
 -- If denied without approved full leave periods send: Last Date Worked as the “denial” date 
 -- If closed without a confirmed RTW and has had approved period(s) - send: End date of the last approved period + 1. 
 -- first full leave period start date 
 Replace ( 
 Case 
 When EV.RTWDate is not null and EV.RTWDateTypeCode = 'C' Then 
    Convert (VarChar,EV.RTWDate,112) 
 
-- lsh 5/9/16 - QC 205708 - Added cancelled
-- lsh 7/12/16 - QC 205708 - Added Current Leave Begin Date if neither last approved leave end date or last work date is populated.
 When CurrentLeave.LeaveStatus in ('DENIED','Cancelled') Then 
-- When CurrentLeave.LeaveStatus = 'DENIED' Then 
    Convert (VarChar,IsNull(LastApprovedLeave.EndDate,isnull(EV.LastWorkDate,CurrentLeave.BeginDate)),112) 
--    Convert (VarChar,IsNull(LastApprovedLeave.EndDate,EV.LastWorkDate),112) 
 
 When Ev.OpenLeaveIndicatorCode = 'C' and LastApprovedLeave.EndDate is not null Then 
    Convert (VarChar,DATEADD(dd,1,LastApprovedLeave.EndDate),112) 
 
 When CurrentLeave.LeaveStatus = 'PENDING' and Ev.OpenLeaveIndicatorCode = 'C' and EV.LastWorkDate is not null 
    Then Convert (VarChar,DATEADD(dd,1,EV.LastWorkDate),112) 
 
 When Ev.OpenLeaveIndicatorCode = 'O' Then 
 
  ------------------------------------------------------------------ 
  -- No Previous APPROVE reported 
  Case When ARC.Field8 IS Null then 
    ISNULL(Convert (VarChar,FirstApprovedLeave.BeginDate,112), 
     Convert (VarChar,CurrentLeave.BeginDate,112)) 
  ------------------------------------------------------------------ 
 
  ------------------------------------------------------------------ 
  -- Action Reason has not changed 
  When ARC.Field8 = ( 
 
  Case When RL.ShortDescription = 'MILITARY' Then 'ML' 
  Else 
  -- P = Protected / U = Unprotected 
   Case 
    When CurrentLeave.LongDescription Like '%FMLA%' Then 'P' 
    When RL.ShortDescription = 'DOMESTIC VIOLENCE' Then 'P' 
    When RL.ShortDescription = 'VICTIM OF CRIME' Then 'P' 
    When RL.ShortDescription = 'VICTIM OF VIOLENCE' Then 'P' 
    Else 'U' 
   End 
   + 
   Case When RL.ShortDescription = 'EE HEALTH' Then 
    Case When CurrentLeave.LongDescription Like '%WC%' Then 'W' 
    Else 'L' 
    End 
   Else JDC.Field2 
   End 
  End) then 
   Case when Convert(VarChar,FirstApprovedLeave.BeginDate,112) > ARC.Field8 Then 
    Convert(VarChar,FirstApprovedLeave.BeginDate,112) -- No Change, But there is a gap in the ApprovedLeave Dates 
   Else 
    ARC.Field5 -- No Change 
   End 
   ------------------------------------------------------------------ 
 
   ------------------------------------------------------------------ 
  -- Action Reason has changed 
  Else Convert (VarChar,CurrentLeave.BeginDate,112) -- Reason has changed send Current Date 
  End 
  ------------------------------------------------------------------ 
 End 
 ,'-','') as EffectiveDate, --( 5) Effective Date 
 ------------------------------------------------------------------------------------------------ 
 
 
 ------------------------------------------------------------------------------------------------ 
 Case When EV.RTWDate is not null and EV.RTWDateTypeCode = 'C' Then 'RFL' 
   When Ev.OpenLeaveIndicatorCode = 'C' and FirstApprovedLeave.BeginDate is not null then 'RFL' 
 Else 'PLA' 
 End as FileAction,  --( 6) File Action 
 ------------------------------------------------------------------------------------------------ 
 Case 
  When CurrentLeave.LeaveStatus = 'DENIED' Then 'LDN' 
-- lsh 5/9/16 - QC 205708 - Added cancelled
  When CurrentLeave.LeaveStatus = 'CANCELLED' Then 'LDN' 
  When EV.RTWDate is not null and EV.RTWDateTypeCode = 'C' Then 'RFL' 
  when Ev.OpenLeaveIndicatorCode = 'C' and FirstApprovedLeave.BeginDate is not null then 'LDN' 
  when CurrentLeave.LeaveStatus = 'PENDING' and Ev.OpenLeaveIndicatorCode = 'C' and EV.LastWorkDate is not null then 'LDN' 
 Else 
 
  Case 
   when CurrentLeave.LeaveStatus = 'PENDING' Then 'P' 
   when CurrentLeave.LeaveStatus = 'APPROVED' Then 'A' 
  Else '' 
  End 
 
  + 
 
   -- Type of Leave: Military 
   Case When RL.ShortDescription = 'MILITARY' Then 'ML' 
 
   Else 
    -- P = Protected / U = Unprotected 
    Case 
     When CurrentLeave.LongDescription Like '%FMLA%' Then 'P' 
     When RL.ShortDescription = 'DOMESTIC VIOLENCE' Then 'P' 
     When RL.ShortDescription = 'VICTIM OF CRIME' Then 'P' 
     When RL.ShortDescription = 'VICTIM OF VIOLENCE' Then 'P' 
    Else 'U' 
    End 
 
    + 
    -- Type of Leave:  L = Medical / W = Worker's Comp / N = Non Medical 
    Case When RL.ShortDescription = 'EE HEALTH' Then 
    Case When CurrentLeave.LongDescription Like '%WC%' Then 'W' 
    Else 'L' 
    End 
    Else JDC.Field2 
    End 
  End 
  End as FileActionReason, 
 ------------------------------------------------------------------------------------------------ 
 
  -- Leave Reason & Leave Status (Used for track changes) 
  -- Medical (L)/ Non-Medical(N)/ Worker’s Comp(W)/ Military identifier(ML) 
 
    -- Type of Leave: Military 
   Case When RL.ShortDescription = 'MILITARY' Then 'ML' 
   Else 
  -- P = Protected / U = Unprotected 
  Case 
   When CurrentLeave.LongDescription Like '%FMLA%' Then 'P' 
   When RL.ShortDescription = 'DOMESTIC VIOLENCE' Then 'P' 
   When RL.ShortDescription = 'VICTIM OF CRIME' Then 'P' 
   When RL.ShortDescription = 'VICTIM OF VIOLENCE' Then 'P' 
  Else 'U' 
  End 
        + 
  Case When RL.ShortDescription = 'EE HEALTH' Then 
   Case When CurrentLeave.LongDescription Like '%WC%' Then 'W' 
   Else 'L' 
   End 
  Else JDC.Field2 
        End 
 End as LeaveReason, 
 ------------------------ 
 CurrentLeave.LeaveStatus, 
 /****************************************************************** 
 If a Confirmed RTW date has been coded and is in the future, 
 we will not send that RFL row until the Confirmed RTW date until it is equal to or less than the reporting date 
 ******************************************************************/ 
  Case 
 When EV.RTWDate > @dteRunDate and EV.RTWDateTypeCode = 'C' Then Convert (VarChar,EV.RTWDate,112) 
 Else Null 
  End, 
  /****************************************************************** 
 No rows will be sent if the Last Day Worked has not been coded 
 ******************************************************************/ 
 Case When LastWorkDate is null 
  and Ev.OpenLeaveIndicatorCode = 'C' 
  and LastApprovedLeave.EndDate is null 
  and (EV.RTWDateTypeCode <> 'C' Or EV.RTWDate is null) Then 'LastWorkDate is Null' 
 
   Else Null 
   End, 
 
 /****************************************************************** 
 Identify pending rows where there has been a previous approved period 
 ******************************************************************/ 
 Case When Ev.OpenLeaveIndicatorCode = 'O' 
   and (EV.RTWDateTypeCode <> 'C' Or EV.RTWDate is null) 
   and CurrentLeave.LeaveStatus = 'PENDING' 
   and FirstApprovedLeave.BeginDate is not null Then Convert (VarChar,FirstApprovedLeave.BeginDate,112) 
 Else Null 
 End,
 Ev.OpenLeaveIndicatorCode -- lsh 5/9/16 
 
 ------------------------------------------------------------------------------------------------ 
From 
 DataIOFMLEvent EV 
 
    Inner Join DataIOFMLRefReasonForLeave RL 
  On RL.mapJobID = Ev.mapJobID 
  and RL.Id = Ev.ReasonForLeaveId 
 
    Inner Join #TmpLeaveStatus CurrentLeave 
  On CurrentLeave.EventID = Ev.EventID 
  and CurrentLeave.CurrentLeave = 1 
 
 Inner Join DataIOFMLEmployee Emp 
  On Ev.mapJobID = Emp.mapJobID 
  And Ev.EmployeePartyID = Emp.PartyId 
 
 Left Join DataIOTCSDemo Ind 
  On Ind.mapJobID = Ev.mapJobID 
  And Ind.EmployeeTaxpayerID = Emp.TaxPayerID 
 
 Left Join mapJobDataConfig JDC On 
  JDC.mapJobId = EV.mapJobId and 
  JDC.Field1 = RL.ShortDescription 
 
 Left Join #TmpApprovedLeaves FirstApprovedLeave 
  On FirstApprovedLeave.EventID = Ev.EventID 
  and FirstApprovedLeave.Latest = 1 
 
 Left Join #TmpLeaveStatus LastApprovedLeave 
  On LastApprovedLeave.EventID = Ev.EventID 
  and LastApprovedLeave.LastApproved = 1 
 
 /*------------------------------------------------------------------------------ 
 If a leave row is sent for an approved leave that is Medical 
 and then a new period is added and it is WC then we would send a new row. 
 In this instance a new effective date would be sent 
------------------------------------------------------------------------------*/ 
 Left Join ArchiveDataIOGenericFMLA ARC 
  On  ARC.KeyField1 = Ev.EventID 
  and ARC.KeyField3 = 'APPROVED' 
  and ARC.Field7 Not in ('RFL','LDN') 
 
Where EV.mapJobId =  @intJobID 
 
Order by EV.EventID 
 
/*------------------------------------------------------------------------------ 
 If a leave row is sent for an approved leave that is Medical 
 and then a new period is added and it is WC then we would send a new row. 
 In this instance a new effective date would be sent 
------------------------------------------------------------------------------*/ 
--PDATE Data 
--SET Data.Field5 = ARC.Field5 
--FROM DataIOGenericFMLA Data 
--Inner Join ArchiveDataIOGenericFMLA ARC 
-- On Data.KeyField1 = ARC.KeyField1 
-- and Data.KeyField3 = ARC.KeyField3 
--Where 
-- ARC.MapJobID = @intJobID 
-- and ARC.Field7 Not in ('RFL','LDN') 
-- and ARC.Field9 = 'APPROVED' 
-- and Data.Field5 < ARC.Field5 
 
 
--------------------------------------- 
 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
---------------------------- 
 Drop Table #TmpLeaveStatus 
 Drop Table #TmpApprovedLeaves 
---------------------------- 
 
 End Try 
 
 Begin Catch 
 
  --Get the SP Name 
  SELECT @varSPName = OBJECT_NAME(@@PROCID) 
 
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

go
dba.stagetodbo
go
