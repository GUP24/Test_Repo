Create Procedure stage.sp_TCS_JobLogic_Costco_Claims_Payments_231 ( 
   @IntClientID as Int, 
   @IntJobID as Int, 
   @IntSystemID as Int, 
   @IntJobRunLogID as Int, 
   @IntTestMode as Int, 
   @IntAuditMode as Int, 
   @IntTrackChanges as Int) 
 
As Begin 
 
/****************************************************************** 
Purpose : ThIs Proc will run logic for Costco claims & payments 
   files 
 
Inputs : ClientID 
   JobID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns : None 
 
Authors : Sean Macklin 15-May-2012 
 
History : Sean Macklin 07-Sep-2012 - Blanked fields that customer does not require in claim file until later.  See note. 
 
    Jeremy Gannaway 09-Oct-2013 - Modified several joins to take advantage of new indexes, switched generic table to DataIOGenericBAS 
 
    Seamus Cunningham 22-10-2014 - QC:197501 - padding leading zeros for the EEID number. 
 
Notes : 
 
/* 
QC#160750: 
Arsenault, Michelle M <c2mxp>, 9/6/2012: Client is making changes to the file layout. See attached layout dated 9/6/2012. 
Claim Level - client is breaking it into two projects. For project 1 only fields highlighted in yellow will provide data. 
     All other fields will be blank. Once they decide to move into project 2 then the other fields will be populated. 
Payment level - all fields will be populated according the the requirments. 
 
Since the code has been written already to update all of the fields, I've commented out the sections that update the unrequired fields and 
updated the unrequired fields in the claim file to blank.  Once the client is ready ro move to "Project 2" we can just uncomment these sections 
and remove the Blank out fields step. 
*/ 
 
 
*******************************************************************/ 
 
Declare @IntError   Int 
Declare @varMessage   VarChar(255) 
Declare @varSPName   VarChar(50) 
Declare @varStoredProc  VarChar(200) 
Declare @varLogMsg   VarChar(500) 
Declare @vcRegValue   VarChar(255) 
Declare @IntPayFrequency Int 
Declare @dtPayStart   VarChar(8) 
Declare @dtPayEnd   VarChar(8) 
Declare @runDate   VarChar(8) 
Declare @historicFile  Bit 
/* 
Declare @IntClientID Int 
Declare @IntJobID Int 
Declare @IntJobRunLogID Int 
Declare @IntTestMode Int 
Declare @IntAuditMode Int 
Declare @IntTrackChanges Int 
Declare @IntSystemID Int 
 
Set @IntClientID = 20035 
Set @IntJobID = 2225 
Set @IntJobRunLogID = -1 
Set @IntTestMode = 1 
Set @IntAuditMode = 0 
Set @IntTrackChanges = 0 
Set @IntSystemID = 3 
 
Exec sp_BATL_JobLogic_Costco_Claims_Payments 
  @IntClientID , 
  @IntJobID , 
  @IntSystemID , 
  @IntJobRunLogID , 
  @IntTestMode , 
  @IntAuditMode , 
  @IntTrackChanges 
*/ 
 
	Set @varStoredProc = OBJECT_NAME(@@PROCID)
 
/****************************************************************** 
 Set Run Date 
*******************************************************************/ 
Set @varLogMsg = 'Set Run Date' 
 
Exec sp_mapGetDBRegValue @IntClientID, 
       @IntJobID, 
       'JobRunDate', 
       @vcRegValue Output 
 
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0) 
Begin 
 Set @runDate = Convert(Varchar,GetDate(),112) 
End 
Else 
Begin 
 Set @runDate = Convert(Varchar,Convert(DateTime, @vcRegValue) ,112) 
End 
 
Set @vcRegValue = Null 
 
Set @varLogMsg =  @varLogMsg + ' ' + @RunDate 
 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
 Begin 
   Set @IntError = 1 
Goto ErrorHandler 
End 
 
/****************************************************************** 
 Get History Flag 
*******************************************************************/ 
Set @varLogMsg = 'Get History Flag' 
 
Exec sp_mapGetDBRegValue @IntClientID, 
      @IntJobID, 
      'HistoricFile', 
      @vcRegValue Output 
 
If (@vcRegValue Is Null or IsNumeric(@vcRegValue) = 0) 
 Begin 
  Set @historicFile = 0 
End 
Else 
 Begin 
  IF(Convert(Int, @vcRegValue) > 0) 
   Set @historicFile = 1 
  Else 
   Set @historicFile = 0 
End 
 
Set @vcRegValue = Null 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@HistoricFile As Varchar(1)) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Set Pay Period Start And End Date 
*******************************************************************/ 
Set @varLogMsg = 'Get Pay Period Start And End Date' 
 
Set @dtPayStart = Case 
     When DatePart (WeekDay,@RunDate) = 2 Then Convert (VarChar,DateAdd(day,-3, @runDate),112) 
     Else Convert (VarChar,DateAdd(day,-1, @runDate),112) 
    End 
 
Set @dtPayEnd = Convert (VarChar,DateAdd (Day, -1, @runDate),112) 
 
Set @varLogMsg =  @varLogMsg + ' ' + @dtPayStart + ' - ' + @dtPayEnd 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 1' 
 
Insert Into DataIOGenericBAS_231 ( 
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
 Field32, 
 Field33, 
 Field34, 
 Field35, 
 Field36, 
 Field37, 
 Field38) 
