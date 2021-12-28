Create Procedure [STAGE].sp_TCS_JobLogic_Maine_FMLA_Payroll_Test 
 ( 
  @intClientID    as int, 
  @intJobID      as int, 
  @intSystemID  as int, 
  @intJobRunLogID  as int, 
  @intTestMode    as int, 
  @intAuditMode    as int, 
  @intTrackChanges as int 
 ) 
 
As Begin 
 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for the Maine Custom FML Report 
 
Inputs  : ClientID 
   JobID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns : None 
 
Authors : Seamus Cunningham 22-January-2014 
Reviewer: Sean Macklin 22-January-2014 
 
History: 
 
Notes: 
 
Example: EXECUTE [sp_TCS_JobLogic_Maine_FMLA_Payroll_Test]   22030 ,1666 ,3  ,-1  ,0  ,0  ,1 
-- EXEC DBA.StageToDBO 
*******************************************************************/ 
 
DECLARE @intError  int 
DECLARE @varMessage    varchar(255) 
DECLARE @varSPName    varchar(50) 
 
DECLARE @varStoredProc   varchar(200) 
DECLARE @varLogMsg    varchar(500) 
DECLARE @nDetailRecordCount INT 
 
DECLARE @vcRegValue VARCHAR(255) 
 
DECLARE @dteCurrentDate VARCHAR(10) 
 
DECLARE @dteRunDate    DATETIME 
 
/* 
 DECLARE @intClientID  int 
 DECLARE @intJobID   int 
 DECLARE @intJobRunLogID  int 
 DECLARE @intTestMode  int 
 DECLARE @intAuditMode  int 
 DECLARE @intTrackChanges int 
 
 SET  @intClientID  = 22057 
 SET  @intJobID    = 3322 
 SET  @intJobRunLogID  = -1 
 SET  @intTestMode   = 1 
 SET @intAuditMode  = 0 
 SET  @intTrackChanges = 0 
*/ 
 
BEGIN TRY 
Set @varSPName = 'sp_TCS_JobLogic_Maine_FMLA_Payroll_Test' 
 
--------------------------------------------------------------------------------------------------------------------------- 
SET @varLogMsg = 'Begin: sp_TCS_JobLogic_Maine_FMLA_Payroll_Test - ' + Cast(Convert(VarChar(25),GetDate(),120) As VarChar) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--------------------------------------------------------------------------------------------------------------------------- 
--------------------------------------------------------------------------------------------------------------------------- 
SET @varLogMsg = 'Prameters: (' 
		+ Cast(@intClientID As VarChar) + ',' 
	    + Cast(@intJobID As VarChar) + ',' 
		+ Cast(@intSystemID As VarChar) + ',' 
		+ Cast(@intJobRunLogID As VarChar) + ',' 
		+ Cast(@intTestMode As VarChar) + ',' 
		+ Cast(@intAuditMode As VarChar) + ',' 
		+ Cast(@intTrackChanges As VarChar) + ')' 
		 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--------------------------------------------------------------------------------------------------------------------------- 
 
 
/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
SET @varLogMsg = 'Set Run Date' 
 
EXEC sp_mapGetDBRegValue @intClientID, 
       @intJobID, 
       'JobRunDate', 
       @vcRegValue OUTPUT 
 
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
BEGIN 
 SET @dteRunDate = GetDate() 
END 
ELSE 
BEGIN 
 SET @dteRunDate= CONVERT(datetime, @vcRegValue) 
END 
 
SET @vcRegValue = NULL 
 
SET @dteCurrentDate = CONVERT(varchar(10), @dteRunDate, 10) 
--------------------------------------------------------------------------------------------------------------------------- 
SET @varLogMsg = 'Completed: Set Run Date' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--------------------------------------------------------------------------------------------------------------------------- 
 
/*************************************************** 
Create Report Reason Lookup Table 
***************************************************/ 
Select Distinct 
  AH.EventID, 
  AH.PeriodID, 
  RefReason.OCIReason as ReportReason, 
  RefReason.Priority 
