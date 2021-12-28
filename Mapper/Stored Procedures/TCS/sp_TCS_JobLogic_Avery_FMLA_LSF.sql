Create Procedure [dbo].[sp_TCS_JobLogic_Avery_FMLA_LSF] 
      ( 
       @intClientID  as int, 
       @intJobID   as int, 
       @intSystemID  as int, 
       @intJobRunLogID  as int, 
       @intTestMode  as int, 
       @intAuditMode  as int, 
       @intTrackChanges as int 
      ) 
As 
Begin 
 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for Avery 
 
Inputs : ClientID 
   JobID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns : None 
 
Authors : Seamus Cunningham 17-Feb-2015 
 
History : QC:200855 
 
Notes : 
-- EXEC DBA.StageToDBO 
*******************************************************************/ 
 
Declare @intError    int 
Declare @varMessage    varchar(255) 
Declare @varSPName    varchar(50) 
 
Declare @varStoredProc   varchar(200) 
Declare @varLogMsg    varchar(500) 
Declare @vcRegValue    varchar(255) 
Declare @RunDate    DateTime 
Declare @sRunDate    VarChar(8) 
Declare @iRunLogId    Int 
Declare @key     varchar(30) 
 
/* 
 Declare @intClientID  int 
 Declare @intJobID   int 
 Declare @intJobRunLogID  int 
 Declare @intTestMode  int 
 Declare @intAuditMode  int 
 Declare @intTrackChanges int 
 
 Set  @intClientID  = 22068 
 SET  @intJobID    = 3834 
 SET  @intJobRunLogID  = -1 
 SET  @intTestMode   = 1 
 SET  @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
Set @varStoredProc = 'sp_TCS_JobLogic_Avery_FMLA_LSF' 
 
Begin Try 
 
/****************************************************************** 
 Get RestoreArchiveFromLoadLogID 
*******************************************************************/ 
Set @varLogMsg = 'Get RestoreArchiveFromLoadLogID' 
 
Exec sp_mapGetDBRegValue @intClientID, 
      @intJobID, 
      'RestoreArchiveFromLoadLogID', 
      @vcRegValue OUTPUT 
 
If (@vcRegValue Is Null) 
Begin 
 Set @iRunLogId = -1 
End 
Else 
Begin 
 Set @iRunLogId = Convert (Int, @vcRegValue) 
End 
 
Set @vcRegValue = NULL 
 
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@iRunLogId) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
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
 
----------------------------------------- 
-- If @runDate = Monday 
--       set @runDate to previous Friday 
--   else set runDate to previous day 
----------------------------------------- 
Set @runDate = Case 
     When datepart (dw,@runDate) = 2 Then DateAdd (dd,-3,@runDate) 
     Else DateAdd (dd,-1,@runDate) 
    End 
 
Set @sRunDate = Convert (VarChar(8),@RunDate,112) 
Set @vcRegValue = NULL 
 
Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
  Header Record Mapping - (1) 
*******************************************************************/ 
Set @varLogMsg = 'Header Record Mapping - 1' 
 
Select @key = 'H' 
 
Insert Into DataIOGenericFMLA ( 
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
 Field8 
 ,Field9) 
Select Distinct 
 @intJobID,     -- mapJobID 
 @intJobRunLogID,   -- mapJobRunLogID 
 0,     -- mapDirectionFlag 
 @intSystemID,    -- mapSystemID 
 @intClientID,    -- mapClientID 
 'H',      -- mapRecordType 
 NULL,      -- mapActionCode 
 NULL,      -- mapErrorCode 
 'EventID/ClaimID',   -- KeyField1 
 @key,      -- KeyField2 
 @key,      -- KeyField3 
 'H', 
 'Employee ID', 
 'Empl_Rcd', 
 'Effective Date', 
 'Action', 
 'Action Reason', 
 'Change Indicator', 
 'Employee Location' 
 ,'Name' 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Detail Record Mapping - (2) Build Approved Leave List 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - 2 Build Approved Leave List' 
 