Select Distinct 
 @IntJobID,             -- [mapJobID, 
 @IntJobRunLogID,           -- [mapJobRunLogID, 
 0,               -- [mapDirectionFlag, 
 @IntSystemID,            -- [mapSystemID, 
 @IntClientID,            -- [mapClientID, 
 'CLM',              -- [mapRecordType, 
 Null,              -- [mapActionCode, 
 Null,              -- [mapErrorCode, 
 ME.MemberID,            -- [KeyField1, 
 C.ClaimID,             -- [KeyField2, 
 IA.DivisionID,            -- [KeyField3, 
 RTrim(ME.NameLast),           -- Claimant Last Name 
 RTrim(ME.NameFirst),          -- Claimant First Name 
 Replace (ME.SSN,'-',''),         -- SSN 
 IA.PolicyID,            -- Policy Number 
 IA.DivisionID,            -- DivisiOn 
 Left(ME.Zip, 5),           -- Zip 
 Case 
  When Len(C.SourceSystemClaimID) > 9 Then Substring(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1) 
  Else Replace(STR(C.SourceSystemClaimID, 9), ' ','0') 
 End,              -- Claim Number 
 Case 
  When C.AdminAreaCode = 'SIL' Then 'SILTD' 
  When C.AdminAreaCode = 'SIS' Then 'SISTD' 
  Else C.AdminAreaCode 
 End,              -- Type of Benefit 
 Null,              -- Claim Value 
 ME.GenderCode,            -- Gender 
 Convert(VarChar(10), ME.BirthDate, 101),     -- Date of Birth 
 Convert(VarChar(10), CI.EmployeeHireDate, 101),    -- Date of Hire 
 Null,              -- Customer Care Specialist 
 Convert(VarChar(10), CLI.DisabilityBeginDate, 101),   -- Disability Date 
 Convert(VarChar(10), CLI.LastWorkDate, 101),    -- Date Last Worked 
 Convert(VarChar(10), C.ClaimReceiveDate, 101),    -- Claim Received Date 
 Null,              -- Last Payment Date 
 M.OCICurrentStatus,           -- Current Status 
 Null,              -- Current Status Date 
 M.OCIStatusReason,           -- Status ReasOn 
 Null,              -- DivisiOn - Name 
 Null,              -- ICD9 Code 
 Null,              -- Commence Date 
 Convert(VarChar(10), CLI.DisabilityCertifyEndDate, 101), -- Approved-thru Date 
 Convert(VarChar(10), CLI.ClaimResolutionExpectedDate, 101), -- Estimated Return to Work Date 
 CLI.OccupationRelatedCode,         -- Work Related 
 CLI.WorkLevelCode,           -- Work Type 
 Convert(VarChar(10), CLI.FullTimeRTWDate, 101),    -- Date Returned to work full duty 
 Convert(VarChar(10), CLI.PartTimeRTWDate, 101),    -- Date Returned to work modified duty 
 ME.State,             -- State of Residence 
 Null,              -- Total OffSets 
 Null,              -- SS OffSets 
 'UNM',              -- Source 
 Null,              -- Total Amount Paid 
 Null,              -- Warehouse Number 
 Null,              -- WarehouseName 
 ICI.EmployeeID,            -- Employee ID Number 
 'costco@unum.com'           -- DBS Email Address 
From DataIOClaim_231 C 
Inner Join DataIOIndividualAgreement_231 IA 
 On C.ClaimID = IA.ClaimID 
 And C.mapJobID = IA.mapJobID 
Inner Join DataIOMember_231 ME 
 On C.MemberID = ME.MemberID 
 And C.mapJobID = ME.mapJobID 
Inner Join DataIOInsuredClaimInfo_231 CI 
 On C.ClaimID = CI.ClaimID 
 And C.mapJobID = CI.mapJobID 
Inner Join DataIOClaimantInfo_231 CLI 
 On C.ClaimID = CLI.ClaimID 
 And C.mapJobID = CLI.mapJobID 
Inner Join DataIOClaimStatus_231 CS 
 On C.ClaimID = CS.ClaimID 
 And C.mapJobID = CS.mapJobID 
Inner Join DataIOInsuredClaimInfo_231 ICI 
 On C.ClaimID = ICI.ClaimID 
 And C.mapJobID = ICI.mapJobID 
Inner Join carOCIBASClaimStatusMapping M 
 On M.BASEventCode = CS.ClaimStatusEventCode 
 And M.BASTypeCode = CS.ClaimStatusTypeCode 
 And M.BASReasonCode = CS.ClaimStatusReasonCode 
Where C.mapJobID = @IntJobID 
 And (   M.OCICurrentStatus = 'Open' 
   or (    M.OCICurrentStatus = 'Closed' 
    And (   CS.ClaimStatusEffectiveDate >= GetDate() - 56 
--      or C.AdminAreaCode Not In ('LTD','STD') 
      ))) 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
Update D 
 Set Field35 = IsNull (dw.LocationCode,''), 
  Field36 = IsNull (dw.DivisionName,''), 
  --QC:197501 
  --Field37 = IsNull (dw.EmployeeIdentifier,Field37) 
  Field37 = Case 
	when (LEN(RTRIM(IsNull (dw.EmployeeIdentifier,Field37) )) > 0) And (LEN(RTRIM(IsNull (dw.EmployeeIdentifier,Field37) )) < 8) Then 
		RIGHT('00000000' + RTRIM(IsNull (dw.EmployeeIdentifier,Field37) ),8) 
	Else 
		IsNull (dw.EmployeeIdentifier,Field37) 
	End 
 
From DataIOGenericBAS_231 D 
Left Outer Join dwMapRecord8_231 dw 
 On dw.mapJobID = D.mapJobID 
 And dw.TaxpayerIdentifier = D.Field3 
Where D.mapJobId = @IntJobID 
 And D.mapRecordType = 'CLM' 
 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/* 
/****************************************************************** 
 Claim Record Mapping - 2 - Total OffSets 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 2 - Total OffSets' 
 
Select 
 CPD.ClaimID, 
 Sum(CPD.ComponentAmount) as Total 
Into #TmpData1 
From DataIOGenericBAS D 
Inner Join DataIOClaimPaymentDetail CPD 
 On D.KeyField2 = CPD.ClaimID 
 And D.mapJobID = CPD.mapJobID 
Inner Join basComponentRefTable CRef 
 On CPD.ComponentCode = CRef.ComponentCode 
 And D.mapJobID = CRef.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 And CRef.ComponentCategoryCode = 'OFF' 
 And CPD.ComponentCode Not In ('ERPSS','ERFSS','PSS','FSS','SSR') 
Group By CPD.ClaimID 
 
Update D 
 Set Field31 = Convert(VarChar, IsNull(t.Total, 0)) 
From DataIOGenericBAS D 
Inner Join #TmpData1 t 
 On D.KeyField2 = t.ClaimID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
 
Drop Table #TmpData1 
 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 3 - SS OffSets 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 3 - SS OffSets' 
 
Select CPD.ClaimID, Sum(CPD.ComponentAmount) as Total Into #TmpData2 
From DataIOGenericBAS D 
Inner Join DataIOClaimPaymentDetail CPD 
 On D.KeyField2 = CPD.ClaimID 
 And D.mapJobID = CPD.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 And CPD.ComponentCode In ('ERPSS','ERFSS','PSS','FSS','SSR') 
Group By CPD.ClaimID 
 
Update D 
Set Field32 = Convert(VarChar, IsNull(t.Total,0)) 
From DataIOGenericBAS D 
Inner Join #TmpData2 t 
 On D.KeyField2 = t.ClaimID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Drop Table #TmpData2 
 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 4 - Claim Value 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 4A - Claim Value - Create temp Table to get latest ClaimPaymentStatusCode' 
 
--Create temp Table to get latest ClaimPaymentStatusCode 
Select 
 ClaimID, 
 ClaimPaymentID, 
 Max (PaymentStatusRecordCreateTimestamp) as MaxDate, 
 Cast (Null as nchar(8)) as ClaimPaymentStatusCode 
Into #TmpClms 
From DataIOClaimPaymentStatus 
Where mapJobID = @IntJobID 
Group By ClaimID, ClaimPaymentID 
 
Create Index Idx_TmpClms On #TmpClms (ClaimId, ClaimPaymentId) 
 
Update #TmpClms 
Set ClaimPaymentStatusCode = CPS.ClaimPaymentStatusCode 
From DataIOClaimPaymentStatus CPS 
Inner Join #TmpClms t 
 On CPS.ClaimID = t.ClaimID 
 And CPS.ClaimPaymentID = t.ClaimPaymentID 
 And CPS.PaymentStatusRecordCreateTimestamp = t.MaxDate 
Where CPS.mapJobID = @IntJobID 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
Set @varLogMsg = 'Claim Record Mapping - 4B - Get a total of COM payments ' 
 
--Get a total of COM payments 
Select 
 CPD.ClaimID, 
 CPD.ClaimPaymentID, 
 Sum(IsNull(CPD.ComponentAmount, 0)) as Total 
Into #TmpClmPyms 
From DataIOGenericBAS D 
Inner Join DataIOClaimPaymentDetail CPD 
 On D.KeyField2 = CPD.ClaimID 
 And D.mapJobID = CPD.mapJobID 
Inner Join #TmpClms t 
 On CPD.ClaimID = t.ClaimID 
 And CPD.ClaimPaymentID = t.ClaimPaymentID 
Inner Join basComponentRefTable CRef 
 On CPD.ComponentCode = CRef.ComponentCode 
 And D.mapJobID = CRef.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 And CRef.ComponentCategoryCode In ('BEN','ADD') 
 And t.ClaimPaymentStatusCode In ('SCOM','FCOM') 
Group By 
 CPD.ClaimID, 
 CPD.ClaimPaymentID 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
Set @varLogMsg = 'Claim Record Mapping - 4C - subtract OVPRs ' 
 
 
--subtract OVPRs that correspond to the SCOM/FCOMs above (OVPRs are subtracted later, so thIs prevents doing it twice) 
Select 
 CPD.ClaimID, 
 CPD.ClaimPaymentID, 
 Sum (Abs (IsNull(CPD.ComponentAmount, 0))) as Total 
Into #tmpOVPR 
From #TmpClmPyms p 
Inner Join DataIOClaimPaymentDetail CPD 
 On p.ClaimID = CPD.ClaimID 
 And p.ClaimPaymentID = CPD.ClaimPaymentID 
Where CPD.mapJobID = @IntJobID 
 And CPD.ComponentCode In ('OVPR') 
Group By CPD.ClaimID, CPD.ClaimPaymentID 
 
Select 
 p.ClaimID, 
 Sum(p.Total) - Sum(IsNull(OVPR.Total, 0)) as Total 
Into #TmpClmPyms2 
From #TmpClmPyms p 
Left Join #tmpOVPR OVPR 
 On p.ClaimID = OVPR.ClaimID 
 And p.ClaimPaymentID = OVPR.ClaimPaymentID 
Group By p.ClaimID 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
 
Drop Table #TmpClmPyms 
Drop Table #tmpOVPR 
 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
Set @varLogMsg = 'Claim Record Mapping - 4D - get gross benefit' 
 
--get gross benefit 
Select CPD.ClaimID, Sum(IsNull(CPD.ComponentAmount, 0)) as Total Into #TmpData3 
From DataIOGenericBAS D 
Inner Join DataIOClaimPaymentDetail CPD 
 On D.KeyField2 = CPD.ClaimID 
 And D.mapJobID = CPD.mapJobID 
Inner Join #TmpClms t 
 On CPD.ClaimID = t.ClaimID 
 And CPD.ClaimPaymentID = t.ClaimPaymentID 
Inner Join basComponentRefTable CRef 
 On CPD.ComponentCode = CRef.ComponentCode 
 And D.mapJobID = CRef.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 And CRef.ComponentCategoryCode In ('BEN','ADD') 
 And t.ClaimPaymentStatusCode Not In ('RCOM') 
Group By CPD.ClaimID 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
Set @varLogMsg = 'Claim Record Mapping - 4E - get offSets' 
 
--get offSets 
Select 
 CPD.ClaimID, 
 Sum(IsNull(CPD.ComponentAmount, 0)) as Total 
Into #TmpData4 
From DataIOGenericBAS D 
Inner Join DataIOClaimPaymentDetail CPD 
 On D.KeyField2 = CPD.ClaimID 
 And D.mapJobID = CPD.mapJobID 
Inner Join #TmpClms t 
 On CPD.ClaimID = t.ClaimID 
 And CPD.ClaimPaymentID = t.ClaimPaymentID 
Inner Join basComponentRefTable CRef 
 On CPD.ComponentCode = CRef.ComponentCode 
 And D.mapJobID = CRef.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 And (CRef.ComponentCategoryCode = 'OFF' or CRef.ComponentCode = 'OVPR') 
 And t.ClaimPaymentStatusCode Not In ('RCOM') 
Group By CPD.ClaimID 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
Set @varLogMsg = 'Claim Record Mapping - 4F - compute Claim Value' 
 
--compute Claim Value 
Update D 
 Set D.Field9 = Convert(VarChar, IsNull(t3.Total, 0) + IsNull(t4.Total, 0) - IsNull(p.Total, 0)) 
From DataIOGenericBAS D 
Left Join #TmpData3 t3 
 On D.KeyField2 = t3.ClaimID 
Left Join #TmpData4 t4 
 On D.KeyField2 = t4.ClaimID 
Left Join #TmpClmPyms2 p 
 On D.KeyField2 = p.ClaimID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Drop Table #TmpData3 
Drop Table #TmpData4 
Drop Table #TmpClmPyms2 
 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 5 - Last Payment Date 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 5 - Last Payment Date' 
 
Update D 
 Set Field17 = Convert(VarChar(10), mCP.maxTime, 101) 
From DataIOGenericBAS D 
Inner Join (Select ClaimID, Max (ClaimPaymentRecordCreateTimestamp) as maxTime 
   From DataIOClaimPayment 
   Where mapJobID = @IntJobID 
   Group By ClaimID) as mCP 
 On mCP.ClaimID = D.KeyField2 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
*/ 
 
/****************************************************************** 
 Claim Record Mapping - 6 - Customer Care Specialist 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 6 - Customer Care Specialist' 
 
Update D 
 Set Field13 = RTrim(ME.NameLast) + ', ' + RTrim(ME.NameFirst), 
  Field38 = IsNull (EM.EmailAddress,D.Field38) 
From DataIOGenericBAS_231 D 
Inner Join DataIOClaim_231 C 
 On D.KeyField2 = C.ClaimID 
 And D.mapJobID = C.mapJobID 
Inner Join DataIOMember_231 ME 
 On C.UserID = ME.LoginUserName 
 And D.mapJobID = ME.mapJobID 
Left Outer Join carCostcoEmailContacts EM 
 On EM.mapJobId = D.mapJobId 
 And EM.ContactName = RTrim(ME.NameLast) + ', ' + RTrim(ME.NameFirst) 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 And ME.LoginUserName Is Not Null 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/* 
/****************************************************************** 
 Claim Record Mapping - 7 - DivisiOn Name 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 7 - DivisiOn Name' 
 
Update D 
 Set Field21 = RTrim(PD.FirstDivisionName) + ' ' + RTrim(PD.SecondDivisionName) 
From DataIOGenericBAS D 
Inner Join DataIOPolicyDivisiOn PD 
 On D.Field3 = PD.PolicyID 
 And D.Field4 = PD.DivisionID 
 And D.mapJobID = PD.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 8 - Commence Date 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 8 - Commence Date' 
 
Update D 
 Set Field23 = Case 
      When STD.UserEliminationPeriodEndDate Is Null 
      Then Convert(VarChar(10), DateAdd(d, 1, STD.PlanEliminationPeriodEndDate), 101) 
      Else Convert(VarChar(10), DateAdd(d, 1, STD.UserEliminationPeriodEndDate), 101) 
     End 
From DataIOGenericBAS D 
Inner Join DataIOSTDClaimCoverage STD 
 On D.KeyField2 = STD.ClaimID 
 And D.mapJobID = STD.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 And D.Field22 Is Null 
 
Update D 
Set Field23 = Case 
     When LTD.UserEliminationPeriodEndDate Is Null 
     Then Convert(VarChar(10), DateAdd(d, 1, LTD.PlanEliminationPeriodEndDate), 101) 
     Else Convert(VarChar(10), DateAdd(d, 1, LTD.UserEliminationPeriodEndDate), 101) 
    End 
From DataIOGenericBAS D 
Inner Join DataIOLTDClaimCoverage LTD 
 On D.KeyField2 = LTD.ClaimID 
 And D.mapJobID = LTD.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 And D.Field22 Is Null 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Record Mapping - 9 - Total Amount Paid 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 9 - Total Amount Paid' 
 
--Get an initial total 
Select 
 CP.ClaimID, 
 Sum(IsNull(CP.ClaimPaymentAmount, 0)) AS Total 
Into #TmpData5 
From DataIOClaimPayment CP 
Inner Join #TmpClms CPS 
 On CP.ClaimID = CPS.ClaimID 
 And CP.ClaimPaymentID = CPS.ClaimPaymentID 
Where CP.mapJobID = @IntJobID 
 And IsNumeric(CP.ClaimPaymentAmount) = 1 
 And CPS.ClaimPaymentStatusCode Not In ('RCOM','FCOM') 
Group By CP.ClaimID 
 
--Get total to subtract From initial total 
Select 
 CP.ClaimID, 
 Sum(ABS(IsNull(CP.ClaimPaymentAmount, 0))) AS Total 
Into #TmpDataComs 
From DataIOClaimPayment CP 
Inner Join #TmpClms CPS 
 On CP.ClaimID = CPS.ClaimID 
 And CP.ClaimPaymentID = CPS.ClaimPaymentID 
Where CP.mapJobID = @IntJobID 
 And IsNumeric(CP.ClaimPaymentAmount) = 1 
 And CPS.ClaimPaymentStatusCode In ('SCOM','FCOM') Group By CP.ClaimID 
 
--Subtract payments 
Update t5 
 Set Total = IsNull(t5.Total, 0) - IsNull(CP.Total, 0) 
From #TmpData5 t5 
Inner Join #TmpDataComs CP 
 On t5.ClaimID = CP.ClaimID 
 
--Map Total Amount Paid to DataIOGenericBAS 
Update D 
Set Field34 = Convert(VarChar, IsNull(t5.Total, 0)) 
From DataIOGenericBAS D 
Inner Join #TmpData5 t5 
 On D.KeyField2 = t5.ClaimID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Drop Table #TmpData5 
Drop Table #TmpDataComs 
Drop Table #TmpClms 
 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
*/ 
/****************************************************************** 
 Claim Record Mapping - 10 - Current Status Date 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Record Mapping - 10 - Current Status Date' 
 
Update D 
 Set Field19 = Convert(VarChar(10), C.ClaimStatusEffectiveDate, 101) 
From DataIOGenericBAS_231 D 
Inner Join DataIOClaimStatus_231 C 
 On D.KeyField2 = C.ClaimID 
 And D.mapJobID = C.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.Field19 Is Null 
 And D.mapRecordType = 'CLM' 
 And D.Field18 In ('Closed') 
 
Update D 
 Set Field19 = Case 
      When LTD.UserEliminationPeriodEndDate Is Null Then Convert(VarChar(10), DateAdd(d, 1, LTD.PlanEliminationPeriodEndDate), 101) 
      Else Convert(VarChar(10), DateAdd(d, 1, LTD.UserEliminationPeriodEndDate), 101) 
     End 
From DataIOGenericBAS_231 D 
Inner Join DataIOLTDClaimCoverage_231 LTD 
 On D.KeyField2 = LTD.ClaimID 
 And D.mapJobID = LTD.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.Field19 Is Null 
 And D.mapRecordType = 'CLM' 
 And D.Field18 In ('Open') 
 
Update D 
 Set Field19 = Case 
      When STD.UserEliminationPeriodEndDate Is Null Then Convert(VarChar(10), DateAdd(d, 1, STD.PlanEliminationPeriodEndDate), 101) 
      Else Convert(VarChar(10), DateAdd(d, 1, STD.UserEliminationPeriodEndDate), 101) 
     End 
From DataIOGenericBAS_231 D 
Inner Join DataIOSTDClaimCoverage_231 STD 
 On D.KeyField2 = STD.ClaimID 
 And D.mapJobID = STD.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.Field19 Is Null 
 And D.mapRecordType = 'CLM' 
 And D.Field18 In ('Open') 
 
Update D 
 Set Field19 = Convert(VarChar(10), C.RowCreateDate, 101) 
From DataIOGenericBAS_231 D 
Inner Join DataIOClaimStatus_231 C 
 On D.KeyField2 = C.ClaimID 
 And D.mapJobID = C.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.Field19 Is Null 
 And D.mapRecordType = 'CLM' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Claim Trailer Mapping 
*******************************************************************/ 
 
Set @varLogMsg = 'Claim Trailer Mapping' 
 
Declare @ClaimRecords Int 
Declare @TotalAmount Decimal(12,2) 
 
Select 
 @ClaimRecords = COUNT(*) 
From DataIOGenericBAS_231
Where mapJobID = @IntJobID 
 And mapRecordType = 'CLM' 
 
Select 
 @TotalAmount = IsNull(Sum(Convert(Decimal(10,2), Field34)), 0) 
From DataIOGenericBAS_231
Where mapJobID = @IntJobID 
 And mapRecordType = 'CLM' 
 And Field34 Is Not Null 
 
Declare @key VarChar(30) 
 
Select @key = Convert(VarChar, getdate(), 121) 
Select @key = Replace(@key, '-','') 
Select @key = Replace(@key, ' ','') 
Select @key = Replace(@key, ':','') 
Select @key = Replace(@key, '.','') 
 
Insert Into DataIOGenericBAS_231 ( 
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
 Field3) 
Select 
 @IntJobID,      -- [mapJobID, 
 @IntJobRunLogID,    -- [mapJobRunLogID, 
 0,        -- [mapDirectionFlag, 
 @IntSystemID,     -- [mapSystemID, 
 @IntClientID,     -- [mapClientID, 
 'CLMTR',      -- [mapRecordType, 
 Null,       -- [mapActionCode, 
 Null,       -- [mapErrorCode, 
 @key,       -- [KeyField1, 
 @key,       -- [KeyField2, 
 @key,       -- [KeyField3, 
 'TRAILER',      -- Record Type 
 @ClaimRecords,     -- Record Count 
 Convert(VarChar, @TotalAmount) -- Total Amount Paid 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
 
/* 
*** 
*** 
***  Payment File is not being sent to Client currently 
*** 
*** 
/****************************************************************** 
 Payment Record Mapping 
*******************************************************************/ 
 
IF(@historicFile = 0) 
Begin 
 
 Set @varLogMsg = 'Payment Record Mapping - 1' 
 
 Insert Into DataIOGenericBAS ( 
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
  @IntJobID,            -- [mapJobID, 
  @IntJobRunLogID,          -- [mapJobRunLogID, 
  0,              -- [mapDirectionFlag, 
  @IntSystemID,           -- [mapSystemID, 
  @IntClientID,           -- [mapClientID, 
  'PAY',             -- [mapRecordType, 
  Null,             -- [mapActionCode, 
  Null,             -- [mapErrorCode, 
  CP.ClaimID,            -- [KeyField1, 
  CP.ClaimID,            -- [KeyField2, 
  CP.ClaimPaymentID,          -- [KeyField3, 
  Case 
   When C.AdminAreaCode = 'SIL' Then 'SILTD' 
   When C.AdminAreaCode = 'SIS' Then 'SISTD' 
   Else C.AdminAreaCode 
  End,             -- Type of Benefit 
  M.OCICurrentStatus,          -- Current Status 
  Replace(ME.SSN,'-',''),         -- SSN 
  Convert(VarChar(10), ME.BirthDate, 101),    -- Date of Birth 
  ME.GenderCode,           -- Gender 
  Null, 
  Case 
   When Len(C.SourceSystemClaimID) > 9 Then Substring(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1) 
   Else Replace(STR(C.SourceSystemClaimID, 9), ' ','0') 
  End,             -- Claim Number 
  Convert(VarChar(10), CPS.BatchCycleDate, 101),   -- Paid Date 
  Convert(VarChar(10), CP.PaymentPeriodBeginDate, 101), -- Pay From Date 
  Convert(VarChar(10), CP.PaymentPeriodEndDate, 101),  -- Pay Through Date 
  Null,             -- Gross Benefit Amount 
  CP.ClaimPaymentAmount,         -- Net Payment Amount 
  Null,             -- Other OffSets 
  Null,             -- SS OffSets 
  'UNM'             -- Source 
 From DataIOClaimPayment CP 
 Inner Join DataIOClaim C 
  On CP.ClaimID = C.ClaimID 
  And CP.mapJobID = C.mapJobID 
 Inner Join DataIOClaimPaymentStatus CPS 
  On CP.ClaimID = CPS.ClaimID 
  And CP.ClaimPaymentID = CPS.ClaimPaymentID 
  And CP.mapJobID = CPS.mapJobID 
 Inner Join DataIOMember ME 
  On CP.MemberID = ME.MemberID 
  And CP.mapJobID = ME.mapJobID 
 Inner Join DataIOClaimantInfo CLI 
  On CP.ClaimID = CLI.ClaimID 
  And CP.mapJobID = CLI.mapJobID 
 Inner Join DataIOClaimStatus CS 
  On CP.ClaimID = CS.ClaimID 
  And CP.mapJobID = CS.mapJobID 
 Inner Join carOCIBASClaimStatusMapping M 
  On M.BASEventCode = CS.ClaimStatusEventCode 
  And M.BASTypeCode = CS.ClaimStatusTypeCode 
  And M.BASReasonCode = CS.ClaimStatusReasonCode 
 Where CP.mapJobID = @IntJobID 
  And Convert (VarChar,CPS.BatchCycleDate,112) Between @dtPayStart And @dtPayEnd 
 
 --Drop Table #PayTmp 
 Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
 
 Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 If @@Error != 0 
 Begin 
  Set @IntError = 1 
  Goto ErrorHandler 
 End 
End 
Else 
 Begin 
 
 Set @varLogMsg = 'Payment Record Mapping - 1' 
 
 Insert Into DataIOGenericBAS ( 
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
  @IntJobID,              -- [mapJobID, 
  @IntJobRunLogID,            -- [mapJobRunLogID, 
  0,                -- [mapDirectionFlag, 
  @IntSystemID,             -- [mapSystemID, 
  @IntClientID,             -- [mapClientID, 
  'PAY',               -- [mapRecordType, 
  Null,               -- [mapActionCode, 
  Null,               -- [mapErrorCode, 
  CP.ClaimID,              -- [KeyField1, 
  CP.ClaimID,              -- [KeyField2, 
  CP.ClaimPaymentID,            -- [KeyField3, 
  Case 
   When C.AdminAreaCode = 'SIL' Then 'SILTD' 
   When C.AdminAreaCode = 'SIS' Then 'SISTD' 
   Else C.AdminAreaCode 
  End,               -- Type of Benefit 
  M.OCICurrentStatus,            -- Current Status 
  Replace(ME.SSN,'-',''),           -- SSN 
  Convert(VarChar(10), ME.BirthDate, 101),      -- Date of Birth 
  ME.GenderCode,             -- Gender 
  Null, 
  Case 
   When Len(C.SourceSystemClaimID) > 9 Then Substring(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1) 
   Else Replace(STR(C.SourceSystemClaimID, 9), ' ','0') 
  End,               -- Claim Number 
  Convert(VarChar(10), CPS.BatchCycleDate, 101),     -- Paid Date 
  Convert(VarChar(10), CP.PaymentPeriodBeginDate, 101),   -- Pay From Date 
  Convert(VarChar(10), CP.PaymentPeriodEndDate, 101),    -- Pay Through Date 
  Null,               -- Gross Benefit Amount 
  CP.ClaimPaymentAmount,           -- Net Payment Amount 
  Null,               -- Other OffSets 
  Null,               -- SS OffSets 
  'UNM'               -- Source 
 From DataIOClaimPayment CP 
 Inner Join DataIOClaim C 
  On CP.ClaimID = C.ClaimID 
  And CP.mapJobID = C.mapJobID 
 Inner Join DataIOIndividualAgreement IA 
  On CP.ClaimID = IA.ClaimID 
  And CP.mapJobID = IA.mapJobID 
 Inner Join mapJobBASPolicy P 
  On IA.PolicyID = P.basPolicyID 
  And IA.mapJobID = P.mapJobID 
 Inner Join DataIOClaimPaymentStatus CPS 
  On CP.ClaimID = CPS.ClaimID 
  And CP.ClaimPaymentID = CPS.ClaimPaymentID 
  And CP.mapJobID = CPS.mapJobID 
 Inner Join DataIOMember ME 
  On CP.MemberID = ME.MemberID 
  And CP.mapJobID = ME.mapJobID 
 Inner Join DataIOClaimantInfo CLI 
  On CP.ClaimID = CLI.ClaimID 
  And CP.mapJobID = CLI.mapJobID 
 Inner Join DataIOClaimStatus CS 
  On CP.ClaimID = CS.ClaimID 
  And CP.mapJobID = CS.mapJobID 
 Inner Join carOCIBASClaimStatusMapping M 
  On M.BASEventCode = CS.ClaimStatusEventCode 
  And M.BASTypeCode = CS.ClaimStatusTypeCode 
  And M.BASReasonCode = CS.ClaimStatusReasonCode 
 Where CP.mapJobID = @IntJobID 
  And CPS.BatchCycleDate Between IsNull(p.cpHistoricalDate, '1900-01-01') And @dtPayEnd 
 
 --Drop Table #PayTmp 
 
 Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
 Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 If @@Error != 0 
 Begin 
  Set @IntError = 1 
  Goto ErrorHandler 
 End 
End 
/****************************************************************** 
 Payment Record Mapping - 2 - Gross Benefit Amount 
*******************************************************************/ 
 
Set @varLogMsg = 'Payment Record Mapping - 2 - Gross Benefit Amount' 
 
Select 
 CPD.ClaimID, 
 CPD.ClaimPaymentID, 
 Sum(CPD.ComponentAmount) as Total 
Into #PayTmp2 
From DataIOGenericBAS D 
Inner Join DataIOClaimPaymentDetail CPD 
 On D.KeyField1 = CPD.ClaimID 
 And D.KeyField2 = CPD.ClaimID 
 And D.KeyField3 = CPD.ClaimPaymentID 
 And D.mapJobID = CPD.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'PAY' 
 And CPD.ComponentCode In ('BB','PBB','RBB','MIN','ALLSRC','MISCAD') 
Group By CPD.ClaimID, CPD.ClaimPaymentID 
 
Update D 
 Set Field11 = Convert(VarChar, IsNull(P.Total, 0)) 
From DataIOGenericBAS D 
Inner Join #PayTmp2 P 
 On D.KeyField2 = P.ClaimID 
 And D.KeyField3 = P.ClaimPaymentID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'PAY' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Drop Table #PayTmp2 
 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Payment Record Mapping - 3 - Other OffSets 
*******************************************************************/ 
 
Set @varLogMsg = 'Payment Record Mapping - 3 - Other OffSets' 
 
Select 
 CPD.ClaimID, 
 CPD.ClaimPaymentID, 
 Sum(CPD.ComponentAmount) as Total 
Into #PayTmp3 
From DataIOGenericBAS D 
Inner Join DataIOClaimPaymentDetail CPD 
 On D.KeyField1 = CPD.ClaimID 
 And D.KeyField2 = CPD.ClaimID 
 And D.KeyField3 = CPD.ClaimPaymentID 
 And D.mapJobID = CPD.mapJobID 
Inner Join basComponentRefTable CRef 
 On CPD.ComponentCode = CRef.ComponentCode 
 And D.mapJobID = CRef.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'PAY' 
 And CRef.ComponentCategoryCode = 'OFF' 
 And CPD.ComponentCode Not In ('ERPSS','ERFSS','PSS','FSS','SSR') 
Group By CPD.ClaimID, CPD.ClaimPaymentID 
 
Update D 
 Set Field13 = Convert(VarChar, IsNull(P.Total, 0)) 
From DataIOGenericBAS D 
Inner Join #PayTmp3 P 
 On D.KeyField2 = P.ClaimID 
 And D.KeyField3 = P.ClaimPaymentID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'PAY' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Drop Table #PayTmp3 
 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Payment Record Mapping - 4 - SS OffSets 
*******************************************************************/ 
 
Set @varLogMsg = 'Payment Record Mapping - 4 - SS OffSets' 
 
Select 
 CPD.ClaimID, 
 CPD.ClaimPaymentID, 
 Sum(CPD.ComponentAmount) as Total 
Into #PayTmp4 
From DataIOGenericBAS D 
Inner Join DataIOClaimPaymentDetail CPD 
 On D.KeyField1 = CPD.ClaimID 
 And D.KeyField2 = CPD.ClaimID 
 And D.KeyField3 = CPD.ClaimPaymentID 
 And D.mapJobID = CPD.mapJobID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'PAY' 
 And CPD.ComponentCode In ('ERPSS','ERFSS','PSS','FSS','SSR') 
Group By CPD.ClaimID, CPD.ClaimPaymentID 
 
Update D 
 Set Field14 = Convert(VarChar, IsNull(P.Total, 0)) 
From DataIOGenericBAS D 
Inner Join #PayTmp4 P 
 On D.KeyField2 = P.ClaimID 
 And D.KeyField3 = P.ClaimPaymentID 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'PAY' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Drop Table #PayTmp4 
 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Payment Trailer Mapping 
*******************************************************************/ 
Set @varLogMsg = 'Payment Trailer Mapping' 
 
Declare @PaymentRecords Int 
Declare @PTotalAmount Decimal(12,2) 
 
Select 
 @PaymentRecords = COUNT(*) 
From DataIOGenericBAS 
Where mapJobID = @IntJobID 
 And mapRecordType = 'PAY' 
 
Select 
 @PTotalAmount = IsNull(Sum(Convert(Decimal(10,2), Field12)), 0) 
From DataIOGenericBAS 
Where mapJobID = @IntJobID 
 And mapRecordType = 'PAY' 
 And Field12 Is Not Null 
 
Declare @Pkey VarChar(30) 
 
Select @Pkey = Convert(VarChar, getdate(), 121) 
Select @Pkey = Replace(@key, '-','') 
Select @Pkey = Replace(@key, ' ','') 
Select @Pkey = Replace(@key, ':','') 
Select @Pkey = Replace(@key, '.','') 
 
Insert Into DataIOGenericBAS ( 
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
 Field3) 
Select 
 @IntJobID,       -- [mapJobID, 
 @IntJobRunLogID,     -- [mapJobRunLogID, 
 0,         -- [mapDirectionFlag, 
 @IntSystemID,      -- [mapSystemID, 
 @IntClientID,      -- [mapClientID, 
 'PAYTR',       -- [mapRecordType, 
 Null,        -- [mapActionCode, 
 Null,        -- [mapErrorCode, 
 @Pkey,        -- [KeyField1, 
 @Pkey,        -- [KeyField2, 
 @Pkey,        -- [KeyField3, 
 'TRAILER',       -- Record Type 
 @PaymentRecords,     -- Record Count 
 Convert(VarChar, @PTotalAmount)  -- Total Amount Paid 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
*/ 
/****************************************************************** 
 Formatting - Zero Padding 
*******************************************************************/ 
 
Set @varLogMsg = 'Formatting - Zero Padding' 
 
--Claim Records 
/* 
Update D 
Set Field9  = Case When Field9 Is Null Then '0' Else Field9 End, 
 Field31 = Case When Field31 Is Null Then '0' Else Field31 End, 
 Field32 = Case When Field32 Is Null Then '0' Else Field32 End, 
 Field34 = Case When Field34 Is Null Then '0' Else Field34 End 
From DataIOGenericBAS D 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
*/ 
Update D 
Set Field9 = Case 
     When Field9 Is Null Then Null 
     When Convert(MONEY, Field8) < 0 
     Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field8,2),'.',''),11),' ','0'),'-','0') 
     Else Replace(STR(Replace(Convert(MONEY,Field8,2),'.',''),12),' ','0') 
    End, 
 Field31 = Case 
     When Field31 Is Null Then Null 
     When Convert(MONEY, Field30) < 0 
     Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field30,2),'.',''),11),' ','0'),'-','0') 
     Else Replace(STR(Replace(Convert(MONEY,Field30,2),'.',''),12),' ','0') 
    End, 
 Field32 = Case 
     When Field32 Is Null Then Null 
     When Convert(MONEY, Field31) < 0 
     Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field31,2),'.',''),11),' ','0'),'-','0') 
     Else Replace(STR(Replace(Convert(MONEY,Field31,2),'.',''),12),' ','0') 
    End, 
 Field34 = Case 
     When Field34 Is Null Then Null 
     When Convert(MONEY, Field33) < 0 
     Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field33,2),'.',''),11),' ','0'),'-','0') 
     Else Replace(STR(Replace(Convert(MONEY,Field33,2),'.',''),12),' ','0') 
    End 
From DataIOGenericBAS_231 D 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 
--Payment Records 
Update D 
Set Field11 = Case When Field11 Is Null Then '0' Else Field11 End, 
 Field12 = Case When Field12 Is Null Then '0' Else Field12 End, 
 Field13 = Case When Field13 Is Null Then '0' Else Field13 End, 
 Field14 = Case When Field14 Is Null Then '0' Else Field14 End 
From DataIOGenericBAS_231 D 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'PAY' 
 
Update D 
 Set Field11 = Case 
      When Convert(MONEY, Field11) < 0 
      Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field11,2),'.',''),11),' ','0'),'-','0') 
      Else Replace(STR(Replace(Convert(MONEY,Field11,2),'.',''),12),' ','0') 
     End, 
  Field12 = Case 
      When Convert(MONEY, Field12) < 0 
      Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field12,2),'.',''),11),' ','0'),'-','0') 
      Else Replace(STR(Replace(Convert(MONEY,Field12,2),'.',''),12),' ','0') 
     End, 
  Field13 = Case 
      When Convert(MONEY, Field13) < 0 
      Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field13,2),'.',''),11),' ','0'),'-','0') 
      Else Replace(STR(Replace(Convert(MONEY,Field13,2),'.',''),12),' ','0') 
     End, 
  Field14 = Case 
      When Convert(MONEY, Field14) < 0 
      Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field14,2),'.',''),11),' ','0'),'-','0') 
      Else Replace(STR(Replace(Convert(MONEY,Field14,2),'.',''),12),' ','0') 
     End 
From DataIOGenericBAS_231 D 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'PAY' 
 
--Trailer Records 
Update D 
Set Field2 = Replace(STR(Replace(Convert(Int,Field2,2),'.',''),15),' ','0'), 
 Field3 = Case 
     When Convert(MONEY, Field3) < 0 
     Then '-' + Replace(Replace(STR(Replace(Convert(MONEY,Field3,2),'.',''),14),' ','0'),'-','0') 
     Else Replace(STR(Replace(Convert(MONEY,Field3,2),'.',''),15),' ','0') 
    End 
From DataIOGenericBAS_231 D 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType In ('PAYTR','CLMTR') 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Blank out Claim Fields not required until Customer Poject 2 
*******************************************************************/ 
/* 
QC#160750: 
Arsenault, Michelle M <c2mxp>, 9/6/2012: Client is making changes to the file layout. See attached layout dated 9/6/2012. 
Claim Level - client is breaking it into two projects. For project 1 only fields highlighted in yellow will provide data. 
     All other fields will be blank. Once they decide to move into project 2 then the other fields will be populated. 
Payment level - all fields will be populated according the the requirments. 
 
Since the code has been written already to update all of the fields, I've commented out the sections that update the unrequired fields and 
updated the unrequired fields in the claim file to blank.  Once the client is ready ro move to "Project 2" we can just uncomment these sections 
and remove the Blank out fields step. 
*/ 
 
Set @varLogMsg = 'Formatting - Blank out Claim Fields not required until Customer Poject 2' 
 
Update D 
 Set Field3 = replicate ('0',9), 
  Field4 = replicate ('0',8), 
  Field5 = replicate ('0',4), 
  Field6 = replicate ('0',11), 
  Field8 = replicate ('C',5), 
  Field9 = replicate ('0',12), 
  Field10 = replicate ('C',1), 
  Field11 = replicate ('0',10), 
  Field12 = replicate ('0',10), 
  Field15 = replicate ('0',10), 
  Field16 = replicate ('0',10), 
  Field17 = replicate ('0',10), 
  Field20 = replicate ('C',50), 
  Field21 = replicate ('C',40), 
  Field22 = replicate ('0',6), 
  Field23 = replicate ('0',10), 
  Field24 = replicate ('0',10), 
  Field25 = replicate ('0',10), 
  Field26 = replicate ('C',1), 
  Field27 = replicate ('C',1), 
  Field28 = replicate ('0',10), 
  Field29 = replicate ('0',10), 
  Field30 = replicate ('C',2), 
  Field31 = replicate ('0',12), 
  Field32 = replicate ('0',12), 
  Field34 = replicate ('0',12) 
From DataIOGenericBAS_231 D 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'CLM' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
/****************************************************************** 
 Blank out Paymernt Fields not required until Customer Poject 2 
*******************************************************************/ 
 
Set @varLogMsg = 'Formatting - Blank out Payment Fields not required until Customer Poject 2' 
 
Update D 
 Set Field1 = replicate ('C',5),    -- Type of Benefit 
  Field2 = replicate ('C',6),    -- Current Status 
  Field3 = replicate ('0',9),    -- SSN 
  Field4 = replicate ('0',10),    -- Date of Birth 
  Field5 = replicate ('C',1),    -- Gender 
  Field6 = replicate ('0',6),    -- Filler 
  Field7 = replicate ('0',9),    -- Claim Number 
  Field8 = replicate ('0',10),    -- Paid Date 
  Field9 = replicate ('0',10),    -- Pay From Date 
  Field10 = replicate ('0',10),    -- Pay Through Date 
  Field11 = replicate ('0',12),    -- Gross Benefit Amount 
  Field12 = replicate ('0',12),    -- Net Payment Amount 
  Field13 = replicate ('0',12),    -- Other Offsets 
  Field14 = replicate ('0',12),    -- SS Offsets 
  Field15 = replicate ('C',3)     -- Source 
From DataIOGenericBAS_231 D 
Where D.mapJobID = @IntJobID 
 And D.mapRecordType = 'PAY' 
 
Set @varLogMsg =  @varLogMsg + ' ' + Cast (@@RowCount As VarChar) 
Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
 If @@Error != 0 
Begin 
 Set @IntError = 1 
 Goto ErrorHandler 
End 
 
Return 
 
ERRORHANDLER: 
 --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)


 
 -- Store the Error Message In the var 
 Select @varMessage = 
 Case @IntError 
 When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.' 
 Else 'General Error at ' + Cast(@IntError as VarChar) 
 End 
 
 --ThIs will Raise the Error with the SP Name :: Error Message Set Above 
 Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'') 
 
/************************************************************************* 
Log Error And Conclude Job Logging to mapDataProcessorMonitor 
*************************************************************************/ 
 Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, 'Error', @varMessage, 0, 0 
 
 RaisError(@varMessage, 16, 1) 
 
 Return 
End 

go
dba.stagetodbo
go