Into #TmpReportReasonList_P1 
From DataIOFMLActionHistory AH 
 Inner Join FMLOCIRefReportReason RefReason 
 On AH.LeaveActionID = RefReason.FMLLeaveActionID 
Where AH.mapJobID = @intJobID 
 And AH.PeriodID Is Not Null 
ORDER BY EventID 
 
Select Distinct 
LV.EventID, 
LV.PeriodID, 
Stuff(( Select ( ',' + RL1.ReportReason) 
 From #TmpReportReasonList_P1 RL1 
    Where RL1.EventID= LV.EventID 
    And RL1.PeriodId= LV.PeriodID 
    Order By RL1.Priority 
    For XML Path ('')) ,1,1,'') AS ReportReason 
 
Into #TmpReportReasonList 
From DataIOFMLEvent Ev 
Inner join DataIOFMLLeave Lv 
      On LV.mapJobID = Ev.mapJobID 
      And LV.EventID = Ev.EventID 
 
Where Ev.mapJobId =  @intJobID 
ORDER BY LV.EventID, 
LV.PeriodID 
 
Drop Table #TmpReportReasonList_P1 
CREATE INDEX TRLIndex ON #TmpReportReasonList(EventId, PeriodId) 
 
--------------------------------------------------------------------------------------------------------------------------- 
SET @varLogMsg = 'Completed: Create Report Reason Lookup Table' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--------------------------------------------------------------------------------------------------------------------------- 
 
/*************************************************** 
Create Leave Status Lookup Table 
***************************************************/ 
Select 
 LPPS.EventID, 
 LPPS.PeriodID, 
 SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription 
 When 'Approved' Then '6'+LPPS.ProtectionStatusDescription 
  When 'APPROVED-NON COUNT' Then '5Approved' 
  When 'Pending' Then '4'+LPPS.ProtectionStatusDescription 
  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription 
  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription 
  When 'Cancelled-Error' Then '1Cancelled' 
  Else '4Pending' 
 End),6,25) As LeaveStatus 
Into #TmpLeaveStatus 
From DataIOFMLLeaveProtectionStatus LPPS 
Inner Join DataIOFMLLeave L 
 On L.mapJobId = LPPS.mapJobId 
 And L.EventID  = LPPS.EventID 
 And L.PeriodID = LPPS.PeriodID 
 And L.mapErrorCode Is Null 
Where LPPS.mapJobID = @intJobID 
Group By 
 LPPS.EventID, 
 LPPS.PeriodId 
 
CREATE INDEX TLSIndex ON #TmpLeaveStatus(EventId, PeriodId) 
 
--------------------------------------------------------------------------------------------------------------------------- 
SET @varLogMsg = 'Completed: Create Leave Status Lookup Table' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--------------------------------------------------------------------------------------------------------------------------- 
 
/*************************************************** 
Create Status Reason Lookup Table 
***************************************************/ 
 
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
 End As Status, 
 PSR.ShortDescription as Description 
Into #TmpStatusReasonList_P1 
From DataIOFMLLeaveProtectionStatus LPPS 
 Inner Join DataIOFMLLeave L 
 On L.mapJobId = LPPS.mapJobId 
 And L.EventID  = LPPS.EventID 
 And L.PeriodID = LPPS.PeriodID 
 And L.mapErrorCode Is Null 
 Left Outer Join DataIOFMLRefProtectionStatusReason PSR 
 On PSR.mapJobID = LPPS.mapJobId 
 And PSR.ID = LPPS.ProtectionStatusReasonID 
Where LPPS.mapJobID = @intJobID 
 
Select Distinct 
 LV.EventID, 
 LV.PeriodID, 
 TLS.LeaveStatus as status, 
   Stuff(( Select ( ',' + TSRL.Description) 
   from #TmpStatusReasonList_P1 TSRL 
   --From @StatusReasonList SRL 
   Where TSRL.EventID= LV.EventID 
    And TSRL.PeriodId= LV.PeriodID 
    And TSRL.Status = TLS.LeaveStatus 
   Order By TSRL.Description 
   For XML Path ('')) ,1,1,'') as Description 
 
