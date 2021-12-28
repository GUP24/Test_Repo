Create Procedure [dbo].[sp_JobLogic_MGM_Waiver] ( 
  @intClientID  as int, 
  @intJobID   as int, 
  @intSystemID  as int, 
  @intJobRunLogID  as int, 
  @intTestMode  as int, 
  @intAuditMode  as int, 
  @intTrackChanges as int) 
 
As 
Begin 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for the 
   MGM (Mass Group Marketing) Disability Waiver Report. 
 
Returns :   None 
 
Authors : Seamus Cunningham 25-Sept-2014 
 
History: QC# 196526 - Initial 
 
Notes: 
 
*******************************************************************/ 
 Declare @intError int 
 Declare @varMessage varchar(255) 
 Declare @varSPName varchar(50) 
 
 Declare @varStoredProc varchar(200) 
 Declare @varLogMsg varchar(500) 
 Declare @vcRegValue varchar(255) 
 Declare @RunDate DateTime 
 Declare @NextMonday DateTime 
 Declare @PeriodStartDate DateTime 
 Declare @PeriodEndDate DateTime 
 Declare @UpdateEndDT DateTime 
 
 /************************** 
 Declare @intClientID int 
 Declare @intJobID int 
 Declare @intJobRunLogID int 
 Declare @intTestMode int 
 Declare @intAuditMode int 
 Declare @intTrackChanges int 
 
 Set @intClientID = 22065 
 SET @intJobID = 3625 
 Set @intSystemID = 3 
 SET @intJobRunLogID = -1 
 SET @intTestMode = 1 
 SET @intAuditMode = 0 
 SET @intTrackChanges = 0 
 **************************/ 
 
 Set @varStoredProc = 'sp_JobLogic_MGM_Waiver' 
 Begin Try 
 /****************************************************************** 
 Set Run Date, Pay Period Begin Date & Pay Period End Dates 
 *******************************************************************/ 
  Set @varLogMsg = 'Set Run Date, Pay Period Begin Date & Pay Period End Dates' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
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
 
  Set @PeriodStartDate = DATEADD(mm, DATEDIFF(m,0,@RunDate) - 1,0) 
  Set @PeriodEndDate = DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,@RunDate),0)) 
 
  Set @UpdateEndDT = DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,@PeriodStartDate),0)) 
 
  Set @varLogMsg = 'RunDate: ' + CONVERT(VARCHAR(10),@runDate,110) + 
', StartDate: ' + CONVERT(VARCHAR(10),@PeriodStartDate,110) + 
       ', EndDate: ' + CONVERT(VARCHAR(10),@PeriodEndDate,110) 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 
/**************************************************************************************************************** 
Get Current Claim Status: 
Claims must be in a payable status or claim is closed in current Pay Period 
****************************************************************************************************************/ 
  Set @varLogMsg = 'Build temp table for Current Claim Status .' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
 Select Distinct * 
 Into #MGM_Waiver_CurrentClaimStatus 
 From 