Select Distinct 
 LPPS.EventID, 
 LPPS.PeriodID, 
 L.BeginDate, 
 SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription 
  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription 
  When 'APPROVED-NON COUNT' Then '5Approved' 
  When 'Pending' Then '4'+LPPS.ProtectionStatusDescription 
  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription 
  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription            When 'Cancelled-Error' Then '1Cancelled' 
 Else '4Pending' 
 End),6,25) As LeaveStatus, 
 0 As CurrentLeave 
Into #TmpLeaveStatus 
From DataIOFMLLeaveProtectionStatus LPPS 
 
Inner Join DataIOFMLLeave L 
 On L.mapJobId = LPPS.mapJobId 
 And L.EventID  = LPPS.EventID 
 And L.PeriodID = LPPS.PeriodID 
 And L.mapErrorCode Is Null 
 
Where LPPS.mapJobID = @intJobID 
-- And LPPS.ProtectionStatusDescription Like '%Approved%' 
-- And L.PeriodTypeCode = 'Full' 
Group By 
 LPPS.EventID, 
 LPPS.PeriodID, 
 L.BeginDate 
Order By 
 LPPS.EventID, 
 LPPS.PeriodID 
 
----------------------------------------- 
Update #TmpLeaveStatus 
Set CurrentLeave = 1 
From #TmpLeaveStatus T 
Where T.BeginDate = (Select max (T2.BeginDate) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID) 
----------------------------------------- 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/*************************************************** 
Create Protections - (3) Lookup Table 
***************************************************/ 
Set @varLogMsg = 'Create Protections - (3) Lookup Table' 
 
Declare @ProtectionsList Table ( 
 EventId Int, 
 PeriodId Int, 
 Status VarChar(80), 
 Description VarChar(20)) 
 
Insert Into @ProtectionsList 
 
Select Distinct 
 LPPS.EventID, 
 LPPS.PeriodID, 
 
 Case LPPS.ProtectionStatusDescription 
  When 'Approved' Then LPPS.ProtectionStatusDescription 
  When 'APPROVED-NON COUNT' Then 'Approved' 
  When 'Pending' Then LPPS.ProtectionStatusDescription 
  When 'Cancelled' Then LPPS.ProtectionStatusDescription 
  When 'Denied' Then LPPS.ProtectionStatusDescription 
  When 'Cancelled-Error' Then 'Cancelled' 
  Else 'Pending' 
 End As LeaveStatus, 
 LPT.ShortDescription 
From DataIOFMLLeaveProtectionStatus LPPS 
Inner Join DataIOFMLLeave L 
 On L.mapJobId = LPPS.mapJobId 
 And L.EventID  = LPPS.EventID 
 And L.PeriodID = LPPS.PeriodID 
 And L.mapErrorCode Is Null 
Left Outer Join DataIOFMLRefLeaveProtectionType LPT 
 On LPT.mapJobID = LPPS.mapJobId 
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
Where LPPS.mapJobID = @intJobID 
And Case LPPS.ProtectionStatusDescription 
  When 'Approved' Then LPPS.ProtectionStatusDescription 
  When 'APPROVED-NON COUNT' Then 'Approved' 
  When 'Pending' Then LPPS.ProtectionStatusDescription 
  When 'Cancelled' Then LPPS.ProtectionStatusDescription 
  When 'Denied' Then LPPS.ProtectionStatusDescription 
  When 'Cancelled-Error' Then 'Cancelled' 
  Else 'Pending' 
 End In ('Approved','Pending') 
 
Select 
Ev.EventID, 
LV.PeriodTypeCode, 
Ev.OpenLeaveIndicatorCode, 
TLS.LeaveStatus, 
Stuff(( Select ( ',' + PL.Description) 
   From @ProtectionsList PL 
   Where PL.EventID= LV.EventID 
    And PL.PeriodId= LV.PeriodID 
    And PL.Status = TLS.LeaveStatus 
   Order By PL.Description 
   For XML Path ('')) ,1,1,'') as Protections 
Into #TmpProtectionsLookup 
From DataIOFMLEvent Ev 
 
