Create Procedure stage.sp_TCS_JobLogic_OSU_Claims_Payments 
 ( 
  @intClientID as int, 
  @intJobID  as int, 
  @intSystemID as int, 
  @intJobRunLogID as int, 
  @intTestMode as int, 
  @intAuditMode as int, 
  @intTrackChanges as int 
 ) 
 
As Begin 
 Set NoCount On 
 
/****************************************************************** 
Purpose : This Proc will run logic for OSU claims & payments files 
 
Inputs : ClientID 
    JobID 
    TestMode 
    AuditMode 
    TrackChanges 
 
Returns :  None 
 
Authors : Sean Macklin 28-March-2011 
 
History: 
		 G FINN 08/21/2012
		   -Modified to only inlude latest ClaimantInfo and ClaimStatus records
		 
		 Jeremy Gannaway 08/22/2013
		   -Added Total Deductions Mappings (Field43 & Field19)
Notes: 
 
*******************************************************************/ 
 
 Declare @intError  int 
 Declare @varMessage  varchar(255) 
 Declare @varSPName  varchar(50) 
 Declare @varStoredProc varchar(200) 
 Declare @varLogMsg  varchar(500) 
 Declare @vcRegValue  varchar(255) 
 Declare @runDate  datetime 
 Declare @dtPayStart  datetime 
 Declare @dtPayEnd  datetime 
 Declare @historicFile bit 
 Declare @intPayFrequency int 
 Declare @intArchiveLoadLogID int 
 Declare @LastRunDate DateTime 
 
/* 
 Declare @intClientID int 
 Declare @intJobID  int 
 Declare @intJobRunLogID int 
 Declare @intTestMode int 
 Declare @intAuditMode int 
 Declare @intTrackChanges int 
 Declare @intSystemID int 
 
 Set @intClientID = 20011 
 Set @intJobID  = 1516 
 Set @intJobRunLogID = -1 
 Set @intTestMode  = 1 
 Set @intAuditMode = 0 
 Set @intTrackChanges = 0 
 Set @intSystemID = 3 
 
 Exec sp_TCS_JobLogic_OSU_Claims_Payments 
   @intClientID  , 
   @intJobID   , 
   @intSystemID , 
   @intJobRunLogID , 
   @intTestMode  , 
   @intAuditMode  , 
   @intTrackChanges 
*/ 
 
 Set @varStoredProc = 'sp_TCS_JobLogic_OSU_Claims_Payments' 
 
/****************************************************************** 
 Get JobRunLogID 
 *******************************************************************/ 
 
 Set @varLogMsg = 'Get ArchiveLoadLogId' 
 
 Exec sp_mapGetDBRegValue @intClientID, 
    @intJobID, 
    'RestoreArchiveFromLoadLogID', 
    @vcRegValue OUTPUT 
 
 Set @intArchiveLoadLogID = @vcRegValue 
 Set @vcRegValue = Null 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intArchiveLoadLogID As Varchar) 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ERRORHANDLER 
 End 
 
/****************************************************************** 
 Set Run Date 
*******************************************************************/ 
 Set @varLogMsg = 'Set Run Date' 
 
 Exec sp_mapGetDBRegValue @intClientID, 
  @intJobID, 
  'JobRunDate', 
  @vcRegValue Output 
 
 If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0) 
 Begin 
  Set @runDate = GetDate() 
 End 
 Else 
 Begin 
  Set @runDate = Convert(datetime, @vcRegValue) 
 End 
 
 Set @vcRegValue = Null 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RunDate As Varchar) 
 
 Select 
  @dtPayStart = DateAdd (Month,-6,@runDate), 
  @dtPayEnd = @runDate 
 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
Set Last Run Date 
*******************************************************************/ 
 Set @varLogMsg = 'Set Last Run Date' 
 
 Select @LastRunDate = GetDate() - 1 
 
 Select @LastRunDate = IsNull (Cast (Left (KeyField1,8) As DateTime), GetDate() - 1) 
 From ArchiveDataIOGenericHistory D 
 Where D.mapJobId = @intJobID 
  And D.mapRecordType = 'CLMTR' 
  And D.mapJobRunLogID = @intArchiveLoadLogID 
 
 Set @vcRegValue = Null 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@LastRunDate As Varchar) 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 If @@ERROR != 0 
  Begin 
   Set @intError = 1 
   Goto ERRORHANDLER 
  End 
 
/****************************************************************** 
Get History Flag 
*******************************************************************/ 
 Set @varLogMsg = 'Get History Flag' 
 
 Exec sp_mapGetDBRegValue @intClientID, 
  @intJobID, 
  'HistoricFile', 
  @vcRegValue OUTPUT 
 
 If (@vcRegValue Is Null or IsNumeric(@vcRegValue) = 0) 
 Begin 
  Set @historicFile = 0 
 End 
 Else Begin 
  If(Convert(int, @vcRegValue) > 0) 
   Set @historicFile = 1 
  Else 
   Set @historicFile = 0 
 End 
 
 Set @vcRegValue = Null 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Claim Record Mapping 