Into #TmpStatusReasonList 
From DataIOFMLEvent Ev 
 Inner join DataIOFMLLeave       Lv 
    On LV.mapJobID = Ev.mapJobID 
    And LV.EventID = Ev.EventID 
 
    Inner Join #TmpLeaveStatus       TLS 
 On  TLS.EventId = Lv.EventId 
 And TLS.PeriodId = Lv.PeriodId 
 
Where Ev.mapJobId =  @intJobID 
 
Drop Table #TmpStatusReasonList_P1 
 
CREATE INDEX TSRIndex ON #TmpStatusReasonList(EventId, PeriodId) 
 
--------------------------------------------------------------------------------------------------------------------------- 
SET @varLogMsg = 'Completed: Create Status Reason Lookup Table ' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--------------------------------------------------------------------------------------------------------------------------- 
 
/*************************************************** 
Create Protections Lookup Table 
***************************************************/ 
 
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
 LPT.ShortDescription  AS Description 
Into #TmpProtectionsList_P1 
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
 
Select Distinct 
 LV.EventID, 
 LV.PeriodID, 
 TPL1.LeaveStatus, 
 
 Stuff(( Select ( ',' + TPL.Description) 
 From #TmpProtectionsList_P1 TPL 
   --From @ProtectionsList PL 
    Where TPL.EventID= LV.EventID 
    And TPL.PeriodId= LV.PeriodID 
    And TPL.LeaveStatus = TLS.LeaveStatus 
    Order By TPL.Description 
 For XML Path ('')) ,1,1,'') AS Description                     --(22) Protections 
 
Into #TmpProtectionsList 
From DataIOFMLEvent Ev 
 Inner join DataIOFMLLeave       Lv 
    On LV.mapJobID = Ev.mapJobID 
    And LV.EventID = Ev.EventID 
        Inner Join #TmpLeaveStatus      TLS 
 On  TLS.EventId = Lv.EventId 
 And TLS.PeriodId = Lv.PeriodId 
 
    Left Outer Join #TmpProtectionsList_P1     TPL1 
 On  TPL1.EventId = Lv.EventId 
 And TPL1.PeriodId = Lv.PeriodId 
 And TPL1.LeaveStatus = TLS.LeaveStatus 
 
Where Ev.mapJobId =  @intJobID 
 
Drop Table #TmpProtectionsList_P1 
 
CREATE INDEX TPLIndex ON #TmpProtectionsList (EventId, PeriodId) 
 
--------------------------------------------------------------------------------------------------------------------------- 
SET @varLogMsg = 'Completed: Create Protections Lookup Table' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--------------------------------------------------------------------------------------------------------------------------- 
 
/****************************************************************** 
  Add the Header Record 
*******************************************************************/ 
 
INSERT INTO DataIOGenericFMLA 
 ( 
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
 Field2 
 ) 
 
SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 @intSystemID, 
 @intClientID, 
 'H', 
 'H', 
 'H', 
 'H', 
 'H', 
 REPLACE(CONVERT(varchar(10), GetDate(), 110),'-','') 
--------------------------------------------------------------------------------------------------------------------------- 
Set @varLogMsg = 'Completed: INSERT Header Record Mapping' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--------------------------------------------------------------------------------------------------------------------------- 
 
/****************************************************************** 
  Add the FML Records 
*******************************************************************/ 
 
INSERT INTO DataIOGenericFMLA 
 ( 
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
 [field20] , 
 [Field21], 
 [Field22], 
 [Field23] 
) 
 
 Select Distinct 
 
      @intJobID,                                                            -- mapJobID 
      @intJobRunLogID,                                                      -- mapJobRunLogID 
      0,                                                                    -- mapDirectionFlag 
      @intSystemID,                                                         -- mapSystemID 
      @intClientID,                                                         -- mapClientID 
      'DT',                                                                 -- mapRecordType 
      Lv.EventID,                                                           -- KeyField1 
      Lv.PeriodId,                                                          -- KeyField2 
 
    IsNull (CONVERT(VARCHAR(10),LVEIMI.BeginDate,101) + ',' 
   +  STUFF(SUBSTRING(CONVERT(VARCHAR,LVEIMI.BeginDate,9),13,14),9,4,' ') + '_' 
   +  STUFF(SUBSTRING(CONVERT(VARCHAR,LVEIMI.EndDate,9),13,14),9,4,' ') + ';' 
   + Convert (VarChar,LVEIMI.HoursAbsentQuantity),Convert(VarChar,LV.BeginDate,112)), 
             -- KeyField3 
 
 'D',                  --( 1) Record Type 
 convert(Varchar,GETDATE(),101),           --( 2) Date of Report 
 convert(Varchar,LV.EventID) + '-' + convert(Varchar,LV.PeriodID),   --( 3) LEAVE Number 
 