Left Outer Join DataIOFMLEventSTDClaim STD 
 On STD.mapJobId = Ev.mapJobId 
 And STD.EventId = Ev.EventID 
 
Left Outer Join DataIOClaimantInfo CLI 
 On STD.ClaimID = CLI.ClaimID 
 And STD.mapJobID = CLI.mapJobID 
 
Inner Join DataIOFMLLeave Lv 
 On Lv.mapJobID = Ev.mapJobID 
 And LV.EventID = Ev.EventID 
 And Lv.BeginDate >= IsNull (CLI.DisabilityCertifyEndDate,'1900-01-01') 
 And Lv.PeriodID = ( Select Min (Lv2.PeriodId) 
      From DataIOFMLLeave Lv2 
      Inner Join #TmpLeaveStatus TLS2 
       On  TLS2.EventID = Lv2.EventID 
       And TLS2.PeriodId = Lv2.PeriodId 
      Where Lv2.mapJobID = Ev.mapJobID 
       And LV2.EventID = Ev.EventID 
       And Lv2.BeginDate >= IsNull (CLI.DisabilityCertifyEndDate,'1900-01-01')) 
 Inner Join #TmpLeaveStatus TLS 
 On  TLS.EventID = Ev.EventID 
 And TLS.PeriodId = LV.PeriodId 
 Where 
 Ev.mapJobId = @intJobID 
 And LV.PeriodTypeCode = 'Full' 
 And Ev.OpenLeaveIndicatorCode = 'O' 
 And TLS.LeaveStatus = 'APPROVED' 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Detail Record Mapping - (4) LOA - STD 
 ----------------------------------- 
 Only for Approved STD claims. 
 Should the EE have any NPPs 
 and a confirmed RTW date has been provided 
 and the claim reopens in an approved stauts 
 send a new start date. 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - 4 LOA - STD' 
 
Insert Into DataIOGenericFMLA ( 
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
 Field8 
 ,Field9) 
 Select Distinct 
 @intJobID,        -- mapJobID 
 @intJobRunLogID,      -- mapJobRunLogID 
 0,          -- mapDirectionFlag 
 @intSystemID,       -- mapSystemID 
 @intClientID,       -- mapClientID 
 'D',         -- mapRecordType 
 NULL,         -- mapActionCode 
 NULL,         -- mapErrorCode 
 C.ClaimId,        -- KeyField1 
 'LOA',         -- KeyField2 
 'LOA',         -- KeyField3 
 'D',         --( 1) Record Type 
 R8.EmployeeIdentifier,     --( 2) EEID 
 null,         --( 3) Empl_Rcd 
Case 
 When Exists (Select * 
  From DataIOClaimStatus CS3 
  Where CS3.mapJobID = @intJobID 
  And CS3.ClaimStatusTypeCode = 'PAYINP' 
  And CS3.BeginRowDate >= --< @runDate 
 
   (Select Max (CS2.BeginRowDate) 
           From DataIOClaimStatus CS2 
           Where CS2.mapJobID = CS3.mapJobId 
            And (   CS2.ClaimStatusEventCode = 'NT' 
              or (CS2.ClaimStatusEventCode = 'OP' And CS2.ClaimStatusTypeCode = 'DECPEN')) 
            And CS2.ClaimId = CS3.ClaimId 
            And Convert(VarChar, CS2.BeginRowDate,112) < @srundate 
            And CS2.BeginRowDate >= (Select Max (CS5.BeginRowDate) 
                  From DataIOClaimStatus CS5 
                  Where CS5.mapJobID = CS2.mapJobId 
                   And CS5.ClaimStatusTypeCode = 'PAYINP' 
                   And CS5.ClaimId = CS2.ClaimId 
                   And CS5.BeginRowDate <= CS2.BeginRowDate)) 
 
 And CS3.ClaimID = C.ClaimId) 
 And Ev.RTWDate is not null and ev.RTWDateTypeCode = 'C' 
 
 Then 
  Convert(VarChar(10),IsNull  ( 
  DateAdd(dd,1,(Select Max (CPD.EndDate) 
               From DataIOClaimPaymentDetail CPD 
               Where CPD.mapJobID = C.mapJobId 
              And CPD.ClaimId = C.ClaimId 
              And CPD.ComponentCode In ('NPP'))) 
  ,CPay.PaymentPeriodBeginDate) , 101) 
 