*******************************************************************/ 
 
 Set @varLogMsg = 'Claim Record Mapping - 1' 
 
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
  Field15, 
  Field16, 
  Field17, 
  Field18, 
  Field19, 
  Field20, 
  Field21, 
  Field22, 
  Field23, 
  Field24, 
  Field25, 
  Field26, 
  Field27, 
  Field28, 
  Field29, 
  Field30, 
  Field31, 
  Field35, 
  Field36, 
  Field37, 
  Field38, 
  Field39, 
  Field40, 
  Field41, 
  Field42) 
 Select Distinct 
  @intJobID,       -- mapJobID 
  @intJobRunLogID,      -- mapJobRunLogID 
  0,        -- mapDirectionFlag 
  @intSystemID,      -- mapSystemID 
  @intClientID,      -- mapClientID 
  'CLM',       -- mapRecordType 
  Null,       -- mapActionCode 
  Null,       -- mapErrorCode 
  C.SubscriberID,      -- KeyField1 
  C.ClaimID,       -- KeyField2 
  IA.DivisionID,      -- KeyField3 
  Left (ME.NameFirst + Space(55),25) + ME.NameLast,  -- Claimant Name 
  Replace(ME.SSN,'-',''),     -- SSN 
  IA.PolicyID,      -- Policy Number 
  IA.DivisionID,      -- Division 
  Left(ME.Zip, 5),      -- Zip 
  Case 
   When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1) 
   Else Replace(STR(C.SourceSystemClaimID, 9), ' ','0') 
  End,       -- Claim Number 
  Case 
   When C.AdminAreaCode = 'SIL' Then 'SILTD' 
   When C.AdminAreaCode = 'SIS' Then 'SISTD' 
   Else C.AdminAreaCode 
  End,       -- Type of Benefit 
  Null,       -- Claim Value 
  ME.GenderCode,      -- Gender 
  Convert(VARCHAR(10), ME.BirthDate, 101),   -- Date of Birth 
  Convert(VARCHAR(10), CI.EmployeeHireDate, 101),  -- Date of Hire 
  Null,       -- Customer Care Specialist 
  Convert(VARCHAR(10), CLI.DisabilityBeginDate, 101),  -- Disability Date 
  Convert(VARCHAR(10), CLI.LastWorkDate, 101),  -- Date Last Worked 
  Convert(VARCHAR(10), C.ClaimReceiveDate, 101),  -- Claim Received Date 
  Null,       -- Last Payment Date 
  M.OCICurrentStatus,      -- Current Status 
  Null,       -- Current Status Date 
  M.OCIStatusReason,      -- Status Reason 
  Null,       -- Division - Name 
  '',--CLI.PrimaryDiagnosisCode,     -- ICD9 Code 
  Null,       -- Commence Date 
  Convert(VARCHAR(10), CLI.DisabilityCertIfyEndDate, 101), -- Approved-thru Date 
  Convert(VARCHAR(10), CLI.ClaimResolutionExpectedDate, 101), -- Estimated Return to Work Date 
  CLI.OccupationRelatedCode,     -- Work Related 
  CLI.WorkLevelCode,      -- Work Type 
  Convert(VARCHAR(10), CLI.FullTimeRTWDate, 101),  -- Date returned to work full duty 
  Convert(VARCHAR(10), CLI.PartTimeRTWDate, 101),  -- Date returned to work modIfied duty 
  ME.State,       -- State of Residence 
  Null,       -- Total OffSets 
  Null,       -- SS OffSets 
  'UNM',       -- Source 
  Null,       -- Total Amount Paid 
  ME.Address1,      -- Street Address 1 
  ME.Address2,      -- Street Address 2 
  ME.City,       -- City 
  Left (ME.Zip,5),      -- Zip 
  EO.Organization, 
  Convert(VARCHAR(10), MDD.MaxDurationDate, 101) -- Plan Duration 
 From DataIOClaim C 
 Inner Join DataIOIndividualAgreement IA 
  On C.SubscriberID = IA.SubscriberID 
  And C.ClaimID = IA.ClaimID 
  And C.mapJobID = IA.mapJobID 
 Inner Join DataIOMember ME 
  On C.SubscriberID = ME.SubscriberID 
  And C.mapJobID = ME.mapJobID 
 Inner Join DataIOInsuredClaimInfo CI 
  On C.SubscriberID = CI.SubscriberID 
  And C.ClaimID = CI.ClaimID 
  And C.mapJobID = CI.mapJobID 
 Inner Join DataIOClaimantInfo CLI 
  On C.SubscriberID = CLI.SubscriberID 
  And C.ClaimID = CLI.ClaimID 
  And C.mapJobID = CLI.mapJobID 
  And CLI.BeginRowDate = (SELECT MAX(BeginRowDate) FROM DataIOClaimantInfo WHERE ClaimID=CLI.ClaimID AND mapJobID = CLI.mapJobID) 
 Inner Join DataIOClaimStatus CS 
  On C.SubscriberID = CS.SubscriberID 
  And C.ClaimID = CS.ClaimID 
  And C.mapJobID = CS.mapJobID 
  And CS.BeginRowDate = (SELECT MAX(BeginRowDate) FROM DataIOClaimStatus WHERE ClaimID=CS.ClaimID AND mapJobID = CS.mapJobID) 
 Inner Join carOCIBASClaimStatusMapping M 
  On M.BASEventCode = CS.ClaimStatusEventCode 
  And M.BASTypeCode = CS.ClaimStatusTypeCode 
  And M.BASReasonCode = CS.ClaimStatusReasonCode 
 Left Outer Join ( Select ClaimId, IsNull (UserMaximumDurationDate, PlanMaximumDurationDate) As MaxDurationDate From DataIOLTDClaimCoverage Where mapJobID = @intJobID 
      Union All 
      Select ClaimId, IsNull (UserMaximumDurationDate, PlanMaximumDurationDate) From DataIOSTDClaimCoverage Where mapJobID = @intJobID ) MDD 
  On MDD.ClaimID = C.ClaimId 
 Left Outer Join carOSUEmployeeOrganization EO 
  On EO.SSN = Replace(ME.SSN,'-','') 
  And EO.RowBeginDate <= @rundate 
  And EO.RowEndDate >= @rundate 
 Where C.mapJobID = @intJobID 
 --   And (  M.OCICurrentStatus <> 'Closed' 
 --    or CS.ClaimStatusEffectiveDate > = @rundate - 6) 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Claim Record Mapping - 2 - Total OffSets 
*******************************************************************/ 
 Set @varLogMsg = 'Claim Record Mapping - 2 - Total OffSets' 
 
 Select 
  CPD.ClaimID, 
  Sum(Case When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CPD.ComponentAmount * -1 Else CPD.ComponentAmount End) as Total 
 Into #TmpData1 
 From DataIOGeneric D 
 Inner Join DataIOClaimPaymentDetail CPD 
  On D.KeyField1 = CPD.SubscriberID 
  And D.KeyField2 = CPD.ClaimID 
  And D.mapJobID = CPD.mapJobID 
 Inner Join basComponentRefTable CRef 
  On CPD.ComponentCode = CRef.ComponentCode 
  And D.mapJobID = CRef.mapJobID 
 Inner Join DataIOClaimPaymentStatus CPS 
  On CPD.ClaimID = CPS.ClaimID 
  And CPD.ClaimPaymentID = CPS.ClaimPaymentID 
  And CPD.SubscriberID = CPS.SubscriberID 
  And CPD.mapJobID = CPS.mapJobID 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
  And CRef.ComponentCategoryCode = 'OFF' 
  And CPD.ComponentCode Not In ('ERPSS','ERFSS','PSS','FSS','SSR') 
  And CPS.ClaimPaymentStatusCode In ('PAID','FCOM','RCOM','SCOM') 
  And CPS.BatchCycleDate Is Not Null 
 Group BY CPD.ClaimID 
 
 Update D 
  Set Field30 = Convert(varchar, ISNull(t.Total, 0)) 
 From DataIOGeneric D 
 Inner Join #TmpData1 t 
  On D.KeyField2 = t.ClaimID 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
 
 Drop Table #TmpData1 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Claim Record Mapping - 3 - SS OffSets 
