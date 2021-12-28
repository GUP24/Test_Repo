Create Procedure stage.sp_TCS_JobLogic_Starbucks_Claim ( 
	@IntClientID as Int, 
	@IntJobID as Int, 
	@IntSystemID as Int, 
	@IntJobRunLogID as Int, 
	@IntTestMode as Int, 
	@IntAuditMode as Int, 
	@IntTrackChanges as Int) 

As Begin

	/****************************************************************** 
	Purpose : This Proc will run logic for Starbucks Claim File (Job Id: 2987)

	Returns : None

	Authors : Sean Macklin	20-May-2013

	History:

	Notes:

	*******************************************************************/

	Declare @IntError Int
	Declare @varMessage VarChar(255)
	Declare @varSPName VarChar(50)
	Declare @varStoredProc VarChar(200)
	Declare @varLogMsg VarChar(500)
	Declare @vcRegValue VarChar(255)

	Declare @dteRunDate DateTime
	Declare @iClaimRowCount Int

	/*
	Declare @IntClientID Int
	Declare @IntJobID Int
	Declare @IntJobRunLogID Int
	Declare @IntTestMode Int
	Declare @IntAuditMode Int
	Declare @IntTrackChanges Int
	Declare @IntSystemID Int

	Set @IntClientID = 22031
	Set @IntJobID = 2987
	Set @IntJobRunLogID = 999 
	Set @IntTestMode = 1 
	Set @IntAuditMode = 0 
	Set @IntTrackChanges = 1 
	Set @IntSystemID = 3 

	Exec sp_TCS_JobLogic_Starbucks_Claim 
		@IntClientID, 
		@IntJobID, 
		@IntSystemID, 
		@IntJobRunLogID, 
		@IntTestMode, 
		@IntAuditMode, 
		@IntTrackChanges 
	*/ 

	Set @varStoredProc = 'sp_TCS_JobLogic_Starbucks_Claim'

	Begin Try

	/****************************************************************** 
	Set Run Date 
	******************************************************************/ 
	Set @varLogMsg = 'Set Run Date' 

	Exec sp_mapGetDBRegValue @IntClientID,
							 @IntJobID,
							 'JobRunDate',
							 @vcRegValue Output

	If (@vcRegValue IS NULL Or ISDATE(@vcRegValue) = 0) 
	Begin 
		Set @dteRunDate = GetDate() 
	End 
	Else 
	Begin 
		Set @dteRunDate = Convert(DateTime, @vcRegValue) 
	End 

	Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/***************************************************************************************************** 
	First add the Header Record 
	******************************************************************************************************/ 

	Set @varLogMsg = 'Add the Header Record ' 

	Insert Into DataIOGeneric_1 ( 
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
		Field4) 
	Select Distinct 
		@IntJobID,
		@IntJobRunLogID,
		0,
		@IntSystemID,
		@IntClientID,
		'H',
		'H',
		'H',
		'H',
		'H',
		Replace(Convert(VarChar(20),GETDATE(),101),'/',''),
		'04012004',
		Replace(Convert(VarChar(20),GETDATE(),101),'/','')

	Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/***************************************************************************************************************************** 
	Create a Temp Table And store the Claim Info 
	*****************************************************************************************************************************/ 

	Set @varLogMsg = 'Create Temp Table And store the Component details For each Claim'; 

	Select Distinct 
		C.ClaimID, 
		C.MemberID, 
		Rtrim(PAYEE.ComponentCode) As 'ComponentCode', 
		PAYEE.ComponentAmount, 
		Replace(Convert(VarChar(20),PAYEE.BeginDate,101),'/','') As 'BeginDate', 
		Replace(Convert(VarChar(20),PAYEE.EndDate,101),'/','') As 'EndDate', 
		Convert(VarChar(20),PAYEE.BeginDate,112) As 'BeginDateY', 
		Convert(VarChar(20),PAYEE.EndDate,112) As 'EndDateY', 
		Row_Number() Over(Partition By C.ClaimID Order By PAYEE.BeginDate) As 'RowNumber' 
	Into #Claims 
	From DataIOClaim C 
	Inner Join DataIOComponentPayee PAYEE On PAYEE.mapJobID =C.mapJobID And C.ClaimID =PAYEE.ClaimID 
	Where  
		C.mapJobID = @IntJobID 

	Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/***************************************************************************************************************************** 
	Create a Temp Table And store the Payment Info 
	*****************************************************************************************************************************/ 

	Set @varLogMsg = 'Create Temp Table And store the Component details For each Payment'; 

	Select Distinct 
		CP.ClaimID, 
		CP.ClaimPaymentID, 
		CP.MemberID, 
		Rtrim(CPD.ComponentCode) As 'ComponentCode', 
		CPD.ComponentAmount, 
		Replace(Convert(VarChar(20),CPD.BeginDate,101),'/','') As 'BeginDate', 
		Replace(Convert(VarChar(20),CPD.EndDate,101),'/','') As 'EndDate', 
		CPD.EndDate as 'EndDateNoFormat', 
		Row_Number() Over(Partition By CP.ClaimPaymentID Order By CPD.BeginDate) As 'RowNumber' 
	Into #Payments 
	From DataIOClaimPayment CP 
	Inner Join DataIOClaimPaymentDetail CPD
		On	CPD.mapJobID = CP.mapJobID
		And CPD.ClaimID = CP.ClaimID
		And CPD.ClaimPaymentID = CP.ClaimPaymentID 
	Where  
		CP.mapJobID = @IntJobID 

	Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/***************************************************************************************************************************** 
	 Add the Claim Records
	*****************************************************************************************************************************/ 

	Set @varLogMsg = 'Add the Claim Records'; 

	Insert Into DataIOGeneric_1 (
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
		Field38,
		Field39,
		Field40,
		Field41,
		Field42,
		Field43,
		Field44,
		Field45,
		Field46,
		Field47,
		Field48,
		Field49,
		Field50,
		Field51,
		Field52,
		Field53,
		Field54,
		Field55,
		Field56,
		Field57,
		Field58,
		Field59,
		Field60,
		Field61,
		Field62,
		Field63,
		Field64,
		Field65,
		Field66,
		Field67,
		Field68,
		Field69,
		Field70,
		Field71,
		Field72,
		Field73,
		Field74,
		Field75,
		Field76,
		Field77,
		Field78,
		Field79,
		Field80,
		Field81,
		Field82)
	Select Distinct 
		@IntJobID,
		@IntJobRunLogID,
		0,
		@IntSystemID,
		@IntClientID,
		'CL',
		CL.ClaimID,
		CL.ClaimID,
		CL.ClaimID,
		CL.ClaimID,
		Rtrim(ME.NameLast),
		Rtrim(ME.NameMiddle),
		Rtrim(ME.NameFirst),
		Rtrim(EEINF.EmployeeID),
		ME.SSN,
		Rtrim(ME.Address1),
		Rtrim(ME.Address2),Rtrim(ME.City),
		Rtrim(ME.State),
		Rtrim(ME.Zip),
		Replace(Convert(VarChar(20),CL.ClaimReceiveDate,101),'/',''),
		Replace(Convert(VarChar(20),ME.BirthDate,101),'/',''),
		Replace(Convert(VarChar(20),ICI.EmployeeHireDate,101),'/',''),
		ME.GenderCode,
		Replace(Convert(VarChar(20),CI.LastWorkDate,101),'/',''),
		Replace(Convert(VarChar(20),IsNull(IsNull(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate),
		(Select MAX(EndDateNoFormat) From #Payments Where ClaimID=CL.ClaimID And ComponentCode='EP')),101),'/',''),
		Replace(Convert(VarChar(20),CI.DisabilityBeginDate,101),'/',''),
		CI.PrimaryDiagnosisCode,
		IA.DivisionID,
		M.OCICurrentStatus,
		Case 
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'Claim Withdrawn' Then 'Compensable - Claim Withdrawn'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'Claim Withdrawn - Non-Compensable' Then 'Non-Compensable - Claim Withdrawn'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'Death' Then 'Compensable - Death'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'Maximum Benefits' Then 'Compensable - Maximum Benefit'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'No Longer Disabled' Then 'Compensable - No Longer Disabled'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'Not Eligible' Then 'Compensable - Not Eligible'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'Not Eligible - Non-Compensable' Then 'Non-Compensable - Not Eligible'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'Pre-existing Condition' Then 'Non-Compensable - Pre-existing Condition'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'Required Info Not Provided - Non-Compensable' Then 'Non-Compensable - Required Info Not Provided'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'Required Information Not Provided' Then 'Compensable - Required Information Not Provided'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'RTW - Own ER' Then 'Compensable - RTW - Own ER'
			When M.OCICurrentStatus = 'Closed' And M.OCIStatusReason = 'RTW - Own ER - Non-Compensable' Then 'Non-Compensable - RTW - Own ER'
			When M.OCICurrentStatus = 'Open' And M.OCIStatusReason = 'Decision Pending' Then 'Decision Pending'
			When M.OCICurrentStatus = 'Open' And M.OCIStatusReason = 'Maximum Benefits' Then 'Approved - Maximum Benefit'
			When M.OCICurrentStatus = 'Open' And M.OCIStatusReason = 'Payment In Process' Then 'Approved - Payment In Process'
			When M.OCICurrentStatus = 'Open' And M.OCIStatusReason = 'RTW - Own ER' Then 'Approved - RTW - Own ER'
			Else M.OCIStatusReason
		End,
		Replace(Convert(VarChar(20),CS.RowCreateDate,101),'/',''),
		Null,
		Replace(Convert(VarChar(20),CI.DisabilityCertifyEndDate,101),'/',''),
		COMP1.ComponentCode,
		COMP1.ComponentAmount,
		COMP1.BeginDate,
		COMP1.EndDate,
		COMP2.ComponentCode,
		COMP2.ComponentAmount,
		COMP2.BeginDate,
		COMP2.EndDate,
		COMP3.ComponentCode,
		COMP3.ComponentAmount,
		COMP3.BeginDate,
		COMP3.EndDate,
		COMP4.ComponentCode,
		COMP4.ComponentAmount,
		COMP4.BeginDate,
		COMP4.EndDate,
		COMP5.ComponentCode,
		COMP5.ComponentAmount,
		COMP5.BeginDate,
		COMP5.EndDate,
		COMP6.ComponentCode,
		COMP6.ComponentAmount,
		COMP6.BeginDate,
		COMP6.EndDate,
		COMP7.ComponentCode,
		COMP7.ComponentAmount,
		COMP7.BeginDate,
		COMP7.EndDate,
		COMP8.ComponentCode,
		COMP8.ComponentAmount,
		COMP8.BeginDate,
		COMP8.EndDate,
		COMP9.ComponentCode,
		COMP9.ComponentAmount,
		COMP9.BeginDate,
		COMP9.EndDate,
		COMP10.ComponentCode,
		COMP10.ComponentAmount,
		COMP10.BeginDate,
		COMP10.EndDate,
		COMP11.ComponentCode,
		COMP11.ComponentAmount,
		COMP11.BeginDate,
		COMP11.EndDate,
		COMP12.ComponentCode,
		COMP12.ComponentAmount,
		COMP12.BeginDate,
		COMP12.EndDate,
		COMP13.ComponentCode,
		COMP13.ComponentAmount,
		COMP13.BeginDate,
		COMP13.EndDate,
		COMP14.ComponentCode,
		COMP14.ComponentAmount,
		COMP14.BeginDate,
		COMP14.EndDate,
		Case When STD.PlanEarningsAmount = 1 Then 0 Else STD.PlanEarningsAmount End		 -- Earning	
	From DataIOClaim CL 
	Left Join DataIOMember ME
		On	ME.MemberID = CL.MemberID
		And ME.mapJobID = @IntJobID 
	Left Join DataIOIndividualAgreement IA
		On	CL.ClaimID = IA.ClaimID
		And IA.mapJobID = @IntJobID
	Left Join DataIOClaimantInfo CI
		On	CL.ClaimID = CI.ClaimID
		And CI.mapJobID = @IntJobID 
	Left Join DataIOInsuredClaimInfo ICI
		On	CL.ClaimID = ICI.ClaimID
		And ICI.mapJobID = @IntJobID 
	Left Join DataIOSTDClaimCoverage STD
		On	CL.ClaimID = STD.ClaimID
		And STD.mapJobID = @IntJobID 
	Left Join DataIOClaimStatus CS
		On	CL.ClaimID = CS.ClaimID
		And CS.mapJobID = @IntJobID
		And CS.BeginRowDate = (Select Max (BeginRowDate) From DataIOClaimStatus Where ClaimId = CS.ClaimID And mapJobId = CS.mapJobID) 
	Left Join carOCIBASClaimStatusMapping M 
		On	M.BASEventCode = CS.ClaimStatusEventCode 
		And M.BASTypeCode = CS.ClaimStatusTypeCode 
		And M.BASReasonCode = CS.ClaimStatusReasonCode 
	Left Join FMLEmployeeTaxPayer TX
		On	TX.mapJobID= @IntJobID
		And TX.TaxPayerID = Replace(ME.SSN,'-','')
		And TX.TaxPayerIDType='SSN' 
		And TX.UpdateDate = (Select Max(UpdateDate) From FMLEmployeeTaxPayer Where  mapJobID= @IntJobID And TaxPayerID = TX.TaxPayerID And TaxPayerIDType='SSN') 
	Left Join FMLEmployeeAddress ADR
		On	ADR.mapJobID = @IntJobID
		And ADR.PartyID = TX.PartyID
		And ADR.AddressType='Work Address' 
		And BeginDate = (Select Max(BeginDate) From FMLEmployeeAddress Where  mapJobID= @IntJobID And PartyID = ADR.PartyID And AddressType='Work Address') 
	Left Join FMLEmployeeEmploymentInfo EEINF
		On	EEINF.mapJobID= @IntJobID
		And EEINF.PartyID = TX.PartyID 
		AND EEINF.UpdateDate = (Select Max(UpdateDate) From FMLEmployeeEmploymentInfo Where  mapJobID= @IntJobID And PartyID = EEINF.PartyID) 
	Left Join #Claims COMP1
		On	CL.ClaimID = COMP1.ClaimID
		And COMP1.RowNumber = 1 
	Left Join #Claims COMP2
		On	CL.ClaimID = COMP2.ClaimID
		And COMP2.RowNumber = 2 
	Left Join #Claims COMP3
		On	CL.ClaimID = COMP3.ClaimID
		And COMP3.RowNumber = 3 
	Left Join #Claims COMP4
		On	CL.ClaimID = COMP4.ClaimID
		And COMP4.RowNumber = 4 
	Left Join #Claims COMP5
		On	CL.ClaimID = COMP5.ClaimID
		And COMP5.RowNumber = 5 
	Left Join #Claims COMP6
		On	CL.ClaimID = COMP6.ClaimID
		And COMP6.RowNumber = 6 
	Left Join #Claims COMP7
		On	CL.ClaimID = COMP7.ClaimID
		And COMP7.RowNumber = 7 
	Left Join #Claims COMP8
		On	CL.ClaimID = COMP8.ClaimID
		And COMP8.RowNumber = 8 
	Left Join #Claims COMP9
		On	CL.ClaimID = COMP9.ClaimID
		And COMP9.RowNumber = 9 
	Left Join #Claims COMP10
		On	CL.ClaimID = COMP10.ClaimID
		And COMP10.RowNumber = 10 
	Left Join #Claims COMP11
		On	CL.ClaimID = COMP11.ClaimID
		And COMP11.RowNumber = 11 
	Left Join #Claims COMP12
		On	CL.ClaimID = COMP12.ClaimID
		And COMP12.RowNumber = 12 
	Left Join #Claims COMP13
		On	CL.ClaimID = COMP13.ClaimID
		And COMP13.RowNumber = 13 
	Left Join #Claims COMP14
		On	CL.ClaimID = COMP14.ClaimID
		And COMP14.RowNumber = 14 
	Where  CL.mapJobID = @IntJobID 

	Set @iClaimRowCount=@@ROWCOUNT 

	Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 
	 
	/***************************************************************************************************************************** 
	Add the Payment History Records
	*****************************************************************************************************************************/ 
	 
	Set @varLogMsg = 'Add the Payment History Records'; 
	 
	Insert Into DataIOGeneric_1 ( 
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
		Field38,
		Field39,
		Field40,
		Field41,
		Field42,
		Field43,
		Field44,
		Field45,
		Field46,
		Field47,
		Field48,
		Field49,
		Field50,
		Field51,
		Field52,
		Field53,
		Field54,
		Field55,
		Field56,
		Field57,
		Field58,
		Field59,
		Field60,
		Field61,
		Field62,
		Field63,
		Field64,
		Field65,
		Field66)
	Select Distinct
		@IntJobID,
		@IntJobRunLogID,
		0,
		@IntSystemID,
		@IntClientID,
		'PY',
		CP.ClaimID,
		CP.ClaimPaymentID,
		CP.ClaimPaymentID,
		CP.ClaimID,
		M.OCICurrentStatus,
		Rtrim(EEINF.EmployeeID),
		Replace(Convert(VarChar(20),CS.RowCreateDate,101),'/',''),
		ME.SSN,
		Replace(Convert(VarChar(20),CPS.BatchCycleDate,101),'/',''),
		Replace(Convert(VarChar(20),CP.PaymentPeriodBeginDate,101),'/',''),
		Replace(Convert(VarChar(20),CP.PaymentPeriodEndDate,101),'/',''),
		(Select SUM(ComponentAmount) From DataIOClaimPaymentDetail Where  ClaimPaymentID=CP.ClaimPaymentID And ComponentCode IN ('BB','PBB','RBB','MIN') And mapJobID=@IntJobID),
		CP.ClaimPaymentAmount,
		PAY1.ComponentCode,
		PAY1.ComponentAmount,
		PAY1.BeginDate,
		PAY1.EndDate,
		PAY2.ComponentCode,
		PAY2.ComponentAmount,
		PAY2.BeginDate,
		PAY2.EndDate,
		PAY3.ComponentCode,
		PAY3.ComponentAmount,
		PAY3.BeginDate,
		PAY3.EndDate,
		PAY4.ComponentCode,
		PAY4.ComponentAmount,
		PAY4.BeginDate,
		PAY4.EndDate,
		PAY5.ComponentCode,
		PAY5.ComponentAmount,
		PAY5.BeginDate,
		PAY5.EndDate,
		PAY6.ComponentCode,
		PAY6.ComponentAmount,
		PAY6.BeginDate,
		PAY6.EndDate,
		PAY7.ComponentCode,
		PAY7.ComponentAmount,
		PAY7.BeginDate,
		PAY7.EndDate,
		PAY8.ComponentCode,
		PAY8.ComponentAmount,
		PAY8.BeginDate,
		PAY8.EndDate,
		PAY9.ComponentCode,
		PAY9.ComponentAmount,
		PAY9.BeginDate,
		PAY9.EndDate,
		PAY10.ComponentCode,
		PAY10.ComponentAmount,
		PAY10.BeginDate,
		PAY10.EndDate,
		PAY11.ComponentCode,
		PAY11.ComponentAmount,
		PAY11.BeginDate,
		PAY11.EndDate,
		PAY12.ComponentCode,
		PAY12.ComponentAmount,
		PAY12.BeginDate,
		PAY12.EndDate,
		PAY13.ComponentCode,
		PAY13.ComponentAmount,
		PAY13.BeginDate,
		PAY13.EndDate,
		PAY14.ComponentCode,
		PAY14.ComponentAmount,
		PAY14.BeginDate,
		PAY14.EndDate
	From DataIOClaimPayment CP 
	Left Join DataIOMember ME
		On	ME.MemberID=CP.MemberID
		And ME.mapJobID=@IntJobID 
	Left Join DataIOClaimPaymentStatus CPS
		On	CP.ClaimPaymentID = CPS.ClaimPaymentID
		And CPS.mapJobID = @IntJobID
		And CPS.BeginRowDate =(Select MAX(BeginRowDate) From DataIOClaimPaymentStatus Where  ClaimPaymentId=CPS.ClaimPaymentId And mapJobId = CPS.mapJobID) 
	Left Join DataIOClaimStatus CS
		On	CP.ClaimID=CS.ClaimID
		And CS.mapJobID=@IntJobID
		And CS.BeginRowDate =(Select MAX(BeginRowDate) From DataIOClaimStatus Where  ClaimId=CS.ClaimID And mapJobId = CS.mapJobID) 
	Left Join carOCIBASClaimStatusMapping M 
		On	M.BASEventCode = CS.ClaimStatusEventCode 
		And M.BASTypeCode = CS.ClaimStatusTypeCode 
		And M.BASReasonCode = CS.ClaimStatusReasonCode 
	Left Join FMLEmployeeTaxPayer TX
		On	TX.mapJobID= @IntJobID
		And TX.TaxPayerID = Replace(ME.SSN,'-','') And TX.TaxPayerIDType='SSN' 
		And TX.UpdateDate = (Select MAX(UpdateDate) From FMLEmployeeTaxPayer Where  mapJobID= @IntJobID And TaxPayerID = TX.TaxPayerID And TaxPayerIDType='SSN' ) 
	Left Join FMLEmployeeEmploymentInfo EEINF
		On	EEINF.mapJobID= @IntJobID
		And EEINF.PartyID = TX.PartyID 
		And EEINF.UpdateDate = (Select MAX(UpdateDate) From FMLEmployeeEmploymentInfo Where  mapJobID= @IntJobID And PartyID = EEINF.PartyID ) 
	Left Join #Payments PAY1
		On	CP.ClaimPaymentID = PAY1.ClaimPaymentID
		And PAY1.RowNumber = 1 
	Left Join #Payments PAY2
		On	CP.ClaimPaymentID = PAY2.ClaimPaymentID
		And PAY2.RowNumber = 2 
	Left Join #Payments PAY3
		On	CP.ClaimPaymentID = PAY3.ClaimPaymentID
		And PAY3.RowNumber = 3 
	Left Join #Payments PAY4
		On	CP.ClaimPaymentID = PAY4.ClaimPaymentID
		And PAY4.RowNumber = 4 
	Left Join #Payments PAY5
		On	CP.ClaimPaymentID = PAY5.ClaimPaymentID
		And PAY5.RowNumber = 5 
	Left Join #Payments PAY6
		On	CP.ClaimPaymentID = PAY6.ClaimPaymentID
		And PAY6.RowNumber = 6 
	Left Join #Payments PAY7
		On	CP.ClaimPaymentID = PAY7.ClaimPaymentID
		And PAY7.RowNumber = 7 
	Left Join #Payments PAY8
		On	CP.ClaimPaymentID = PAY8.ClaimPaymentID
		And PAY8.RowNumber = 8 
	Left Join #Payments PAY9
		On	CP.ClaimPaymentID = PAY9.ClaimPaymentID
		And PAY9.RowNumber = 9 
	Left Join #Payments PAY10
		On	CP.ClaimPaymentID = PAY10.ClaimPaymentID
		And PAY10.RowNumber = 10 
	Left Join #Payments PAY11
		On	CP.ClaimPaymentID = PAY11.ClaimPaymentID
		And PAY11.RowNumber = 11 
	Left Join #Payments PAY12
		On	CP.ClaimPaymentID = PAY12.ClaimPaymentID
		And PAY12.RowNumber = 12 
	Left Join #Payments PAY13
		On	CP.ClaimPaymentID = PAY13.ClaimPaymentID
		And PAY13.RowNumber = 13 
	Left Join #Payments PAY14
		On	CP.ClaimPaymentID = PAY14.ClaimPaymentID
		And PAY14.RowNumber = 14 
	Where  CP.mapJobID = @IntJobID 

	Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Drop Table #Claims 
	Drop Table #Payments 

	/***************************************************************************************************** 
	Add the Trailer Record For The Claims File 
	******************************************************************************************************/ 

	Set @varLogMsg = 'Add the Trailer Record For The Claims File'; 
	 
	Insert Into DataIOGeneric_1 ( 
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
		Field2) 
	Select Distinct 
		@IntJobID,
		@IntJobRunLogID,
		0,
		@IntSystemID,
		@IntClientID,
		'TCL',
		'TCL',
		'T',
		'T',
		'T',
		IsNull(@iClaimRowCount,0)

	 Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/***************************************************************************************************** 
	Add the Trailer Record For The Payments File 
	******************************************************************************************************/ 

	Set @varLogMsg = 'Add the Trailer Record For The Payments File'; 

	Insert Into DataIOGeneric_1 ( 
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
		Field6)
	Select Distinct 
		@IntJobID,
		@IntJobRunLogID,
		0,
		@IntSystemID,
		@IntClientID,
		'TPY',
		'TPY',
		'T',
		'T',
		IsNull((Select Count(*) From DataIOGeneric_1 Where  mapJobID = @IntJobID And mapRecordType='PY'),0) + 2,
		(Select Sum(IsNull(Cast(Field10 As Decimal(12,2)),0)) From DataIOGeneric_1 Where  mapJobID = @IntJobID And mapRecordType='PY'),
		'10012012',
		Replace(Convert(VarChar(20),GetDate(),101),'/',''),
		NULL,
		'T'

	Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varStoredProc, @varLogMsg 

	End Try
	 
	Begin Catch
	 
	--Get the SP Name 
	Select @varSPName = object_name(@@procid) 

	-- Store the Error Message in the var 
	Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as VarChar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as VarChar) 
	 
	--This will Raise the Error with the SP Name :: Error Message Set Above 
	Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'') 

	/************************************************************************* 
	Log Error And Conclude Job Logging to mapDataProcessorMonitor 
	*************************************************************************/ 
	Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, 'Error', @varMessage, 0,0 

	RAISERROR(@varMessage, 16, 1) 

	End Catch

	Return
	 
End


go
dba.stagetodbo
go