Else 
 CONVERT(VARCHAR,Dateadd(d,1,CLI.LastWorkDate),101) 
 -- Convert(VarChar(10),CLI.DisabilityBeginDate, 101) 
End  ,                            --( 4) Effective Date of the Action/Action Reason 
 
 'LOA',       --( 5) Action 
 'STD',       --( 6) Action Reason 
 
 Null,       --( 7) Change Indicator 
 R8.LocationCode     --( 8) Employee Location 
 ,RTRIM(Me.NameFirst) + ', ' + RTRIM(Me.NameLast) 
From 
 DataIOClaim C 
 
 Inner Join DataIOClaimStatus CS 
  On CS.ClaimId = C.ClaimId 
  And CS.mapJobId = C.mapJobID 
  And Convert(VarChar, CS.BeginRowDate,112)<= @srundate 
  -- And Convert(VarChar, CS.EndRowDate,112)>= @srundate 
  And CS.BeginRowDate = (Select min (BeginRowDate) 
From DataIOClaimStatus CS2 
   Where CS2.ClaimId = C.ClaimId 
   And CS2.mapJobId = C.mapJobID 
   And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate 
   -- And Convert(VarChar, CS2.EndRowDate,112)>= @srundate 
   And CS2.ClaimStatusTypeCode = 'PAYINP') 
 
 Inner Join DataIOMember ME 
  On C.SubscriberID = ME.MemberID 
  And C.mapJobID = ME.mapJobID 
 
 Left Join dwMapRecord8 R8 
  On R8.mapJobId = ME.mapJobId 
  And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','') 
 
 Inner Join DataIOClaimantInfo CLI 
  On C.ClaimID = CLI.ClaimID 
  And C.mapJobID = CLI.mapJobID 
 
 Inner Join DataIOComponentPayee CP 
  On C.ClaimID  = CP.ClaimID 
  And C.mapJobID = CP.mapJobID 
 
 Left Outer Join DataIOClaimPayment CPay 
  On CPay.mapJobID = C.mapJobID 
  And CPay.ClaimID = C.ClaimId 
  And CPay.ClaimPaymentID = (Select Top 1 CPay2.ClaimPaymentId 
   From DataIOClaimPayment CPay2 
   Where C.mapJobID = CPay2.mapJobId 
   And C.ClaimID = CPay2.ClaimId 
   And CPay2.BeginRowDate <= @rundate 
   Order By CPay2.BeginRowDate Desc) 
 
   Left Outer Join DataIOFMLEventSTDClaim STD 
  On STD.mapJobId = C.mapJobId 
  And STD.ClaimID = C.ClaimID 
 
   Left Join DataIOFMLEvent EV 
  On EV.mapJobId = C.mapJobId 
  And EV.EventID = STD.EventID 
 