*******************************************************************/ 
 Set @varLogMsg = 'Claim Record Mapping - 3 - SS OffSets' 
 
 Select 
  CPD.ClaimID, 
  Sum(Case When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CPD.ComponentAmount * -1 Else CPD.ComponentAmount End) as Total 
 Into #TmpData2 
 From DataIOGeneric D 
 Inner Join DataIOClaimPaymentDetail CPD 
  On D.KeyField1 = CPD.SubscriberID 
  And D.KeyField2 = CPD.ClaimID 
  And D.mapJobID = CPD.mapJobID 
 Inner Join DataIOClaimPaymentStatus CPS 
  On CPD.ClaimID = CPS.ClaimID 
  And CPD.ClaimPaymentID = CPS.ClaimPaymentID 
  And CPD.SubscriberID = CPS.SubscriberID 
  And CPD.mapJobID = CPS.mapJobID 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
  And CPD.ComponentCode In ('ERPSS','ERFSS','PSS','FSS','SSR') 
  And CPS.ClaimPaymentStatusCode In ('PAID','FCOM','RCOM','SCOM') 
 Group BY CPD.ClaimID 
 
 Update D 
  Set Field31 = Convert(varchar, ISNull(t.Total,0)) 
 From DataIOGeneric D 
 Inner Join #TmpData2 t 
  On D.KeyField2 = t.ClaimID 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
 
 Drop Table #TmpData2 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Claim Record Mapping - 4 - Claim Value 
*******************************************************************/ 
 Set @varLogMsg = 'Claim Record Mapping - 4B - Create temp table to get latest ClaimPaymentStatusCode' 
 
 --Create temp table to get latest ClaimPaymentStatusCode 
 Select ClaimID, 
  ClaimPaymentID, 
  Max(PaymentStatusRecordCreateTimestamp) As MaxDate, 
  Cast (NULL As nchar(8)) As ClaimPaymentStatusCode 
 Into #TmpClms 
 From DataIOClaimPaymentStatus 
 Where mapJobID = @intJobID 
 Group By 
  ClaimID, 
  ClaimPaymentID 
 
 Update #TmpClms 
 Set ClaimPaymentStatusCode = CPS.ClaimPaymentStatusCode 
 From DataIOClaimPaymentStatus CPS 
 Inner Join #TmpClms t 
  On CPS.ClaimID = t.ClaimID 
  And CPS.ClaimPaymentID = t.ClaimPaymentID 
  And CPS.PaymentStatusRecordCreateTimestamp = t.MaxDate 
 Where CPS.mapJobID = @intJobID 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Create Nonclustered Index Idx_1 ON #TmpClms (ClaimPaymentStatusCode) INCLUDE (ClaimID,ClaimPaymentID) 
 Create Nonclustered Index Idx_2 ON #TmpClms (ClaimID, ClaimPaymentID, ClaimPaymentStatusCode) 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Set @varLogMsg = 'Claim Record Mapping - 4B - Get a total of COM payments ' 
 
 --Get a total of COM payments 
 Select CPD.ClaimID, 
  CPD.ClaimPaymentID, 
  Sum (IsNull (CPD.ComponentAmount, 0)) As Total 
 Into #TmpClmPyms 
 From DataIOGeneric D 
 Inner Join DataIOClaimPaymentDetail CPD 
  On D.KeyField1 = CPD.SubscriberID 
  And D.KeyField2 = CPD.ClaimID 
  And D.mapJobID = CPD.mapJobID 
 Inner Join #TmpClms t 
  On CPD.ClaimID = t.ClaimID 
  And CPD.ClaimPaymentID = t.ClaimPaymentID 
 Inner Join basComponentRefTable CRef 
  On CPD.ComponentCode = CRef.ComponentCode 
  And D.mapJobID = CRef.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
  And CRef.ComponentCategoryCode IN ('BEN','ADD') 
  And t.ClaimPaymentStatusCode IN ('SCOM','FCOM') 
 Group By 
  CPD.ClaimID, 
  CPD.ClaimPaymentID 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Set @varLogMsg = 'Claim Record Mapping - 4C - subtract OVPRs ' 
 
 --subtract OVPRs that correspond to the SCOM/FCOMs above (OVPRs are subtracted later, so this prevents doing it twice) 
 Select CPD.ClaimID, 
  CPD.ClaimPaymentID, 
  Sum(Abs(IsNull(CPD.ComponentAmount, 0))) As Total 
 Into #tmpOVPR 
 From #TmpClmPyms p 
 Inner Join DataIOClaimPaymentDetail CPD 
  On p.ClaimID = CPD.ClaimID 
  And p.ClaimPaymentID = CPD.ClaimPaymentID 
 Where CPD.mapJobID = @intJobID 
  And CPD.ComponentCode IN ('OVPR') 
 Group By 
  CPD.ClaimID, 
  CPD.ClaimPaymentID 
 
 Select p.ClaimID, 
  Sum(p.Total) - Sum(IsNull(OVPR.Total, 0)) As Total 
 Into #TmpClmPyms2 
 From #TmpClmPyms p 
 Left Join #tmpOVPR OVPR 
  On p.ClaimID = OVPR.ClaimID 
  And p.ClaimPaymentID = OVPR.ClaimPaymentID 
 Group By p.ClaimID 
 
 Drop Table #TmpClmPyms 
 Drop Table #tmpOVPR 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Set @varLogMsg = 'Claim Record Mapping - 4D - get gross benefit' 
 
 --get gross benefit 
 Select CPD.ClaimID, 
  Sum(IsNull(CPD.ComponentAmount, 0)) As Total 
 Into #TmpData3 
 From DataIOGeneric D 
 Inner Join DataIOClaimPaymentDetail CPD 
  On D.KeyField1 = CPD.SubscriberID 
  And D.KeyField2 = CPD.ClaimID 
  And D.mapJobID = CPD.mapJobID 
 Inner Join #TmpClms t 
  On CPD.ClaimID = t.ClaimID 
  And CPD.ClaimPaymentID = t.ClaimPaymentID 
 Inner Join basComponentRefTable CRef 
  On CPD.ComponentCode = CRef.ComponentCode 
  And D.mapJobID = CRef.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
  And CRef.ComponentCategoryCode IN ('BEN','ADD') 
  And t.ClaimPaymentStatusCode NOT IN ('RCOM') 
 Group By CPD.ClaimID 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Set @varLogMsg = 'Claim Record Mapping - 4E - get offSets' 
 
 --get offSets 
 Select CPD.ClaimID, 
  Sum(IsNull(CPD.ComponentAmount, 0)) As Total 
 Into #TmpData4 
 From DataIOGeneric D 
 Inner Join DataIOClaimPaymentDetail CPD 
  On D.KeyField1 = CPD.SubscriberID 
  And D.KeyField2 = CPD.ClaimID 
  And D.mapJobID = CPD.mapJobID 
 Inner Join #TmpClms t 
  On CPD.ClaimID = t.ClaimID 
  And CPD.ClaimPaymentID = t.ClaimPaymentID 
 Inner Join basComponentRefTable CRef 
  On CPD.ComponentCode = CRef.ComponentCode 
  And D.mapJobID = CRef.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
  And (CRef.ComponentCategoryCode = 'OFF' Or CRef.ComponentCode = 'OVPR') 
  And t.ClaimPaymentStatusCode NOT IN ('RCOM') 
 Group By CPD.ClaimID 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Set @varLogMsg = 'Claim Record Mapping - 4F - compute Claim Value' 