(Select 
 ClaimId,ClaimStatusEventCode,ClaimStatusTypeCode,ClaimStatusReasonCode,ClaimStatusEffectiveDate,ExtractDate, 
 Row_Number () Over (Partition By ClaimId Order By ExtractDate Desc , EndRowDate Desc ) As Latest 
 From DataIOClaimStatus 
 Where mapJobID = @intJobID 
 -- Dont show latest record where ExtractDate > PeriodEndDate (Look for the next record) 
 AND NOT Convert (VarChar,ExtractDate,112) > @PeriodEndDate 
 -- Dont show latest record where CL & ADVPAY & ClaimStatusEffectiveDate > PeriodEndDate (Look for the next record) 
 AND NOT (ClaimStatusEventCode = 'CL' and ClaimStatusTypeCode = 'ADVPAY' AND Convert (VarChar,ClaimStatusEffectiveDate,112) > @PeriodEndDate) 
 -- Dont show latest record where CL & Muerr (Look for the next record) 
 AND NOT (ClaimStatusEventCode = 'CL' AND ClaimStatusTypeCode = 'Muerr') 
) As CS Where 
CS.Latest = 1 
AND ( 
-- Select all OPEN Events 
 (ClaimStatusEventCode = 'OP') 
OR 
-- Select all Close Events within the PeriodStartDate & PeriodEndDate 
 (ClaimStatusEventCode = 'CL' and ClaimStatusTypeCode <> 'ADVPAY' 
  AND Convert (VarChar,ExtractDate,112) <= @PeriodEndDate 
  AND Convert (VarChar,ExtractDate,112) >= @PeriodStartDate) 
OR 
 (ClaimStatusEventCode = 'CL' and ClaimStatusTypeCode = 'ADVPAY' 
  AND Convert (VarChar,ClaimStatusEffectiveDate,112) <= @PeriodEndDate 
  AND Convert (VarChar,ClaimStatusEffectiveDate,112) >= @PeriodStartDate) 
 ) 
 
 ALTER TABLE #MGM_Waiver_CurrentClaimStatus ALTER COLUMN ClaimID INT NOT NULL; 
 ALTER TABLE #MGM_Waiver_CurrentClaimStatus ADD PRIMARY KEY (ClaimID) 
 
  Set @varLogMsg = 'Temp table for Current Claim Status created.' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/*********************************************************************************/ 
-- Get most current LTDClaimCoverage Records 
/*********************************************************************************/ 
  -------------------------------------------------------------------- 
  Set @varLogMsg = 'Build temp table for Current LTD Claim Coverage .' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
  -------------------------------------------------------------------- 