--*********************************************************************************************** 
 TRL.ReportReason,               --( 4) Report Reason 
--*********************************************************************************************** 
 
 Emp.LastName,                --( 5) Last Name 
 Emp.FirstName,                --( 6) First Name 
 Emp.TaxPayerID,               --( 7) SSN 
 IsNull (Elig.EmployeeID,Emp.EmployeeId),         --( 8) EEID 
 RG.LongName,                --( 9) Report Group 
 convert(Varchar,convert(datetime,Ev.RequestDate),101),      --(10) Leave Requested Date 
 
--*********************************************************************************************** 
RL.ShortDescription,              --(11) Reason 
--*********************************************************************************************** 
 
 Case 
  when LV.PeriodTypeCode = 'Int'  then 'Intermittent' 
  when LV.PeriodTypeCode = 'Red'  then 'Reduced' 
  when LV.PeriodTypeCode = 'Full' then 'Full' 
 Else LV.PeriodTypeCode 
 End,                  --(12) Type 
 
 case when LV.PeriodTypeCode = 'red' 
 then  LV.HoursPerWeekScheduledOffQuantity 
 Else '0' 
 End ,                  --(13) Reduced Schedule Hours 
 
 RLC.LongDescription,              --(14) Classification 
 
 convert(Varchar,convert(datetime,LV.BeginDate),101),      --(15) Start Date 
 
 case 
 when convert(Varchar,convert(datetime,LV.EndDate),101) = '12/31/3000' then 
  (null) 
 else 
  convert(Varchar,convert(datetime,LV.EndDate),101) 
 End,                  --(16) End Date 
 
 convert(Varchar,convert(datetime,Ev.RTWDate),101),       --(17) Return to Work Date 
 
 Case 
 when Ev.RTWDateTypeCode = 'P' Then 'Projected' 
 when Ev.RTWDateTypeCode = 'V' Then 'Verified' 
 when Ev.RTWDateTypeCode = 'C' Then 'Confirmed' 
 Else Ev.RTWDateTypeCode 
 End,                  --(18) Return to Work Status 
 
 
 case 
 when Ev.OpenLeaveIndicatorCode = 'O' then 'OP' 
 when Ev.OpenLeaveIndicatorCode = 'C' then 'CL' 
 else Ev.OpenLeaveIndicatorCode 
 End,                  -- (19) Leave Event Status 
 
--*********************************************************************************************** 
 TLS.LeaveStatus,              --(20) Status 
--*********************************************************************************************** 
 TSRL.Description,              --(21) Status Reason 
--*********************************************************************************************** 
 TPL.Description,              --(22) Protections 
--*********************************************************************************************** 
 
Convert (VarChar (10),LVEIMI.BeginDate,101) + ',' 
 + Stuff(SubString(Convert(VarChar,LVEIMI.BeginDate,9),13,14),9,4,' ') + '_' 
 + Stuff(SubString(Convert(VarChar,LVEIMI.EndDate,9),13,14),9,4,' ') + ';' 
 + Convert (VarChar,LVEIMI.HoursAbsentQuantity)        --(23) Intermittent Hours 
--*********************************************************************************************** 
 
From DataIOFMLEvent         Ev 
 
Inner join DataIOFMLLeave       Lv 
      On LV.mapJobID = Ev.mapJobID 
      And LV.EventID = Ev.EventID 
 