/* 
 --compute Claim Value 
 Update D 
  Set D.Field8 = CONVERT (VarChar, IsNull(t3.Total, 0) + IsNull(t4.Total, 0) - IsNull(p.Total, 0)) 
 From DataIOGeneric D 
 Left Join #TmpData3 t3 
  On D.KeyField2 = t3.ClaimID 
 Left Join #TmpData4 t4 
  On D.KeyField2 = t4.ClaimID 
 Left Join #TmpClmPyms2 p 
  On D.KeyField2 = p.ClaimID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
*/ 
 Select 
  CPD.ClaimID, 
  Sum (Case When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CPD.ComponentAmount * -1 Else CPD.ComponentAmount End) as Total 
 Into #TmpSumTotal 
 From DataIOGeneric D 
 Inner Join DataIOClaimPaymentDetail CPD 
  On D.KeyField2 = CPD.ClaimID 
  And D.mapJobID = CPD.mapJobID 
 Inner Join DataIOClaimPaymentStatus CPS 
  On D.KeyField2 = CPS.ClaimID 
  And CPD.ClaimPaymentID  = CPS.ClaimPaymentID 
  And D.mapJobID = CPS.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
  And CPD.ComponentCode In ('BB','PBB','RBB','MIN','MISCAD') 
  And CPS.ClaimPaymentStatusCode In ('PAID','FCOM','RCOM','SCOM') 
 Group By CPD.ClaimID 
 
 Update D 
  Set D.Field8 = CONVERT (VarChar, IsNull(t3.Total, 0)) 
 From DataIOGeneric D 
 Left Join #TmpSumTotal t3 
  On D.KeyField2 = t3.ClaimID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Drop Table #TmpData3 
 Drop Table #TmpData4 
 Drop Table #TmpClmPyms2 
 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
/****************************************************************** 
 Claim Record Mapping - 5 - OffSets 
*******************************************************************/ 
 
 Set @varLogMsg = 'Claim Record Mapping - 5 - Offsets' 
 
 Select 
  CPD.ClaimID, 
  Sum (Case 
   When CPD.ComponentCode = 'PERS' And D.Field7 In ('LTD', 'SILTD') Then Case When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CPD.ComponentAmount * -1 Else CPD.ComponentAmount End 
   Else 0 
  End) As PERSOffSet, 
  Sum (Case 
   When CPD.ComponentCode = 'STRS' And D.Field7 In ('LTD', 'SILTD') Then Case When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CPD.ComponentAmount * -1 Else CPD.ComponentAmount End 
   Else 0 
  End) As STRSOffSet, 
  Sum (Case 
   When CPD.ComponentCode In ('WCP','WCT') Then Case When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CPD.ComponentAmount * -1 Else CPD.ComponentAmount End 
   Else 0 
  End) As WCOffSet 
  Into #TmpData6 
 From DataIOGeneric D 
 Inner Join DataIOClaimPaymentDetail CPD 
  On D.KeyField1 = CPD.SubscriberID 
  And D.KeyField2 = CPD.ClaimID 
  And D.mapJobID = CPD.mapJobID 
 Inner Join basComponentRefTable CRef 
  On CPD.ComponentCode = CRef.ComponentCode 
  And D.mapJobID = CRef.mapJobID 
 Inner Join DataIOClaimPaymentStatus CPS 
  On CPD.ClaimID = CPS.ClaimID 
  And CPD.ClaimPaymentID = CPS.ClaimPaymentID 
  And CPD.SubscriberID = CPS.SubscriberID 
  And CPD.mapJobID = CPS.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
  And CPD.ComponentCode In ('PERS','STRS','WCP','WCT') 
  And CPS.ClaimPaymentStatusCode In ('PAID','FCOM','RCOM','SCOM') 
 Group By CPD.ClaimID 
 
 Update D 
  Set Field32 = Convert (VarChar, IsNull (t.PERSOffSet, 0)), 
   Field33 = Convert (VarChar, IsNull (t.STRSOffSet, 0)), 
   Field34 = Convert (VarChar, IsNull (t.WCOffSet, 0)) 
 From DataIOGeneric D 
 Inner Join #TmpData6 t On D.KeyField2 = t.ClaimID 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Drop Table #TmpData6 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Claim Record Mapping - 6 - Last Payment Date 
*******************************************************************/ 
 Set @varLogMsg = 'Claim Record Mapping - 6 - Last Payment Date' 
 
 Update D 
  Set Field16 = Convert(VARCHAR(10), mCP.maxTime, 101) 
 From DataIOGeneric D 
 Inner Join (Select ClaimID, Max(ClaimPaymentRecordCreateTimestamp) as maxTime 
   From DataIOClaimPayment 
   Where mapJobID = @intJobID 
   Group By ClaimID) as mCP 
  On mCP.ClaimID = D.KeyField2 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Claim Record Mapping - 7 - Customer Care Specialist 
*******************************************************************/ 
 
 Set @varLogMsg = 'Claim Record Mapping - 7 - Customer Care Specialist' 
 
 Update D 
  Set Field12 = RTrim(ME.NameLast) + ', ' + RTrim(ME.NameFirst) 
 From DataIOGeneric D 
 Inner Join DataIOClaim C 
  On D.KeyField2 = C.ClaimID 
  And D.mapJobID = C.mapJobID 
 Inner Join DataIOMember ME 
  On C.UserID = ME.LoginUserName 
  And D.mapJobID = ME.mapJobID 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
  And ME.LoginUserName IS Not Null 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Claim Record Mapping - 8 - Division Name 
*******************************************************************/ 
 Set @varLogMsg = 'Claim Record Mapping - 8 - Division Name' 
 
 Update D 
  Set Field20 = RTrim(PD.FirstDivisionName) + ' ' + RTrim(PD.SecondDivisionName) 
 From DataIOGeneric D 
 Inner Join DataIOPolicyDivision PD 
  On D.Field3 = PD.PolicyID 
  And D.Field4 = PD.DivisionID 
  And D.mapJobID = PD.mapJobID 
 Where 