Where C.mapJobID = @intJobID 
 And C.AdminAreaCode In ('SIS','STD') 
 and CP.ComponentCode Not In ('RBB','PBB','WC') 
 
 
 /****************************************************************** 
 Detail Record Mapping - (5) FMLA LOA  MED,MIL,PER,JPL 
 ----------------------------------------------- 
 MED: This means no job protected leave. 
  Corp leave will be coded. 
  No end date is provided on the feed at any point going forward. 
 MIL: When there is a Military protection approved within NL. 
 PER: Personal Leave of Absence for reasons other than Medical, Military 
   and job protected leaves. 
   Unum will code with a corp code. 
   Approval only should be on the feed. 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - 5 FMLA LOA  MED,MIL,PER,JPL' 
 
 
Insert Into DataIOGenericFMLA ( 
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
 Field8 
 ,Field9) 
Select Distinct 
 @intJobID,         -- mapJobID 
 @intJobRunLogID,   -- mapJobRunLogID 
 0,     -- mapDirectionFlag 
 @intSystemID,      -- mapSystemID 
 @intClientID,      -- mapClientID 
 'D',    -- mapRecordType 
 NULL,    -- mapActionCode 
 NULL,    -- mapErrorCode 
 Ev.EventId,     -- KeyField1 
 'LOA',    -- KeyField2 
 'LOA',          -- KeyField3 
 'D',          --( 1)  Record Type 
 R8.EmployeeIdentifier,      --( 2)  EEID 
 null,          --( 3)  Empl_Rcd 
 
-- Convert(VarChar(10), Cast (LV.BeginDate As DateTime), 101) as EffectiveDate, 
 CONVERT(VARCHAR,Dateadd(d,1,Ev.LastWorkDate),101) as EffectiveDate, 
            --( 4)  Effective Date of the Action/Action Reason 
 'LOA',          --( 5)  Action 
 Case 
  When RSN.ShortDescription = 'Military' Then 'MIL' 
  When PL.Protections Like '%MLOA%' Then 'MED' 
  When PL.Protections Like '%PLOA%' Then 'PER' 
  Else 'JPL' 
 End,          --( 6)  Action Reason 
 Null,          --( 7) Change Indicator 
 R8.LocationCode        --( 8) Employee Location 
 ,RTRIM(Emp.FirstName) + ', ' + RTRIM(Emp.LastName) 
From DataIOFMLEvent Ev 
 
Join #TmpProtectionsLookup PL 
 On Ev.EventId = PL.EventID 
 
Left Outer Join DataIOFMLEventSTDClaim STD 
 On STD.mapJobId = Ev.mapJobId 
 And STD.EventId = Ev.EventID 
Left Outer Join DataIOClaimantInfo CLI 
 On STD.ClaimID = CLI.ClaimID 
 And STD.mapJobID = CLI.mapJobID 
Inner Join DataIOFMLLeave Lv 
 On Lv.mapJobID = Ev.mapJobID 
 And LV.EventID = Ev.EventID 
 And Lv.BeginDate >= IsNull (CLI.DisabilityCertifyEndDate,'1900-01-01') 
 And Lv.PeriodID = ( Select Min (Lv2.PeriodId) 
      From DataIOFMLLeave Lv2 
      Inner Join #TmpLeaveStatus TLS2 
       On  TLS2.EventID = Lv2.EventID 
       And TLS2.PeriodId = Lv2.PeriodId 
      Where Lv2.mapJobID = Ev.mapJobID 
       And LV2.EventID = Ev.EventID 
       And Lv2.BeginDate >= IsNull (CLI.DisabilityCertifyEndDate,'1900-01-01')) 
 
Inner Join #TmpLeaveStatus TLS 
 On  TLS.EventID = Ev.EventID 
 And TLS.PeriodId = LV.PeriodId 
 And TLS.LeaveStatus = 'APPROVED' 
 And TLS.CurrentLeave = 1 
 
Left Outer Join DataIOFMLRefLeaveClassification CL 
 On CL.mapJobId = Ev.mapJobId 
 And CL.ClassificationID = Lv.ClassificationID 
Left Outer Join DataIOFMLRefReasonForLeave RSN 
 On RSN.ID = Ev.ReasonForLeaveID 
 And RSN.mapJobID = Ev.mapJobId 
Inner Join DataIOFMLEmployee Emp 
 On Ev.mapJobID = Emp.mapJobID 
 And Ev.EmployeePartyID = Emp.PartyId 
Inner Join dwMapRecord8 R8 
 On R8.mapJobId = Ev.mapJobId 
 And R8.TaxpayerIdentifier = Emp.TaxPayerId 
Left Outer Join DataIOClaimStatus CS 
 On CS.ClaimId = STD.ClaimId 
 And CS.mapJobId = STD.mapJobID 
 And Convert(VarChar, CS.BeginRowDate,112)<= @srundate 
 And Convert(VarChar, CS.EndRowDate,112)>= @srundate 
Where Ev.mapJobId = @intJobID 
 And PL.PeriodTypeCode = 'Full' 
 AND PL.OpenLeaveIndicatorCode = 'O' 
 And ( STD.EventID Is Null 
   or (CS.ClaimStatusEventCode = 'CL' 
   And CS.ClaimStatusTypeCode <> 'PAYINP')) 
 Order by R8.EmployeeIdentifier 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Detail Record Mapping - (6) STD RLD 
 ---------------------------------- 
 Should only be used when the STD claim has been approved and the RBB/PBB has been coded. 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - 6 STD RLD' 
 
Insert Into DataIOGenericFMLA ( 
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
 Field8 
 ,Field9) 
Select Distinct 
 @intJobID,       -- mapJobID 
 @intJobRunLogID,     -- mapJobRunLogID 
 0,         -- mapDirectionFlag 
 @intSystemID,      -- mapSystemID 
 @intClientID,      -- mapClientID 
 'D',        -- mapRecordType 
 NULL,        -- mapActionCode 
 NULL,        -- mapErrorCode 
 CL.ClaimId,       -- KeyField1 
 'RFL',        -- KeyField2 
 'RFL',        -- KeyField3 
 'D',        --( 1)  Record Type 
 R8.EmployeeIdentifier,    --( 2)  EEID 
 null,        --( 3)  Empl_Rcd 
 Convert(VarChar(10), Cast (CP.BeginDate As DateTime), 101), 
          --( 4)  Effective Date of the Action/Action Reason 
 'RFL',        --( 5)  Action 
 'RLD',        --( 6)  Action Reason 
 Null,        --( 7) Change Indicator 
 R8.LocationCode      --( 8) Employee Location 
 ,RTRIM(Me.NameFirst) + ', ' + RTRIM(Me.NameLast) 
From DataIOClaim CL 
 Join DataIOComponentPayee CP 
  On CP.mapJobID = CL.mapJobID 
  And CP.ClaimID = CL.ClaimID 
  And CP.ComponentCode IN ('RBB','PBB') 
 Inner Join DataIOMember ME 
  On CL.SubscriberID = ME.MemberID 
  And CL.mapJobID = ME.mapJobID 
 Left Join dwMapRecord8 R8 
  On R8.mapJobId = ME.mapJobId 
  And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','') 
 Where 
 CL.mapJobID = @intJobID 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Detail Record Mapping - (7) FMLA RFL 
 ---------------------------------- 
 Confirmed RTW Only 
 For both STD and FMLA Use the NL FMLA leave confirmed RTW date. 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - 7 FMLA RFL' 
Insert Into DataIOGenericFMLA ( 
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
 Field8 
 ,Field9) 
Select Distinct 
 @intJobID,       -- mapJobID 
 @intJobRunLogID,     -- mapJobRunLogID 
 0,         -- mapDirectionFlag 
 @intSystemID,      -- mapSystemID 
 @intClientID,      -- mapClientID 
 'D',        -- mapRecordType 
 NULL,        -- mapActionCode 
 NULL,        -- mapErrorCode 
 R8.EmployeeIdentifier,      -- KeyField1 
 Ev.RTWDate,     -- KeyField2 
 'RFL',       -- KeyField3 
 'D',        --( 1)  Record Type 
 R8.EmployeeIdentifier,    --( 2)  EEID 
  null,        --( 3)  Empl_Rcd 
  Convert(VarChar(10), Cast (Ev.RTWDate As DateTime), 101), 
         --( 4) Effective Date of the Action/Action Reason 
 'RFL',    --( 5)  Action 
 'RFL',        --( 6)  Action Reason 
  Null,        --( 7) Change Indicator 
  R8.LocationCode     --( 8) Employee Location 
  ,RTRIM(Emp.FirstName) + ', ' + RTRIM(Emp.LastName) 
 
From DataIOFMLEvent Ev 
---------------------------------- 
-- leave or claim has been approved 
Inner Join #TmpLeaveStatus TLS 
 On  TLS.EventID = Ev.EventID 
 And TLS.LeaveStatus = 'APPROVED' 
 And TLS.CurrentLeave = 1 
----------------------------------- 
Inner Join DataIOFMLEmployee Emp 
 On Ev.mapJobID = Emp.mapJobID 
 And Ev.EmployeePartyID = Emp.PartyId 
Left Join dwMapRecord8 R8 
 On R8.mapJobId = Ev.mapJobId 
 And R8.TaxpayerIdentifier = Emp.TaxPayerId 
Left Outer Join DataIOFMLEventSTDClaim STD 
 On STD.mapJobId = Ev.mapJobId 
 And STD.EventId = Ev.EventID 
Where Ev.mapJobId = @intJobID 
 And Ev.RTWDateTypeCode = 'C' 
 And Ev.RTWDate Is Not Null 
 And STD.EventID Is Null 
 
 UNION 
--Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
--/****************************************************************** 
-- Detail Record Mapping - (8) STD RFL 
-- --------------------------------- 
-- Confirmed RTW Only 
-- For both STD and FMLA Use the NL FMLA leave confirmed RTW date.                      --*******************************************************************/ 
--Set @varLogMsg = 'Detail Record Mapping - 8 STD RFL' 
 