LEFT JOIN DataIOFMLLeaveIntermittentAbsence   LVEIMI 
   ON LVEIMI.EventID    = LV.EventID 
   AND LVEIMI.PeriodID  = LV.PeriodID 
   AND LVEIMI.mapJobID = @intJobID 
   AND LVEIMI.BeginDate >= DATEADD(DAY,-365,GETDATE()) 
 
--************************************* 
-- Needs to be updated 
-- Inner join DataIOFMLActionHistory AH 
--   On AH.mapJobID = Ev.mapJobID 
--      And AH.EventID = Ev.EventID 
--   And AH.PeriodID = Lv.PeriodID 
--************************************* 
Inner Join DataIOFMLEmployee      Emp 
    On Ev.mapJobID = Emp.mapJobID 
 And Ev.EmployeePartyID = Emp.PartyId 
 
Inner Join DataIOFMLRefLeaveClassification RLC 
   On  RLC.mapJobID = Emp.mapJobID 
   and RLC.ClassificationID = LV.ClassificationID 
Inner Join DataIOFMLRefReasonForLeave    RL 
   On  RL.mapJobID = Ev.mapJobID 
   and RL.Id = Ev.ReasonForLeaveId 
 
Left Outer Join #TmpLeaveStatus       TLS 
 On  TLS.EventId = Lv.EventId 
 And TLS.PeriodId = Lv.PeriodId 
 
Left Outer Join #TmpReportReasonList      TRL 
    On  TRL.EventID= LV.EventID 
    And TRL.PeriodId= LV.PeriodID 
 
Left Outer Join #TmpStatusReasonList      TSRL 
    On TSRL.EventID= LV.EventID 
    And TSRL.PeriodId= LV.PeriodID 
    And TSRL.Status = TLS.LeaveStatus 
 
Left Outer Join #TmpProtectionsList  TPL 
 On  TPL.EventId = Lv.EventId 
 And TPL.PeriodId = Lv.PeriodId 
 And TPL.LeaveStatus = TLS.LeaveStatus 
 
Inner Join DataIOFMLPolicyHolderReportGroup   RG 
    On  RG.mapJobID = Emp.mapJobID 
    And RG.ReportGroupID = Emp.ReportGroupID 
 
Left Outer Join DataIOTCSDemo      ELIG 
 On  Ev.mapJobID = ELIG.mapJobID 
 And Emp.TaxPayerID = ELIG.EmployeeTaxPayerId 
 
 
Where Ev.mapJobId =  @intJobID 
 
Drop Table #TmpReportReasonList 
Drop Table #TmpLeaveStatus 
Drop Table #TmpStatusReasonList 
Drop Table #TmpProtectionsList 
--------------------------------------------------------------------------------------------------------------------------- 
SET @varLogMsg = 'Completed: INSERT FMLA record Mapping, Rowcount: ' + Cast(@@ROWCOUNT As VarChar) 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
--------------------------------------------------------------------------------------------------------------------------- 
 
/****************************************************************** 
  Trailer Record Mapping 
*******************************************************************/ 
 
SELECT @nDetailRecordCount = Count (*) 
FROM DataIOGenericFMLA 
WHERE mapJobID = @intJobID 
 AND mapErrorCode IS NULL 
 AND mapRecordType='D' 
 And Convert (VarChar,Cast (Field8 As DateTime),112) >= 20110101 
 
INSERT INTO DataIOGenericFMLA 
 ( 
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
 Field2                                                           ) 
 
SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 '0', 
 @intSystemID, 
 @intClientID, 
 'T', 
 'T', 
 'T', 
 'T', 
 'T', 
 REPLACE(STR(@nDetailRecordCount,8), ' ','0') 
 
--------------------------------------------------------------------------------------------------------------------------- 
Set @varLogMsg = 'Completed: INSERT Trailer Record Mapping' 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--------------------------------------------------------------------------------------------------------------------------- 
 
--------------------------------------------------------------------------------------------------------------------------- 
SET @varLogMsg = 'End: sp_TCS_JobLogic_Maine_FMLA_Payroll_Test - ' + Cast(Convert(VarChar(25),GetDate(),120) As VarChar) 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
--------------------------------------------------------------------------------------------------------------------------- 
 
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
End

go
dba.stagetodbo
go