D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
  Claim Record Mapping - 9 - Commence Date 
 *******************************************************************/ 
 Set @varLogMsg = 'Claim Record Mapping - 9 - Commence Date' 
 
 Update D 
  Set Field22 = Convert(VarChar(10), DateAdd(d, 1, IsNull (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), 101) 
 From DataIOGeneric D 
 Inner Join DataIOSTDClaimCoverage STD 
  On D.KeyField2 = STD.ClaimID 
  And D.mapJobID = STD.mapJobID 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
  And D.Field22 IS Null 
 
 Update D 
  Set Field22 = Convert(VARCHAR(10), DateAdd(d, 1, IsNull (LTD.UserEliminationPeriodEndDate,LTD.PlanEliminationPeriodEndDate)), 101) 
 From DataIOGeneric D 
 Inner Join DataIOLTDClaimCoverage LTD 
  On D.KeyField2 = LTD.ClaimID 
  And D.mapJobID = LTD.mapJobID 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
  And D.Field22 IS Null 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Claim Record Mapping - 10 - Total Amount Paid 
*******************************************************************/ 
 Set @varLogMsg = 'Claim Record Mapping - 10 - Total Amount Paid' 
 
  --Get an initial total 
 Select 
  CP.ClaimID, 
  Sum(ISNull(CP.ClaimPaymentAmount, 0)) As Total 
 Into #TmpData5 
 From DataIOClaimPayment CP 
 Inner Join #TmpClms CPS 
  On CP.ClaimID = CPS.ClaimID 
  And CP.ClaimPaymentID = CPS.ClaimPaymentID 
 Where 
   CP.mapJobID = @intJobID 
  And IsNumeric(CP.ClaimPaymentAmount) = 1 
  And CPS.ClaimPaymentStatusCode Not In ('RCOM','SCOM')--('RCOM','FCOM','SCOM') 
 Group By CP.ClaimID 
 
 --Get total to subtract from initial total 
 Select 
  CP.ClaimID, 
  Sum(ABS(ISNull(CP.ClaimPaymentAmount, 0))) As Total 
 Into #TmpDataComs 
 From DataIOClaimPayment CP 
 Inner Join #TmpClms CPS 
  On CP.ClaimID = CPS.ClaimID 
  And CP.ClaimPaymentID = CPS.ClaimPaymentID 
 Where 
   CP.mapJobID = @intJobID 
  And IsNumeric(CP.ClaimPaymentAmount) = 1 
  And CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') --('SCOM','FCOM','RCOM') 
 Group BY CP.ClaimID 
 
 --Subtract payments 
 Update t5 
 Set Total = ISNull(t5.Total, 0) + ISNull(CP.Total, 0) 
 From #TmpData5 t5 
 Inner Join #TmpDataComs CP 
  On t5.ClaimID = CP.ClaimID 
/* 
 --Map Total Amount Paid to DataIOGeneric 
 Update D 
 Set Field36 = Convert(varchar, ISNull(t5.Total, 0)) 
 From DataIOGeneric D 
 Inner Join #TmpData5 t5 
  On D.KeyField2 = t5.ClaimID 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
*/ 
 Select Distinct 
  CP.ClaimId, 
  Sum (Case When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CP.ClaimPaymentAmount * -1 Else CP.ClaimPaymentAmount End) As Total 
 Into #TmpClmSum 
 From DataIOClaimPayment CP 
 Inner Join DataIOClaim C 
  On CP.ClaimID = C.ClaimID 
  And CP.SubscriberID = C.SubscriberID 
  And CP.mapJobID = C.mapJobID 
 Inner Join DataIOClaimPaymentStatus CPS 
  On CP.ClaimID = CPS.ClaimID 
  And CP.ClaimPaymentID = CPS.ClaimPaymentID 
  And CP.SubscriberID = CPS.SubscriberID 
  And CP.mapJobID = CPS.mapJobID 
 Inner Join DataIOMember ME 
  On CP.SubscriberID = ME.SubscriberID 
  And CP.mapJobID = ME.mapJobID 
 Inner Join DataIOClaimantInfo CLI 
  On CP.SubscriberID = CLI.SubscriberID 
  And CP.ClaimID = CLI.ClaimID 
  And CP.mapJobID = CLI.mapJobID 
 Inner Join DataIOClaimStatus CS 
  On CP.SubscriberID = CS.SubscriberID 
  And CP.ClaimID = CS.ClaimID 
  And CP.mapJobID = CS.mapJobID 
 Inner Join carOCIBASClaimStatusMapping M 
  On M.BASEventCode = CS.ClaimStatusEventCode 
  And M.BASTypeCode = CS.ClaimStatusTypeCode 
  And M.BASReasonCode = CS.ClaimStatusReasonCode 
 Where CP.mapJobID = @intJobID 
  And CPS.ClaimPaymentStatusCode In ('PAID','FCOM','RCOM','SCOM') 
 Group By CP.ClaimId 
 
 Update D 
 Set Field36 = Convert(varchar, ISNull(t5.Total, 0)) 
 From DataIOGeneric D 
 Inner Join #TmpClmSum t5 
  On D.KeyField2 = t5.ClaimID 
 Where 
   D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Drop Table #TmpData5 
 Drop Table #TmpDataComs 
 Drop Table #TmpClms 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Claim Record Mapping - 11 - Current Status Date 
*******************************************************************/ 
 Set @varLogMsg = 'Claim Record Mapping - 11 - Current Status Date' 
 
 Update D 
 Set Field18 = Convert(VARCHAR(10), C.ClaimStatusEffectiveDate, 101) 
 From DataIOGeneric D 
 Inner Join DataIOClaimStatus C 
  On D.KeyField2 = C.ClaimID 
  And D.mapJobID = C.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.Field18 IS Null 
  And D.mapRecordType = 'CLM' 
  And D.Field17 In ('Closed') 
 
 Update D 
  Set Field18 = Convert(VARCHAR(10), DateAdd(d, 1,IsNull (LTD.UserEliminationPeriodEndDate,LTD.PlanEliminationPeriodEndDate)), 101) 
 From DataIOGeneric D 
 Inner Join DataIOLTDClaimCoverage LTD 
  On D.KeyField2 = LTD.ClaimID 
  And D.mapJobID = LTD.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.Field18 IS Null 
  And D.mapRecordType = 'CLM' 
  And D.Field17 In ('Open') 
 
 Update D 
  Set Field18 = Convert(VARCHAR(10), DateAdd(d, 1, IsNull (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), 101) 
 From DataIOGeneric D 
 Inner Join DataIOSTDClaimCoverage STD 
  On D.KeyField2 = STD.ClaimID 
  And D.mapJobID = STD.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.Field18 IS Null 
  And D.mapRecordType = 'CLM' 
  And D.Field17 In ('Open') 
 
 --3/31 
 Update D 
  Set Field18 = Convert(VARCHAR(10), C.RowCreateDate, 101) 
 From DataIOGeneric D 
 Inner Join DataIOClaimStatus C 
  On D.KeyField2 = C.ClaimID 
  And D.mapJobID = C.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.Field18 IS Null 
  And D.mapRecordType = 'CLM' 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Claim Record Mapping - 11 - Total Deductions 
*******************************************************************/ 
 Set @varLogMsg = 'Claim Record Mapping - 12 - Total Deductions' 
 
 UPDATE D 
  SET Field43 = TotalDeductions 
 FROM DataIOGeneric D 
  INNER JOIN 
  ( 
   SELECT ClaimID, SUM(TotalDeductions) as TotalDeductions 
   FROM 
   ( 
    SELECT 
     CPD.ClaimID, 
     CPD.ClaimPaymentID, 
     CASE 
      WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN SUM(CPD.ComponentAmount) * -1 
      ELSE SUM(CPD.ComponentAmount) 
     END as TotalDeductions, 
     CPS.ClaimPaymentStatusCode 
    FROM DataIOClaimPaymentDetail CPD 
     INNER JOIN DataIOClaimPaymentStatus CPS 
      ON CPD.mapJobId = CPS.mapJobID 
      AND CPD.ClaimID = CPS.ClaimID 
      AND CPD.ClaimPaymentID = CPS.ClaimPaymentID 
     INNER JOIN basComponentRefTable ref 
      ON ref.mapJobID = CPD.mapJobID 
      AND ref.ComponentCode = CPD.ComponentCode 
    WHERE CPD.mapJobID = @intJobID 
     AND ComponentTypeCode = 'DST' 
    GROUP BY CPD.ClaimID, CPD.ClaimPaymentID, CPS.ClaimPaymentStatusCode 
   ) t 
   GROUP BY ClaimID 
  ) t2 
  ON D.KeyField2 = t2.ClaimID 
 WHERE D.mapJobID = @intJobID 
  AND D.mapRecordType = 'CLM' 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
/****************************************************************** 
 Payment Record Mapping 
*******************************************************************/ 
 Set @varLogMsg = 'Payment Record Mapping - 1' 
 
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
  Field15, 
  Field16, 
  Field17, 
  Field18, 
  Field20) 
 Select Distinct 
  @intJobID,      -- mapJobID 
  @intJobRunLogID,     -- mapJobRunLogID 
  0,       -- mapDirectionFlag 
  @intSystemID,      -- mapSystemID 
  @intClientID,      -- mapClientID 
  'PAY',       -- mapRecordType 
  Null,       -- mapActionCode 
  Null,       -- mapErrorCode 
 -- CP.SubscriberID,     -- KeyField1 
  IsNull(Convert(VarChar(10), CPS.BatchCycleDate, 101),''),  -- KeyField1 
  CP.ClaimID,      -- KeyField2 
  CP.ClaimPaymentID,     -- KeyField3 
  Case 
   When C.AdminAreaCode = 'SIL' Then 'SILTD' 
   When C.AdminAreaCode = 'SIS' Then 'SISTD' 
   Else C.AdminAreaCode 
  End,       -- Type of Benefit 
  M.OCICurrentStatus,     -- Current Status 
  Replace(ME.SSN,'-',''),     -- SSN 
  Convert (Varchar(10), ME.BirthDate, 101),  -- Date of Birth 
  ME.GenderCode,      -- GEnder 
  Null,       -- ICD9 Code 
  Case 
   When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1) 
   Else Replace(Str(C.SourceSystemClaimID, 9), ' ','0') 
  End,       -- Claim Number 
  Convert(VarChar(10), CPS.BatchCycleDate, 101),  -- Paid Date 
  Convert(VarChar(10), CP.PaymentPeriodBeginDate, 101), -- Pay From Date 
  Convert(VarChar(10), CP.PaymentPeriodEndDate, 101), -- Pay Through Date 
  Null,       -- Gross Benefit Amount 
  Case When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CP.ClaimPaymentAmount * -1 Else CP.ClaimPaymentAmount End,     -- Net Payment Amount 
  Null,       -- Other OffSets 
  Null,       -- SS OffSets 
  Null,       -- PERS OffSet 
  Null,       -- STRS OffSet 
  Null,       -- WC OffSet 
  'UNM',       -- Source 
   CPS.ClaimPaymentStatusCode 
 From DataIOClaimPayment CP 
 Inner Join DataIOClaim C 
  On CP.ClaimID = C.ClaimID 
  And CP.SubscriberID = C.SubscriberID 
  And CP.mapJobID = C.mapJobID 
 Inner Join DataIOClaimPaymentStatus CPS 
  On CP.ClaimID = CPS.ClaimID 
  And CP.ClaimPaymentID = CPS.ClaimPaymentID 
  And CP.SubscriberID = CPS.SubscriberID 
  And CP.mapJobID = CPS.mapJobID 
 Inner Join DataIOMember ME 
  On CP.SubscriberID = ME.SubscriberID 
  And CP.mapJobID = ME.mapJobID 
 Inner Join DataIOClaimantInfo CLI 
  On CP.SubscriberID = CLI.SubscriberID 
  And CP.ClaimID = CLI.ClaimID 
  And CP.mapJobID = CLI.mapJobID 
 Inner Join DataIOClaimStatus CS 
  On CP.SubscriberID = CS.SubscriberID 
  And CP.ClaimID = CS.ClaimID 
  And CP.mapJobID = CS.mapJobID 
 Inner Join carOCIBASClaimStatusMapping M 
  On M.BASEventCode = CS.ClaimStatusEventCode 
  And M.BASTypeCode = CS.ClaimStatusTypeCode 
  And M.BASReasonCode = CS.ClaimStatusReasonCode 
 Where CP.mapJobID = @intJobID 
  And CPS.ClaimPaymentStatusCode In ('PAID','FCOM','RCOM','SCOM') 
 -- And CPS.ClaimPaymentStatusCode = 'PAID' 
 -- And CPS.BatchCycleDate Between @dtPayStart And @dtPayEnd 
 -- And (  M.OCICurrentStatus <> 'Closed' 
 --     or CS.ClaimStatusEffectiveDate > = @rundate - 6) 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Payment Record Mapping - 2 - Gross Benefit Amount 