--Insert Into DataIOGenericFMLA ( 
-- mapJobID, 
-- mapJobRunLogID, 
-- mapDirectionFlag, 
-- mapSystemID, 
-- mapClientID, 
-- mapRecordType, 
-- mapActionCode, 
-- mapErrorCode, 
-- KeyField1, 
-- KeyField2, 
-- KeyField3, 
-- Field1, 
-- Field2, 
-- Field3, 
-- Field4, 
-- Field5, 
-- Field6, 
-- Field7, 
-- Field8 
-- ,Field9) 
Select Distinct 
 @intJobID,     -- mapJobID 
 @intJobRunLogID,   -- mapJobRunLogID 
 0,       -- mapDirectionFlag 
 @intSystemID,    -- mapSystemID 
 @intClientID,    -- mapClientID 
 'D',      -- mapRecordType 
 NULL,      -- mapActionCode 
 NULL,      -- mapErrorCode 
 R8.EmployeeIdentifier,  -- KeyField1 
 Ev.RTWDate,    -- KeyField2 
 'RFL',      -- KeyField3 
 'D',        --( 1)  Record Type 
 R8.EmployeeIdentifier,    --( 2)  EEID 
 null,        --( 3)  Empl_Rcd 
 Convert(VarChar(10), Cast (Ev.RTWDate As DateTime), 101), 
          --( 4)  Effective Date of the Action/Action Reason 
 'RFL',        --( 5)  Action 
 'RFL',        --( 6)  Action Reason 
 Null,        --( 7) Change Indicator 
 R8.LocationCode      --( 8) Employee Location 
 ,RTRIM(Me.NameFirst) + ', ' + RTRIM(Me.NameLast) 
 