Select  * 
 Into #MGM_Waiver_CurrentLTDClaimCoverage 
 From ( 
 Select 
   LTD.ClaimID, 
   LTD.mapJobID, 
   LTD.UserEliminationPeriodEndDate, 
   LTD.PlanEliminationPeriodEndDate, 
   LTD.ExtractDate, 
   LTD.EndRowDate, 
   Row_Number () Over (Partition By ClaimId Order By ExtractDate Desc , EndRowDate Desc ) As Latest 
  From 
   DataIOLTDClaimCoverage LTD 
 Where 
  mapJobID = @intJobID 
  AND Convert (VarChar,ExtractDate,112) <= @PeriodEndDate 
  And ClaimID in (Select ClaimID from #MGM_Waiver_CurrentClaimStatus) 
 )As CS Where 
 CS.Latest = 1 
 
 ALTER TABLE #MGM_Waiver_CurrentLTDClaimCoverage ADD PRIMARY KEY (ClaimID) 
  -------------------------------------------------------------------- 
  Set @varLogMsg = 'Temp table for Current LTD Claim Coverage created.' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
  -------------------------------------------------------------------- 
/********************************************************************************* 
Recurrent Start Date: 
IF ( ClaimStatus.ClaimStatusEventCode = 'OP' 
     AND ClaimStatus.ClaimStatusReasonCode = 'RECUR') 
Then  ClaimStatus.ClaimStatusEffectiveDate 
Else  Null 
------------------------------------------------------------- 
Note: If more than one 'RECUR' event, select the most recent. 
------------------------------------------------------------- 
*********************************************************************************/ 
 
 Select Distinct * 
 Into #MGM_Waiver_RSD 
 From 
(Select 
 ClaimId, 
 ClaimStatusEffectiveDate as Recurrent_Start_Date, 
 Row_Number () Over (Partition By ClaimId Order By ExtractDate Desc , EndRowDate Desc ) As Latest 
 From DataIOClaimStatus 
 Where mapJobID = @intJobID 
 AND Convert (VarChar,ExtractDate,112) <= @PeriodEndDate 
 AND (ClaimStatusEventCode = 'OP' and ClaimStatusReasonCode = 'RECUR') 
) As CS Where 
CS.Latest = 1 
 
ALTER TABLE #MGM_Waiver_RSD ALTER COLUMN ClaimID INT NOT NULL; 
ALTER TABLE #MGM_Waiver_RSD ADD PRIMARY KEY (ClaimID) 
 
/********************************************************************************* 
Disability Waiver Closure Date: 
 If claim is closed 
  AND TCDW021_CLM_STA.D_EFF_STA_CLM less than or equal to UPDATEENDDT 
  AND LASTPAYDT less than or equal to UPDATEENDDT then ENDDT 
*********************************************************************************/ 
  -------------------------------------------------------------------- 
  Set @varLogMsg = 'Build temp tables for Disability Waiver Closure Date.' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
  -------------------------------------------------------------------- 
 /**************************************************** 
 -- LASTPAYDT: 
  Maximum TCDW300_CLM_PYM.T_CRT_RCD_PYM_CLM 
 ================================================= 
  TCDW300_CLM_PYM -> DataIOClaimPayment 
  T_CRT_RCD_PYM_CLM -> ClaimPaymentRecordCreateTimestamp 
 ****************************************************/ 
 Select 
 CP.ClaimID, Max(CP.ClaimPaymentRecordCreateTimestamp) AS LASTPAYDT 
 Into #MGM_Waiver_Current_LPDT 
 From DataIOClaimPayment CP 
 where CP.ClaimID in (Select ClaimID from #MGM_Waiver_CurrentClaimStatus) 
 AND CP.mapJobID = @intJobID 
 AND Convert (VarChar,CP.ExtractDate,112) <= @PeriodEndDate 
 Group by CP.ClaimID 
 
 ALTER TABLE #MGM_Waiver_Current_LPDT ADD PRIMARY KEY (ClaimID) 
 
 /**************************************************** 
 -- UPDATEENDDT: 
  UPDATEENDDT = Last day of the most recently completed month. 
 --Select @PeriodEndDate 
 ****************************************************/ 
 
 /**************************************************** 
 ENDDT: 
  If TCDW021_CLM_STA.C_EVT_STA_CLM is ‘Cl’ 
  AND TCDW021_CLM_STA.C_TYP_STA_CLM is not ‘Muerr’ 
  then TCDW021_CLM_STA.D_EFF_STA_CLM otherwise Null 
  ================================================= 
  TCDW021_CLM_STA -> DataIOClaimStatus 
  C_EVT_STA_CLM -> ClaimStatusEventCode 
  C_TYP_STA_CLM -> ClaimStatusTypeCode 
  D_EFF_STA_CLM -> ClaimStatusEffectiveDate 
 
 ****************************************************/ 
 
 Select Distinct CS.ClaimID, Max(CS.ClaimStatusEffectiveDate) As ENDDT 
 Into #MGM_Waiver_EDT 
 From DataIOClaimStatus CS 
 Where 
  CS.mapJobID = @intJobID 
  AND CS.ClaimID in (Select ClaimID from #MGM_Waiver_CurrentClaimStatus) 
  AND CS.ClaimStatusEventCode = 'Cl' 
  AND CS.ClaimStatusTypeCode <> 'Muerr' 
  AND Convert (VarChar,CS.ExtractDate,112) <= @PeriodEndDate 
 
 Group by CS.ClaimID 
 
 ALTER TABLE #MGM_Waiver_EDT ALTER COLUMN ClaimID INTEGER NOT NULL 
 
 ALTER TABLE #MGM_Waiver_EDT ADD PRIMARY KEY (ClaimID) 
 
  -------------------------------------------------------------------- 
  Set @varLogMsg = 'Temp tables for Disability Waiver Closure Date created.' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
  -------------------------------------------------------------------- 
/**************************************************************************************************************** 
Disability Waiver Approval Date: 
 
 PAYSTARTDT = Maximum TCDW310_CLMPYMDTL.D_END + 1 day 
  when TCDW310_CLMPYMDTL.D_END < TCDW310_CLMPYMDTL.D_BGN otherwise use LTD Benefit Begin Date. 
 
 PAYENDDT = TCDW310_CLMPYMDTL.D_BGN   - 1 day 
 
 Minimum PAYSTARTDT + 90 days where difference of PAYENDDT and PAYSTARTDT + 1 day >= 90 
 ================================================= 
 TCDW310_CLMPYMDTL -> DataIOClaimPaymentDetail 
 D_END -> EndDate 
 D_BGN -> BeginDate 
****************************************************************************************************************/ 
  -------------------------------------------------------------------- 
  Set @varLogMsg = 'Build temp tables for Disability Waiver Approval Date.' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
  -------------------------------------------------------------------- 
-- PAYSTARTDT: 
SELECT Distinct 
 
  CPD.ClaimID, 
 
  Case When Max(LTD.UserEliminationPeriodEndDate) is not null Then 
  Max(DateAdd (dd,1,LTD.UserEliminationPeriodEndDate)) 
  Else 
  Max(DateAdd (dd,1,LTD.PlanEliminationPeriodEndDate)) 
  END AS LTD_Benefit_Begin_Date,  -- LTD Benefit Begin Date 
 
  Case When 
   Max(DateAdd (dd,-1,CPD.EndDate))  >= 
 
   DateAdd ( dd , 90, (Case When Max(LTD.UserEliminationPeriodEndDate) is not null Then 
   Max(DateAdd (dd,1,LTD.UserEliminationPeriodEndDate)) 
   Else 
   Max(DateAdd (dd,1,LTD.PlanEliminationPeriodEndDate)) 
   END)) 
 
 
  Then 
   DateAdd ( dd , 90, Case When Max(LTD.UserEliminationPeriodEndDate) is not null Then 
   Max(DateAdd (dd,1,LTD.UserEliminationPeriodEndDate)) 
   Else 
   Max(DateAdd (dd,1,LTD.PlanEliminationPeriodEndDate)) 
   END) 
  Else 
   null  -- LTD Benefit Begin Date 
  End As WaiverApprovalDate 
  --, 
 
  --Case When 
  -- Max(CPD.EndDate) < Min(CPD.BeginDate) Then 1 
  --Else 
  -- 2 
  --End As PAYSTARTDT 
Into #MGM_Waiver_DWAD 
FROM 
 DataIOClaimPaymentDetail CPD 
 
 Inner Join #MGM_Waiver_CurrentClaimStatus CCS 
 On CCS.ClaimID = CPD.ClaimID 
 
 Left Join #MGM_Waiver_CurrentLTDClaimCoverage LTD 
  ON LTD.ClaimID   = CPD.ClaimID 
  -- AND LTD.mapJobID = CPD.mapJobID 
 
WHERE 
 CPD.mapJobID = @intJobID 
 AND Convert (VarChar,CPD.ExtractDate,112) <= @PeriodEndDate 
 
Group by CPD.ClaimID 
  -------------------------------------------------------------------- 
  Set @varLogMsg = 'Temp tables for Disability Waiver Approval Date created.' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
  -------------------------------------------------------------------- 
/*********************************************************************************/ 
  -------------------------------------------------------------------- 
  Set @varLogMsg = 'Begin: Detail Record Mapping - 1' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
  -------------------------------------------------------------------- 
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
   Field15, 
   Field16, 
   Field17, 
   Field18, 
   Field19, 
   Field20 
   ) 
 
  Select Distinct 
    @intJobID,     -- mapJobID 
    @intJobRunLogID,   -- mapJobRunLogID 
    0,       -- mapDirectionFlag 
    @intSystemID,               -- mapSystemID 
    @intClientID,   -- mapClientID 
    'DT',      -- mapRecordType 
    NULL,      -- mapActionCode 
    NULL,      -- mapErrorCode 
    CL.ClaimID,     -- KeyField1 
    CL.ClaimID,     -- KeyField2 
    CL.ClaimID,     -- KeyField3 
 
 --------------------------------------------------------------------------------------------------------- 
-- Last Name, First Name 
 RTrim(RTrim (Me.NameLast) + ', ' + RTrim(Me.NameFirst) + ' '+ Me.NameMiddle)  As Claimant_Name,  -- Claimant_Name 
 --------------------------------------------------------------------------------------------------------- 
 -- BAS claim# 
RIGHT('000000000'+CAST(CL.ClaimId AS VARCHAR(9)),9),         -- Claim Number 
 --------------------------------------------------------------------------------------------------------- 
 -- No Dashes 
 Replace(Me.SSN,'-','') AS SSN,               -- SSN 
 --------------------------------------------------------------------------------------------------------- 
 -- Include leading 0’s so it is always an 8 digit number 
 IA.PolicyId,                   -- Policy # 
 --------------------------------------------------------------------------------------------------------- 
 -- Include leading 0’s so it is always a 4 digit number 
 IA.DivisionID,                   -- Division 
 --------------------------------------------------------------------------------------------------------- 
 -- '' as Division_Name, 
 RTRIM(PD.FirstDivisionName) + ' ' + RTRIM(PD.SecondDivisionName) as Division_Name,         -- Division Name 
 --------------------------------------------------------------------------------------------------------- 
 -- Last Name, First Name 
 RTRIM(CCS.NameLast) + ', ' + RTRIM(CCS.NameFirst) As Disability_Benefit_Specialist,  -- Disability Benefit Specialist 
 --------------------------------------------------------------------------------------------------------- 
 
 /**************************************************************************************************************** 
 If Disability Waiver Approval Date is not blank then use Disability Waiver Approval Date otherwise use CURRSTATDT 
 ****************************************************************************************************************/ 
 CONVERT(VARCHAR(10), 
 -- CURRSTATDT: 
 Case When DWAD.WaiverApprovalDate is not null then 
  DWAD.WaiverApprovalDate 
 Else 
  Case 
   WHEN M.OCICurrentStatus = 'Closed' 
 -- See: Get Current Claim Status 
 --   AND CS.ClaimStatusEventCode = 'Cl' 
 --   AND CS.ClaimStatusTypeCode <> 'Muerr' 
   THEN CS.ClaimStatusEffectiveDate 
 
   WHEN M.OCICurrentStatus = 'Open' 
    AND LTD.UserEliminationPeriodEndDate is not null 
   THEN DateAdd (dd,1,LTD.UserEliminationPeriodEndDate) 
 
   WHEN M.OCICurrentStatus = 'Open' 
    AND LTD.PlanEliminationPeriodEndDate is not null 
   THEN DateAdd (dd,1,LTD.PlanEliminationPeriodEndDate) 
 
   WHEN M.OCICurrentStatus = 'Open' Then CL.ClaimReceiveDate 
 
  Else 
   Null 
  End 
 End 
 
 ,101) As CurrentStatusDate,                -- Current Status Date 
 
 --*/NULL AS X___CURRSTATDT, 
 
 /**************************************************************************************************************** 
 Disability Waiver Status Reason: 
 
  If Disability Waiver Approval Date is not blank then ‘Approved’; 
  If Disability Waiver Approval Date is blank AND claim is open then ‘Pending’; 
  If Disability Waiver Approval Date is blank AND claim is closed then ‘Closed’ 
 
 ****************************************************************************************************************/ 
 --NULL AS X___WaiverStatusReason, 
 Case 
  WHEN DWAD.WaiverApprovalDate is not null Then 'Approved' 
  WHEN M.OCICurrentStatus = 'Closed' Then 'Closed' 
  WHEN M.OCICurrentStatus = 'Open' Then 'Pending' 
 End As WaiverStatusReason, 
 
 --------------------------------------------------------------------------------------------------------- 
 CONVERT(VARCHAR(10), 
 Case When LTD.UserEliminationPeriodEndDate is not null Then 
  DateAdd (dd,1,LTD.UserEliminationPeriodEndDate) 
  Else 
  DateAdd (dd,1,LTD.PlanEliminationPeriodEndDate) 
 END 
 ,101) AS LTD_Benefit_Begin_Date,  -- LTD Benefit Begin Date 
 --------------------------------------------------------------------------------------------------------- 
 
 /**************************************************************************************************************** 
 Disability Waiver Approval Date: 
 
  PAYSTARTDT = Maximum TCDW310_CLMPYMDTL.D_END + 1 day 
   when TCDW310_CLMPYMDTL.D_END < TCDW310_CLMPYMDTL.D_BGN otherwise use LTD Benefit Begin Date. 
 
  PAYENDDT = TCDW310_CLMPYMDTL.D_BGN   - 1 day 
 
  Minimum PAYSTARTDT + 90 days where difference of PAYENDDT and PAYSTARTDT + 1 day >= 90 
  ================================================= 
  TCDW310_CLMPYMDTL -> DataIOClaimPaymentDetail 
  D_END -> EndDate 
  D_BGN -> BeginDate 
 ****************************************************************************************************************/ 
 CONVERT(VARCHAR(10),DWAD.WaiverApprovalDate ,101) AS WaiverApprovalDate, 
-- NULL X___WaiverApprovalDate, 
 --------------------------------------------------------------------------------------------------------- 
 
 Case 
  WHEN RSD.Recurrent_Start_Date is not Null Then 'Y' 
 Else Null End as Recurrent_Claim,            -- Recurrent Claim 
 --------------------------------------------------------------------------------------------------------- 
 CONVERT(VARCHAR(10),RSD.Recurrent_Start_Date,101) AS Recurrent_Start_Date,  -- Recurrect Start Date 
 --------------------------------------------------------------------------------------------------------- 
 CONVERT(VARCHAR(10), 
 Case 
  When 
   M.OCICurrentStatus = 'Closed' 
   And CS.ClaimStatusEffectiveDate <= @PeriodEndDate 
   AND LPDT.LASTPAYDT <= @PeriodEndDate 
  Then EDT.ENDDT 
  Else Null 
 End 
 ,101) As WaiverClosureDate,        -- Disability Waiver Closure Date 
 
 --------------------------------------------------------------------------------------------------------- 
 RTrim(ME.Address1), -- NULL As Address1 ,         -- Address 1 
 RTrim(ME.Address2), -- NULL As Address2,         -- Address 2 
 RTrim(ME.City),  -- NULL As City,          -- City 
 RTrim(ME.State),  -- NULL As 'State',          -- State 
 RTrim(ME.Zip),   -- NULL As Zip,           -- Zip 
 
 Null As ChangeIndicator        -- Change Indicator 
 
  From 
 
 DataIOClaim CL 
 
 Inner Join #MGM_Waiver_CurrentClaimStatus CS 
  ON CL.ClaimID = CS.ClaimID 
 
 Inner Join DataIOMember ME 
  On  ME.mapJobId = CL.mapJobId 
  And ME.MemberID = CL.SubscriberID    -- Index on ME.MemberID 
 
 Inner Join DataIOClaimPaymentDetail CPD 
  ON CL.ClaimID   = CPD.ClaimID 
  AND CL.mapJobID = CPD.mapJobID 
  AND Convert (VarChar,CPD.ExtractDate,112) <= @PeriodEndDate 
 
  Inner Join #MGM_Waiver_CurrentLTDClaimCoverage LTD 
  ON LTD.ClaimID = CL.ClaimID 
  AND LTD.mapJobID = CL.mapJobID 
 
    Inner Join carOCIBASClaimStatusMapping M 
  On  CS.ClaimStatusEventCode  = M.BASEventCode 
  And CS.ClaimStatusTypeCode   = M.BASTypeCode 
  And CS.ClaimStatusReasonCode = M.BASReasonCode 
 
 Inner Join #MGM_Waiver_DWAD DWAD 
  On CL.ClaimID = DWAD.ClaimID 
 
 Left Join DataIOIndividualAgreement IA 
  On CL.ClaimID = IA.ClaimID 
  And CL.mapJobID = IA.mapJobID 
 
 Left Join DataIOMember CCS 
  ON CCS.LoginUserName = CL.UserID 
  AND CCS.mapJobID  = CL.mapJobID 
 
 Left Join #MGM_Waiver_RSD RSD 
  On CL.ClaimID = RSD.ClaimID 
 
 Left Join #MGM_Waiver_Current_LPDT LPDT 
  On CL.ClaimID = LPDT.ClaimID 
 
 Left Join #MGM_Waiver_EDT EDT 
  On CL.ClaimID = EDT.ClaimID 
 
  Left Join DataIOPolicyDivision PD 
 ON IA.PolicyID = PD.PolicyID 
 AND IA.DivisionID = PD.DivisionID 
 AND IA.mapJobID = PD.mapJobID 
 
  Where  CL.mapjobId = @intJobID 
  -------------------------------------------------------------------- 
  Set @varLogMsg = 'Complete: Detail Record Mapping - 1' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
  -------------------------------------------------------------------- 
 Drop Table #MGM_Waiver_RSD 
 Drop Table #MGM_Waiver_Current_LPDT 
 Drop Table #MGM_Waiver_EDT 
 Drop Table #MGM_Waiver_DWAD 
 Drop Table #MGM_Waiver_CurrentLTDClaimCoverage 
 
 /************************************************************************* 
 Error Out Closed record that were not open in the previous month 
 *************************************************************************/ 
  -------------------------------------------------------------------- 
  Set @varLogMsg = 'Error Out Closed records.' 
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
  -------------------------------------------------------------------- 
 Select  * 
 Into #MGM_Waiver_PrevousClaimStatusClosed 
 From 
(Select 
 ClaimId,ClaimStatusEventCode,ClaimStatusTypeCode,ClaimStatusReasonCode,ClaimStatusEffectiveDate,ExtractDate, 
 Row_Number () Over (Partition By ClaimId Order By ExtractDate Desc , EndRowDate Desc ) As Latest 
 From DataIOClaimStatus 
 Where mapJobID = @intJobID 
 -- Dont show latest record where ExtractDate > PeriodEndDate (Look for the next record) 
 AND NOT Convert (VarChar,ExtractDate,112) > @UpdateEndDT 
 -- Dont show latest record where CL & ADVPAY & ClaimStatusEffectiveDate > PeriodEndDate (Look for the next record) 
 AND NOT (ClaimStatusEventCode = 'CL' and ClaimStatusTypeCode = 'ADVPAY' AND Convert (VarChar,ClaimStatusEffectiveDate,112) > @UpdateEndDT) 
 -- Dont show latest record where CL & Muerr (Look for the next record) 
 AND NOT (ClaimStatusEventCode = 'CL' AND ClaimStatusTypeCode = 'Muerr') 
) As CS 
 Where CS.Latest = 1 
 AND CS.ClaimID in (Select ClaimID from #MGM_Waiver_CurrentClaimStatus Where ClaimStatusEventCode = 'CL') 
 AND( 
 (CS.ClaimStatusEventCode = 'CL' and ClaimStatusTypeCode <> 'ADVPAY' 
  AND Convert (VarChar,ExtractDate,112) <= @UpdateEndDT) 
 OR 
 (CS.ClaimStatusEventCode = 'CL' and ClaimStatusTypeCode = 'ADVPAY' 
  AND Convert (VarChar,ClaimStatusEffectiveDate,112) <= @UpdateEndDT) 
 ) 
 
 ALTER TABLE #MGM_Waiver_PrevousClaimStatusClosed ALTER COLUMN ClaimID INT NOT NULL; 
 ALTER TABLE #MGM_Waiver_PrevousClaimStatusClosed ADD PRIMARY KEY (ClaimID) 
 
-------------------------------------------------------------------- 
 Update DataIOGenericBAS set mapErrorCode = 901 
 Where mapJobID = @intJobID AND 
 KeyField1 in (Select ClaimID from #MGM_Waiver_PrevousClaimStatusClosed) 
-------------------------------------------------------------------- 
 
Drop Table #MGM_Waiver_PrevousClaimStatusClosed 
Drop Table #MGM_Waiver_CurrentClaimStatus 
 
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