*******************************************************************/ 
 Set @varLogMsg = 'Payment Record Mapping - 2 - Gross Benefit Amount' 
 
 Select 
  CPD.ClaimID, 
  CPD.ClaimPaymentID, 
  Sum (Case When CPS.ClaimPaymentStatusCode In ('SCOM','RCOM') Then CPD.ComponentAmount * -1 Else CPD.ComponentAmount End) as Total, 
  D.Field20 
 Into #PayTmp2 
 From DataIOGeneric D 
 Inner Join DataIOClaimPaymentDetail CPD 
  On D.KeyField2 = CPD.ClaimID 
  And D.KeyField3 = CPD.ClaimPaymentID 
  And D.mapJobID = CPD.mapJobID 
 Inner Join DataIOClaimPaymentStatus CPS 
  On D.KeyField2 = CPS.ClaimID 
  And D.KeyField3 = CPS.ClaimPaymentID 
  And D.mapJobID = CPS.mapJobID 
  And CPS.BatchCycleDate iS nOT nULL 
  And D.Field8 = Convert (VarChar(10), CPS.BatchCycleDate, 101) 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'PAY' 
  And CPD.ComponentCode In ('BB','PBB','RBB','MIN','MISCAD') 
  And CPS.ClaimPaymentStatusCode In ('PAID','FCOM','RCOM','SCOM') 
 Group By CPD.ClaimID, CPD.ClaimPaymentID, D.Field20 
 
 Update D 
 Set Field11 = Convert (varchar, IsNull(P.Total, 0)) 
 From DataIOGeneric D 
 Left Outer Join #PayTmp2 P 
  On D.KeyField2 = P.ClaimID 
  And D.KeyField3 = P.ClaimPaymentID 
  And D.Field20 = P.Field20 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'PAY' 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Drop Table #PayTmp2 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Payment Record Mapping - 3 - Other OffSets 