From DataIOClaim C 
Inner Join DataIOClaimStatus CS 
 On CS.ClaimId = C.ClaimId 
 And CS.mapJobId = C.mapJobID 
 And Convert(VarChar, CS.BeginRowDate,112)<= @srundate 
 And Convert(VarChar, CS.EndRowDate,112)>= @srundate 
Inner Join DataIOMember ME 
 On C.SubscriberID = ME.SubscriberID 
 And C.mapJobID = ME.mapJobID 
Left Join dwMapRecord8 R8 
 On R8.mapJobId = ME.mapJobId 
 And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','') 
Inner Join DataIOClaimantInfo CLI 
 On C.ClaimID = CLI.ClaimID 
 And C.mapJobID = CLI.mapJobID 
Inner Join DataIOFmlEventSTDClaim STD 
 On C.ClaimID = STD.ClaimID 
 And C.mapJobID = STD.mapJobID 
 And STD.CreateDate= (Select MAX (CreateDate) 
      From DataIOFmlEventSTDClaim STD2 
      Where STD.mapJobID = STD2.mapJobID 
       And STD.ClaimID = STD2.ClaimID) 
Inner Join DataIOFMLEvent Ev 
 On C.mapJobID = Ev.mapJobID 
 And Ev.EventId = STD.EventId 
 ---------------------------------- 
 -- leave or claim has been approved 
 Inner Join #TmpLeaveStatus TLS 
 On  TLS.EventID = Ev.EventID 
 And TLS.LeaveStatus = 'APPROVED' 
 And TLS.CurrentLeave = 1 
 ---------------------------------- 
Where C.mapJobID = @intJobID 
 And Ev.RTWDateTypeCode = 'C' 
 And Ev.RTWDate Is Not Null 
 And C.AdminAreaCode In ('SIS','STD') 
 And (Ev.ClosedReasonCode <> 'ERROR' 
 or (Select  Count (*) 
      From DataIOFmlEventSTDClaim STD2 
      Where STD.mapJobID = STD2.mapJobID 
       And STD.ClaimID = STD2.ClaimID 
       And STD.CreateDate = STD2.CreateDate) <= 1) 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Detail Record Mapping - (9) STD Closed 
*******************************************************************/ 
Set @varLogMsg = 'Detail Record Mapping - 9 STD Closed' 
 
Insert Into DataIOGenericFMLA ( 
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
 Field8 
 ,Field9) 
 
Select Distinct 
 @intJobID,     -- mapJobID 
 @intJobRunLogID,   -- mapJobRunLogID 
 0,       -- mapDirectionFlag 
 @intSystemID,    -- mapSystemID 
 @intClientID,    -- mapClientID 
 'D',      -- mapRecordType 
 NULL,      -- mapActionCode 
 NULL,      -- mapErrorCode 
 C.ClaimId,     -- KeyField1 
 'LOA',      -- KeyField2 
 'LOA',      -- KeyField3 
 'D',      --( 1)  Record Type 
 R8.EmployeeIdentifier,  --( 2)  EEID 
 null,      --( 3)  Empl_Rcd 
 null,      --( 4)  Effective Date of the Action/Action Reason 
 'LOA',      --( 5)  Action 
 'RDN',      --( 6)  Action Reason 
 Null,      --( 7) Change Indicator 
 R8.LocationCode   --( 8) Employee Location 
 ,RTRIM(Me.NameFirst) + ', ' + RTRIM(Me.NameLast) 
From DataIOClaim C 
Inner Join DataIOClaimStatus CS 
 On CS.ClaimId = C.ClaimId 
 And CS.mapJobId = C.mapJobID 
 And Convert(VarChar, CS.BeginRowDate,112)<= @srundate 
 And Convert(VarChar, CS.EndRowDate,112)>= @srundate 
Inner Join DataIOMember ME 
 On C.SubscriberID = ME.SubscriberID 
 And C.mapJobID = ME.mapJobID 
Inner Join dwMapRecord8 R8 
 On R8.mapJobId = ME.mapJobId 
 And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','') 
Inner Join DataIOClaimantInfo CLI 
 On C.ClaimID = CLI.ClaimID 
 And C.mapJobID = CLI.mapJobID 
Left Outer Join DataIOFmlEventSTDClaim STD 
 On C.ClaimID = STD.ClaimID 
 And C.mapJobID = STD.mapJobID 
Left Outer Join DataIOFMLEvent Ev 
 On C.mapJobID = Ev.mapJobID 
 And Ev.EventId = STD.EventId 
Where C.mapJobID = @intJobID 
 And CS.ClaimStatusEventCode = 'CL' 
 And ClaimStatusTypeCode Not In ('PAYINP','MUERR','TERM','DENIAL') 
 And (Ev.RTWDateTypeCode <> 'C' or Ev.RTWDate Is Null) 
 And C.AdminAreaCode In ('SIS','STD') 
 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/****************************************************************** 
 Drop Temp Tables 
*******************************************************************/ 
------------------------------------ 
Drop Table #TmpLeaveStatus 
Drop Table #TmpProtectionsLookup 
------------------------------------ 
 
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