*******************************************************************/ 
 Set @varLogMsg = 'Payment Record Mapping - 3 - Other OffSets' 
 
 Select 
  CPD.ClaimID, 
  CPD.ClaimPaymentID, 
  Sum(CPD.ComponentAmount) as Total Into #PayTmp3 
 From DataIOGeneric D 
 Inner Hash Join DataIOClaimPaymentDetail CPD 
  On /*D.KeyField1 = CPD.SubscriberID 
  And */D.KeyField2 = CPD.ClaimID 
  And D.KeyField3 = CPD.ClaimPaymentID 
  And D.mapJobID = CPD.mapJobID 
 Inner Join basComponentRefTable CRef 
  On CPD.ComponentCode = CRef.ComponentCode 
  And D.mapJobID = CRef.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'PAY' 
  And CRef.ComponentCategoryCode = 'OFF' 
  And CPD.ComponentCode Not In ('ERPSS','ERFSS','PSS','FSS','SSR') 
  And D.Field20 = 'PAID' 
  And D.KeyField1 <> '' 
 Group By CPD.ClaimID, CPD.ClaimPaymentID 
 
 Update D 
  Set Field13 = Convert(VarChar, IsNull (Case When Field20 In ('SCOM','RCOM') Then P.Total * -1 Else P.Total End, 0)) 
 From DataIOGeneric D 
 Inner Join #PayTmp3 P 
  On D.KeyField2 = P.ClaimID 
  And D.KeyField3 = P.ClaimPaymentID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'PAY' 
  And D.KeyField1 <> '' 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Drop Table #PayTmp3 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Payment Record Mapping - 4 - SS OffSets 
*******************************************************************/ 
 Set @varLogMsg = 'Payment Record Mapping - 4 - SS OffSets' 
 
 Select 
  CPD.ClaimID, 
  CPD.ClaimPaymentID, 
  Sum (Case 
   When CPD.ComponentCode In ('ERPSS','ERFSS','PSS','FSS','SSR') Then CPD.ComponentAmount 
   Else 0 
  End) As SSOffSet, 
  Sum (Case 
   When CPD.ComponentCode = 'PERS' And D.Field1 In ('LTD', 'SILTD') Then CPD.ComponentAmount 
   Else 0 
  End) As PERSOffSet, 
  Sum (Case 
   When CPD.ComponentCode = 'STRS' And D.Field1 In ('LTD', 'SILTD') Then CPD.ComponentAmount 
   Else 0 
  End) As STRSOffSet, 
  Sum (Case 
   When CPD.ComponentCode In ('WCP','WCT') Then CPD.ComponentAmount 
   Else 0 
  End) As WCOffSet 
 Into #PayTmp4 
 From DataIOGeneric D 
 Inner Join DataIOClaimPaymentDetail CPD 
  On /*D.KeyField1 = CPD.SubscriberID 
  And */D.KeyField2 = CPD.ClaimID 
  And D.KeyField3 = CPD.ClaimPaymentID 
  And D.mapJobID = CPD.mapJobID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'PAY' 
  And CPD.ComponentCode In ('ERPSS','ERFSS','PSS','FSS','SSR','PERS','STRS','WCP','WCT') 
  And D.Field20 = 'PAID' 
 Group By CPD.ClaimID, CPD.ClaimPaymentID 
 
 Update D 
  Set Field14 = Convert (VarChar, ISNull (Case When Field20 In ('SCOM','RCOM') Then P.SSOffSet * -1 Else P.SSOffSet End, 0)), 
   Field15 = Convert (VarChar, IsNull (Case When Field20 In ('SCOM','RCOM') Then P.PERSOffSet * -1 Else P.PERSOffSet End, 0)), 
   Field16 = Convert (VarChar, IsNull (Case When Field20 In ('SCOM','RCOM') Then P.STRSOffSet * -1 Else P.STRSOffSet End, 0)), 
   Field17 = Convert (VarChar, IsNull (Case When Field20 In ('SCOM','RCOM') Then P.WCOffSet * -1 Else P.WCOffSet End, 0)) 
 From DataIOGeneric D 
 Inner Join #PayTmp4 P 
  On D.KeyField2 = P.ClaimID 
  And D.KeyField3 = P.ClaimPaymentID 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'PAY' 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 Drop Table #PayTmp4 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Payment Record Mapping - 4 - Total Deductions 
*******************************************************************/ 
 Set @varLogMsg = 'Payment Record Mapping - 4 - Total Deductions' 
 
 UPDATE D 
  SET Field19 = TotalDeductions 
 FROM DataIOGeneric D 
  INNER JOIN 
  ( 
   SELECT 
    CPD.ClaimID, 
    CPD.ClaimPaymentID, 
    CASE 
     WHEN CPS.ClaimPaymentStatusCode IN ('SCOM','RCOM') THEN SUM(CPD.ComponentAmount) * -1 
     ELSE SUM(CPD.ComponentAmount) 
    END as TotalDeductions, 
    CPS.ClaimPaymentStatusCode 
   FROM DataIOClaimPaymentDetail CPD 
    INNER JOIN DataIOClaimPaymentStatus CPS 
 ON CPD.mapJobId = CPS.mapJobID 
     AND CPD.ClaimID = CPS.ClaimID 
     AND CPD.ClaimPaymentID = CPS.ClaimPaymentID 
    INNER JOIN basComponentRefTable ref 
     ON ref.mapJobID = CPD.mapJobID 
     AND ref.ComponentCode = CPD.ComponentCode 
   WHERE CPD.mapJobID = @intJobID 
    AND ComponentTypeCode = 'DST' 
   GROUP BY CPD.ClaimID, CPD.ClaimPaymentID, CPS.ClaimPaymentStatusCode 
  ) t 
  ON D.KeyField2 = t.ClaimID 
  AND D.KeyField3 = t.ClaimPaymentID 
  AND D.Field20 = t.ClaimPaymentStatusCode 
 WHERE D.mapJobID = @intJobID 
  AND D.mapRecordType = 'PAY' 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/****************************************************************** 
 Formatting - Zero Padding 
*******************************************************************/ 
 Set @varLogMsg = 'Formatting - Zero Padding' 
 
 --Claim Records 
 Update D 
  Set Field8 = Case When Field8 IS Null Then '0' Else Field8 End, 
   Field30 = Case When Field30 IS Null Then '0' Else Field30 End, 
   Field31 = Case When Field31 IS Null Then '0' Else Field31 End, 
   Field32 = Case When Field32 IS Null Then '0' Else Field32 End, 
   Field33 = Case When Field33 IS Null Then '0' Else Field33 End, 
   Field34 = Case When Field34 IS Null Then '0' Else Field34 End, 
   Field36 = Case When Field36 IS Null Then '0' Else Field36 End, 
   Field43 = Case When Field43 IS Null Then '0' Else Field43 End 
 From DataIOGeneric D 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
 
 Update D 
  Set Field8 = Case 
       When Convert(Money, Field8) < 0 Then '-' + Replace(Replace(STR(Replace(Convert(Money,Field8,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(STR(Replace(Convert(Money,Field8,2),'.',''),12),' ','0') 
      End, 
   Field30 = Case 
       When Convert(Money, Field30) < 0 Then '-' + Replace(Replace(STR(Replace(Convert(Money,Field30,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(STR(Replace(Convert(Money,Field30,2),'.',''),12),' ','0') 
      End, 
   Field31 = Case 
       When Convert(Money, Field31) < 0 Then '-' + Replace(Replace(STR(Replace(Convert(Money,Field31,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(STR(Replace(Convert(Money,Field31,2),'.',''),12),' ','0') 
      End, 
   Field32 = Case 
       When Convert(Money, Field32) < 0 Then '-' + Replace(Replace(STR(Replace(Convert(Money,Field32,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(STR(Replace(Convert(Money,Field32,2),'.',''),12),' ','0') 
      End, 
   Field33 = Case 
       When Convert(Money, Field33) < 0 Then '-' + Replace(Replace(STR(Replace(Convert(Money,Field33,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(STR(Replace(Convert(Money,Field33,2),'.',''),12),' ','0') 
      End, 
   Field34 = Case 
       When Convert(Money, Field34) < 0 Then '-' + Replace(Replace(STR(Replace(Convert(Money,Field34,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(STR(Replace(Convert(Money,Field34,2),'.',''),12),' ','0') 
      End, 
   Field36 = Case 
       When Convert(Money, Field36) < 0 Then '-' + Replace(Replace(STR(Replace(Convert(Money,Field36,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(STR(Replace(Convert(Money,Field36,2),'.',''),12),' ','0') 
      End, 
   Field43 = Case 
       When Convert(Money, Field43) < 0 Then '-' + Replace(Replace(STR(Replace(Convert(Money,Field43,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(STR(Replace(Convert(Money,Field43,2),'.',''),12),' ','0') 
      End 
 From DataIOGeneric D 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'CLM' 
 
  --Payment Records 
  Update D 
  Set Field11 = Case When Field11 Is Null Then '0' Else Field11 End, 
   Field12 = Case When Field12 Is Null Then '0' Else Field12 End, 
   Field13 = Case When Field13 Is Null Then '0' Else Field13 End, 
   Field14 = Case When Field14 Is Null Then '0' Else Field14 End, 
   Field15 = Case When Field15 Is Null Then '0' Else Field15 End, 
   Field16 = Case When Field16 Is Null Then '0' Else Field16 End, 
   Field17 = Case When Field17 Is Null Then '0' Else Field17 End, 
   Field19 = Case When Field19 Is Null Then '0' Else Field19 End 
 From DataIOGeneric D 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'PAY' 
 
 Update D 
  Set Field11 = Case 
       When Convert(Money, Field11) < 0 Then '-' + Replace(Replace(Str(Replace(Convert(Money,Field11,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(Str(Replace(Convert(Money,Field11,2),'.',''),12),' ','0') 
      End, 
   Field12 = Case 
       When Convert(Money, Field12) < 0 Then '-' + Replace(Replace(Str(Replace(Convert(Money,Field12,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(Str(Replace(Convert(Money,Field12,2),'.',''),12),' ','0') 
      End, 
   Field13 = Case 
       When Convert(Money, Field13) < 0 Then '-' + Replace(Replace(Str(Replace(Convert(Money,Field13,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(Str(Replace(Convert(Money,Field13,2),'.',''),12),' ','0') 
      End, 
   Field14 = Case 
       When Convert(Money, Field14) < 0 Then '-' + Replace(Replace(Str(Replace(Convert(Money,Field14,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(Str(Replace(Convert(Money,Field14,2),'.',''),12),' ','0') 
      End, 
   Field15 = Case 
       When Convert(Money, Field15) < 0 Then '-' + Replace(Replace(Str(Replace(Convert(Money,Field15,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(Str(Replace(Convert(Money,Field15,2),'.',''),12),' ','0') 
      End, 
   Field16 = Case 
       When Convert(Money, Field16) < 0 Then '-' + Replace(Replace(Str(Replace(Convert(Money,Field16,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(Str(Replace(Convert(Money,Field16,2),'.',''),12),' ','0') 
      End, 
   Field17 = Case 
       When Convert(Money, Field17) < 0 Then '-' + Replace(Replace(Str(Replace(Convert(Money,Field17,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(Str(Replace(Convert(Money,Field17,2),'.',''),12),' ','0') 
      End, 
   Field19 = Case 
       When Convert(Money, Field19) < 0 Then '-' + Replace(Replace(Str(Replace(Convert(Money,Field19,2),'.',''),11),' ','0'),'-','0') 
       Else Replace(Str(Replace(Convert(Money,Field19,2),'.',''),12),' ','0') 
      End 
 From DataIOGeneric D 
 Where D.mapJobID = @intJobID 
  And D.mapRecordType = 'PAY' 
 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10)) 
 
 If @@ERROR != 0 
 Begin 
  Set @intError = 1 
  Goto ErrorHandler 
 End 
 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
Return 
 
ErrorHandler: 
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message in the var 
 Select @varMessage = 
  Case @intError 
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
   Else 'General Error at ' + Cast(@intError as varchar) 
  End 
 
 --This will Raise the Error with the SP Name :: Error Message Set Above 
 Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'') 
 
 /************************************************************************* 
 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
 *************************************************************************/ 
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0 
 RaisError (@varMessage, 16, 1) 
 
End 

go
dba.stagetodbo
go
