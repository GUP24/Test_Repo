Create Procedure stage.sp_TCS_JobLogic_Ally_FMLA_Payroll
						(
							@intClientID		as int,
							@intJobID			as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

	/******************************************************************
	Purpose	:	This Proc will run job-specific logic for Ally

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	16-Dec-2013

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varStoredProc			varchar(200)
	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)  
	Declare @RunDate				DateTime
	Declare	@sRunDate				VarChar(8)
	Declare	@iRunLogId				Int
	Declare @key					varchar(30)  
	Declare @RecCount				Int;

	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22043
		SET		@intJobID 			= 2678
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varStoredProc	= OBJECT_NAME(@@PROCID)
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

		Set @runDate =	Case
							When datepart (dw,@runDate) = 2 Then DateAdd (dd,-3,@runDate)
							Else DateAdd (dd,-1,@runDate)
						End

		Set @sRunDate = Convert (VarChar(8),@RunDate,112) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build Linked Claim List - Table
		*******************************************************************/
		Set @varLogMsg = 'Build Linked Claim List - Table'

		Create Table #TmpDataIOFMLEventSTDClaim (
			mapJobId Int,
			EventId Int,
			ClaimId Int,
			CreateDate DateTime)

		Create Index Idx On #TmpDataIOFMLEventSTDClaim (mapJobId, ClaimId)
		Create Index Idx2 On #TmpDataIOFMLEventSTDClaim (mapJobId, EventId)
		
		Insert Into #TmpDataIOFMLEventSTDClaim (
			mapJobId,
			EventId,
			ClaimId,
			CreateDate)
		Select
			mapJobId,
			EventId,
			ClaimId,
			CreateDate
		From DataIOFMLEventSTDClaim STD
		Where STD.mapJobId = @intJobId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Linked Claim List - LastWorkDate
		*******************************************************************/
		Set @varLogMsg = 'Build Linked Claim List - LastWorkDate'

		Insert Into #TmpDataIOFMLEventSTDClaim (
			mapJobId,
			EventId,
			ClaimId,
			CreateDate)
		Select Distinct
			CL.mapJobId,
			Ev.EventID,
			CL.ClaimID,
			GetDate ()
		From DataIOClaim Cl
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Inner Join DataIOMember ME
			On	ME.SubscriberID = CL.SubscriberID
			And ME.mapJobID = CL.mapJobID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = CLI.mapJobID
			And EMP.TaxPayerID = Replace (Me.SSN,'-','')
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobID = CLI.mapJobID
			And Ev.EmployeePartyID = EMP.PartyID
			And ABS (DateDiff (day,CLI.LastWorkDate,Ev.LastWorkDate)) < 7
		Left Join DataIOFMLEventSTDClaim STDE
			On STDE.mapJobId = CL.mapJobId
			And STDE.EventId = Ev.EventId
-----------------------------------------------------------------------
		Left Join DataIOClaim Cl2
			On CL2.mapJobId = CL.mapJobId
			And CL2.ClaimId = STDE.ClaimId
-----------------------------------------------------------------------
		Left Join DataIOFMLEventSTDClaim STDC
			On STDC.mapJobId = CL.mapJobId
			And STDC.ClaimId = CL.ClaimId
		Where CL.mapJobID = @intJobID
			And Ev.EventId = (Select Max (Ev2.EVentId)
								From DataIOClaim Cl2
								Inner Join DataIOClaimantInfo CLI2
									On	CLI2.SubscriberID = CL2.SubscriberID
									And CLI2.ClaimID = CL2.ClaimID
									And CLI2.mapJobID = CL2.mapJobID
								Inner Join DataIOMember ME2
									On	ME2.SubscriberID = CL2.SubscriberID
									And ME2.mapJobID = CL2.mapJobID
								Inner Join DataIOFMLEmployee Emp2
									On	Emp2.mapJobID = CLI2.mapJobID
									And EMP2.TaxPayerID = Replace (Me2.SSN,'-','')
								Inner Join DataIOFMLEvent Ev2
									On	Ev2.mapJobID = CLI2.mapJobID
									And Ev2.EmployeePartyID = EMP2.PartyID
									And ABS (DateDiff (day,CLI2.LastWorkDate,Ev2.LastWorkDate)) < 7
								Where CL2.ClaimId = CL.ClaimId
								and CL2.mapJobID = @intJobID)
			And STDC.ClaimId Is Null
--			And STDE.EventId Is Null
			And CL2.ClaimId Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/******************************************************************
		Build PLP Dates File
		*******************************************************************/
		Set @varLogMsg = 'Build PLP Dates File'

		Select
			AH.KeyField1,
			AH.Field9,
			Row_Number() Over ( Partition By AH.KeyField1 Order By AH.mapDataChangeDate Desc) As Latest,
			AH.Field2,
			AH.Field8,
			CL.AdminAreaCode,
			AH.Field49
		Into #TmpPLPDates
		From ArchiveDataIOGenericFMLAHistory AH
		Left Join DataIOClaim Cl
			On	CL.mapJobId = AH.mapJobID
			And	CL.ClaimId = AH.KeyField1
		Where	AH.mapJobId = @intJobID
			And AH.KeyField3 = 'PLP'
			And AH.mapActionCode In ('N','C')
			And AH.mapErrorCode Is Null
			And isnull (CL.AdminAreaCode,'SIS') In ('SIS','STD')
		Set @RecCount = @@RowCount
		
		Insert Into #TmpPLPDates
		Select
			AH.KeyField1,
			AH.Field9,
			Row_Number() Over ( Partition By AH.KeyField1 Order By AH.mapDataChangeDate Desc) As Latest,
			AH.Field2,
			AH.Field8,
			CL.AdminAreaCode,
			AH.Field49
		From ArchiveDataIOGenericFMLAHistory AH
		Left Join #TmpPLPDates T
			On T.KeyField1 = AH.KeyField1
		Left Join DataIOClaim Cl
			On	CL.mapJobId = AH.mapJobID
			And	CL.ClaimId = AH.KeyField1
		Where	AH.mapJobId = @intJobID
			And AH.KeyField3 = 'PLP'
			And AH.mapActionCode In ('N','C')
			And IsNull (AH.mapErrorCode,98) = 98
			And T.KeyField1 Is Null
			And isnull (CL.AdminAreaCode,'SIS') In ('SIS','STD')
		Set @RecCount = @RecCount  + @@RowCount

		Insert Into #TmpPLPDates
		Select
			AH.KeyField1,
			AH.Field9,
			Row_Number() Over ( Partition By AH.KeyField1 Order By AH.mapDataChangeDate Desc) As Latest,
			AH.Field2,
			AH.Field8,
			CL.AdminAreaCode,
			AH.Field49
		From ArchiveDataIOGenericFMLAHistory AH
		Left Join DataIOClaim Cl
			On	CL.mapJobId = AH.mapJobID
			And	CL.ClaimId = AH.KeyField1
			And isnull (CL.AdminAreaCode,'SIS') Not In ('SIS','STD')
		Left Join #TmpPLPDates T2
			On T2.Field2 = AH.Field2
			And T2.Field8 = AH.Field8
			And T2.Field49 > AH.Field49			
			And T2.KeyField1 <> AH.KeyField1
		Where	AH.mapJobId = @intJobID
			And AH.KeyField3 = 'PLP'
			And AH.mapActionCode In ('N','C')
			And AH.mapErrorCode Is Null
			And isnull (CL.AdminAreaCode,'SIS') Not In ('SIS','STD')
			And T2.KeyField1 Is Null
		Set @RecCount = @RecCount  + @@RowCount

		Insert Into #TmpPLPDates
		Select Distinct
			AH.KeyField1,
			AH.Field9,
			Row_Number() Over ( Partition By AH.KeyField1 Order By AH.mapDataChangeDate Desc) As Latest,
			AH.Field2,
			AH.Field8,
			CL.AdminAreaCode,
			AH.Field49
		From ArchiveDataIOGenericFMLAHistory AH
		Left Join #TmpPLPDates T
			On T.KeyField1 = AH.KeyField1
		Left Join #TmpPLPDates T2
			On T2.Field2 = AH.Field2
			And T2.Field8 = AH.Field8
			And T2.Field49 > AH.Field49			
			And T2.KeyField1 <> AH.KeyField1
		Left Join DataIOClaim Cl
			On	CL.mapJobId = AH.mapJobID
			And	CL.ClaimId = AH.KeyField1
			And isnull (CL.AdminAreaCode,'SIS') Not In ('SIS','STD')
		Where	AH.mapJobId = @intJobID
			And AH.KeyField3 = 'PLP'
			And AH.mapActionCode In ('N','C')
			And IsNull (AH.mapErrorCode,98) = 98
			And isnull (CL.AdminAreaCode,'SIS') Not In ('SIS','STD')
			And T.KeyField1 Is Null
			And T2.KeyField1 Is Null
		Set @RecCount = @RecCount  + @@RowCount

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RecCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build RFL Dates File
		*******************************************************************/
		Set @varLogMsg = 'Build RFL Dates File'

		Select
			KeyField1,
			Cast (Stuff (stuff(Field9,3,0,'/'),6,0,'/') As DateTime) As 'RTWDate',
			Row_Number() Over ( Partition By KeyField1 Order By mapDataChangeDate Desc) As Latest
		Into #TmpRFL
		From ArchiveDataIOGenericFMLAHistory
		Where	mapjobid = @intJobID
			And Keyfield2 = 'RFL'
			And Keyfield3 = 'RFL'
			And mapActionCode In ('N','C')
			And mapErrorCode Is Null
			And mapArchiveBeginLogID <= @iRunLogId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Build RFL/CLS Dates File
		*******************************************************************/
		Set @varLogMsg = 'Build RFL/CLS Dates File'

		Select
			KeyField1,
			KeyField3,
			Cast (Stuff (stuff(Field9,3,0,'/'),6,0,'/') As DateTime) As 'RTWDate',
			Row_Number() Over ( Partition By KeyField1 Order By mapDataChangeDate Desc) As Latest
		Into #TmpRFLCLS
		From ArchiveDataIOGenericFMLAHistory
		Where	mapjobid = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And KeyField3 In ('RFL','CLS')
			And mapActionCode In ('N','C')
			And mapErrorCode Is Null
			And mapArchiveBeginLogID <= @iRunLogId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		/******************************************************************
		Build LTD Claim List
		*******************************************************************/
		Set @varLogMsg = 'Build LTD Claim List'

		Select Distinct
			CL.ClaimID,
			Ev.EventID
		Into #TmpLTDClaims
		From DataIOClaim Cl
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
		Inner Join DataIOMember ME
			On	ME.SubscriberID = CL.SubscriberID
			And ME.mapJobID = CL.mapJobID
		Left Join DataIOFMLEventSTDClaim STD
			On STD.mapJobID = Cl.mapJobID
			And STD.ClaimID = CL.ClaimID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = CLI.mapJobID
			And EMP.TaxPayerID = Replace (Me.SSN,'-','')
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobID = CLI.mapJobID
			And Ev.EmployeePartyID = EMP.PartyID
			And ABS (DateDiff (day,CLI.LastWorkDate,Ev.LastWorkDate)) < 7
		Where CL.mapJobID = @intJobID
			And CL.AdminAreaCode = 'LTD'
			And STD.ClaimID Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************  
		  Header Record Mapping  
		*******************************************************************/  
		Set @varLogMsg = 'Header Record Mapping'   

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
			Field4)
		Select Distinct
			@intJobID,														-- mapJobID  
			@intJobRunLogID,												-- mapJobRunLogID  
			0,																-- mapDirectionFlag  
			@intSystemID,													-- mapSystemID  
			@intClientID,													-- mapClientID  
			'HD',															-- mapRecordType  
			NULL,															-- mapActionCode  
			NULL,															-- mapErrorCode  
			@key,															-- KeyField1  
			@key,															-- KeyField2  
			@key,															-- KeyField3
			'H',															-- RecordType
			Replace (Convert(VarChar(10), @RunDate, 101),'/',''),			-- Create Date
			Replace (Convert(VarChar(10), @RunDate, 101),'/',''),			-- Reporting Begin Date
			Replace (Convert(VarChar(10), @RunDate, 101),'/','')			-- Reporting End Date

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
			
		/******************************************************************
		 Detail Record Mapping - LOA - PLP
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - LOA - PLP'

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
			Field8,
			Field9,
			Field10,
			Field30,
			Field42,
			Field52,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			Case When C.AdminAreaCode In ('LTD','SIL') Then 'PLA' Else 'LOA' End,												-- KeyField2
			'PLP',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'L',																												-- Employee Status 
			Case When C.AdminAreaCode In ('LTD','SIL') Then 'PLA' Else 'LOA' End,												-- Action
			Case
				When IP.EligibilityGroupLabelCode In ('005','006','007','008') Then 'PPR'
				When IP.EligibilityGroupLabelCode = '009' Then 'PCL'
				Else 'PLP'
			End,																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			Case When C.AdminAreaCode In ('SIS','STD') Then
				Case 
					When CP.ClaimID is Not Null Then Replace (Convert(VarChar(10), CP.BeginDate ,101),'/','')
					Else Replace (Convert(VarChar(10), DateAdd (Day,1,Coalesce(C.LastPaymentEndDate,CLI.DisabilityCertifyEndDate,CLI.LastWorkDate)), 101),'/','')
				End
			Else
				Case
					When C.LastPaymentEndDate Is Not Null Then Replace (Convert (VarChar(10),DateAdd (Day,1,C.LastPaymentEndDate),101),'/','')
					When IsNull (LTD.UserEliminationPeriodEndDate, LTD.PlanEliminationPeriodEndDate) Is Null Then Replace (Convert (VarChar(10),IsNull (DateAdd (Day,1,STD.UserEliminationPeriodEndDate),DateAdd (Day,1, STD.PlanEliminationPeriodEndDate)),101),'/','')
					Else Replace (Convert (VarChar(10),IsNull (DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)),101),'/','')
				End
			End,																												-- Effective Date of the Action/Action Reason

			C.ClaimId,
			Convert (VarChar,CS.EndRowDate, 109),
			Case 
				When CP.ClaimID is Not Null Then 'NPP'
			End,
			C.AdminAreaCode,
			@varLogMsg
		From DataIOClaim C
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID  
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
			And (   (CS.ClaimStatusEventCode = 'NT' And CS.ClaimStatusReasonCode	<> 'FUTCLM')
				 or (CS.ClaimStatusEventCode = 'OP' And CS.ClaimStatusTypeCode = 'DECPEN')
				 or (CS.ClaimStatusEventCode = 'OP' And CS.ClaimStatusTypeCode = 'RLREV')
				 or (CS.ClaimStatusEventCode = 'NT' And CS.ClaimStatusReasonCode = 'FUTCLM'
					 And Exists (Select * From DataIOClaimStatus CS2
									Where CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID  
									And Convert(VarChar, CS2.BeginRowDate,112) > Convert(VarChar, CS.EndRowDate,112)
									And CS2.ClaimStatusTypeCode = 'PAYINP')))
			And CS.BeginRowDate = (Select min (BeginRowDate)
									From DataIOClaimStatus CS2
									Where CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID  
									And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate
									And Convert(VarChar, CS2.EndRowDate,112)>= @srundate
									And (   (CS2.ClaimStatusEventCode = 'NT' And CS2.ClaimStatusReasonCode	<> 'FUTCLM')
										 or (CS2.ClaimStatusEventCode = 'OP' And CS2.ClaimStatusTypeCode = 'DECPEN')
										 or (CS2.ClaimStatusEventCode = 'OP' And CS2.ClaimStatusTypeCode = 'RLREV')
										 or (CS2.ClaimStatusEventCode = 'NT' And CS2.ClaimStatusReasonCode = 'FUTCLM'
											 And Exists (Select * From DataIOClaimStatus CS3
															Where CS3.ClaimId = C.ClaimId
															And	CS3.mapJobId = C.mapJobID  
															And Convert(VarChar, CS3.BeginRowDate,112) > Convert(VarChar, CS2.EndRowDate,112)
															And CS3.ClaimStatusTypeCode = 'PAYINP'))))
			And Not Exists (Select * From DataIOClaimStatus CS2
									Where CS2.ClaimId = CS.ClaimId
									And	CS2.mapJobId = CS.mapJobID  
									And Convert(VarChar, CS2.BeginRowDate,112) = Convert(VarChar, CS.EndRowDate,112)
									And CS2.ClaimStatusTypeCode = 'MUERR')
		Left Outer Join DataIOClaimPaymentDetail CP
			On  CP.mapJobID = C.mapJobID
			And CP.ClaimID = C.ClaimId
			And CP.ComponentCode = 'NPP'
			And Convert(VarChar, CP.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CP.EndRowDate,112)>= @srundate
			And DateDiff (dd,CP.BeginRowDate, @RunDate) < 5
			And CP.mapRecordId = (Select Top 1 CP2.mapRecordID
								  From DataIOClaimPaymentDetail CP2
								  Where CP2.mapJobID = C.mapJobID
									And CP2.ClaimID = C.ClaimId
									And CP2.ComponentCode = 'NPP'
									And Convert(VarChar, CP2.BeginRowDate,112)<= @srundate
									And Convert(VarChar, CP2.EndRowDate,112)>= @srundate
									And DateDiff (dd,CP2.BeginRowDate, @RunDate) < 5
								  Order By CP2.BeginRowDate Desc)
		Inner Join DataIOMember ME
			On	C.SubscriberID = ME.SubscriberID
			And C.mapJobID = ME.mapJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On	C.ClaimID = CLI.ClaimID   
			And C.mapJobID = CLI.mapJobID  
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Left Join DataIOLTDClaimCoverage LTD
			On	LTD.mapJobID = C.mapJobID
			And	LTD.SubscriberID = C.SubscriberID
			And LTD.ClaimID = C.ClaimID
		Left Outer Join DataIOSTDClaimCoverage STD
			On	STD.SubscriberID = C.SubscriberID
			And STD.ClaimID = C.ClaimID
			And STD.mapJobID = C.mapJobID
		Where C.mapJobID = @intJobID
			And C.AdminAreaCode In ('SIS','STD','LTD','SIL')
			And (CS.ClaimID Is Not Null or CP.ClaimID Is Not Null)
			And Not Exists (Select * From DataIOClaimPaymentDetail CPRBB
						Where C.ClaimID  = CPRBB.ClaimID
							And C.mapJobID = CPRBB.mapJobID
							And CPRBB.ComponentCode In ('RBB','PBB')
							And Convert(VarChar, CPRBB.BeginDate,112)<= Convert(VarChar,Case When CP.ClaimID is Not Null Then CP.BeginDate Else DateAdd (Day,1,Coalesce(C.LastPaymentEndDate,CLI.DisabilityCertifyEndDate,CLI.LastWorkDate)) End ,112)
							And Convert(VarChar, CPRBB.EndDate,112)>= Convert(VarChar,Case When CP.ClaimID is Not Null Then CP.BeginDate Else DateAdd (Day,1,Coalesce(C.LastPaymentEndDate,CLI.DisabilityCertifyEndDate,CLI.LastWorkDate)) End ,112))
			And Not Exists (Select * From DataIOClaimStatus CS2
						Where C.ClaimID  = CS2.ClaimID
							And C.mapJobID = CS2.mapJobID
							And CS2.ClaimStatusEventCode = 'CL'
							And CS2.ClaimStatusTypeCode = 'TERM'
							And Convert (VarChar,CS2.BeginRowDate,112) = Convert (VarChar,CS.EndRowDate,112)
							And Convert (VarChar,CS.BeginRowDate,112) = Convert (VarChar,CS.EndRowDate,112)
							And CS.ClaimStatusEventCode = 'OP'
							And CS.ClaimStatusTypeCode = 'DECPEN')
			And CP.ClaimID is Null -- Exclude 'NPP'
			And Case When C.AdminAreaCode In ('SIS','STD') Then
				Case 
					When CP.ClaimID is Not Null Then Replace (Convert(VarChar(10), CP.BeginDate ,101),'/','')
					Else Replace (Convert(VarChar(10), DateAdd (Day,1,Coalesce(C.LastPaymentEndDate,CLI.DisabilityCertifyEndDate,CLI.LastWorkDate)), 101),'/','')
				End
			Else
				Case
					When C.LastPaymentEndDate Is Not Null Then Replace (Convert (VarChar(10),DateAdd (Day,1,C.LastPaymentEndDate),101),'/','')
					When IsNull (LTD.UserEliminationPeriodEndDate, LTD.PlanEliminationPeriodEndDate) Is Null Then Replace (Convert (VarChar(10),IsNull (DateAdd (Day,1,STD.UserEliminationPeriodEndDate),DateAdd (Day,1, STD.PlanEliminationPeriodEndDate)),101),'/','')
					Else Replace (Convert (VarChar(10),IsNull (DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)),101),'/','')
				End
			End Is Not Null
							
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - LOA - STD,DIS
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - LOA - STD,DIS'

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
			Field8,
			Field9,
			Field10,
			field30,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			'LOA',																												-- KeyField2
			IsNull (CP.ActionReason,'STD'),																						-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'L',																												-- Employee Status 
			'LOA',																												-- Action
			Case
				When CP.ActionReason In ('DIS') Then 'DIS'
				When CP.ActionReason In ('WKC') Then 'WKC'
				When IP.EligibilityGroupLabelCode In ('005','006','007','008') Then 'PAR'
				When IP.EligibilityGroupLabelCode = '009' Then 'CGR'
				Else 'STD'
			End,																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			Case
				When Exists (Select * From DataIOClaimStatus CS2 
								Where CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID  
									And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate
									And CS2.BeginRowDate < CS.BeginRowDate
									And CS2.ClaimStatusTypeCode = 'TERM') Then Replace (Convert(VarChar(10),DateAdd (dd,1,dbo.mapMaxDate (CPDNPP.EndDate,CPay.PaymentPeriodEndDate)), 101),'/','')
				When Cs4.ClaimID Is Null Then Replace (Convert(VarChar(10),CLI.DisabilityBeginDate, 101),'/','')
				Else Coalesce (--PLP.Field9,
								Replace (Convert(VarChar(10),DateAdd(dd,1,(Select Max (CPD.EndDate)
															  From DataIOClaimPaymentDetail CPD  
															  Where	CPD.mapJobID = C.mapJobId
																And CPD.ClaimId = C.ClaimId
																And CPD.ComponentCode In ('NPP'))) , 101),'/',''),
PLP.Field9,
								Replace (Convert(VarChar(10),CPay.PaymentPeriodBeginDate , 101),'/',''))

			End,																												-- Effective Date of the Action/Action Reason
			C.ClaimId,
			Convert (VarChar,CS.EndRowDate, 109),
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID  
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate	
			And CS.BeginRowDate = (Select min (BeginRowDate)
									From DataIOClaimStatus CS2
									Where CS2.ClaimId = C.ClaimId
									And	CS2.mapJobId = C.mapJobID  
									And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate
									And Convert(VarChar, CS2.EndRowDate,112)>= @srundate
									And CS2.ClaimStatusTypeCode = 'PAYINP')
		Inner Join DataIOMember ME
				On C.SubscriberID = ME.SubscriberID
				And C.mapJobID = ME.mapJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On C.ClaimID = CLI.ClaimID   
			And C.mapJobID = CLI.mapJobID  
		Left Join (Select
						CP2.mapJobID,
						CP2.ClaimID,
						Right (Max (Case
							When CP2.ComponentCode In ('ESTWC', 'WCP', 'WCT') Then '3WKC'
							When CP2.ComponentCode In ('ESTSD', 'SD') Then '2DIS'
							Else '1STD'
						End),3) As ActionReason,
						Max (CP2.ComponentCode) As ComponentCode
					From DataIOComponentPayee CP2
					Where	Convert(VarChar, CP2.BeginDate,112)<= @srundate
						And Convert(VarChar, CP2.EndDate,112)>= @srundate
						And CP2.ComponentCode Not In ('RBB','PBB')
					Group By CP2.mapJobID, CP2.ClaimID) CP
			On	C.ClaimID  = CP.ClaimID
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
		Left outer Join (Select 
							CS3.ClaimId,
							Min (CS3.BeginRowDate) As CSEffectiveDate
						From DataIOClaimStatus CS3
						Where	CS3.mapJobID = @intJobID
							And CS3.ClaimStatusTypeCode = 'PAYINP'
							And CS3.BeginRowDate >= (Select Max (CS2.BeginRowDate)
													From DataIOClaimStatus CS2
													Where	CS2.mapJobID = CS3.mapJobId
														And (   CS2.ClaimStatusEventCode = 'NT'
															 or (CS2.ClaimStatusEventCode = 'OP' And CS2.ClaimStatusTypeCode = 'DECPEN'))
														And CS2.ClaimId = CS3.ClaimId
														And Convert(VarChar, CS2.BeginRowDate,112) < @srundate
														And CS2.BeginRowDate >= (Select Max (CS5.BeginRowDate)
																				From DataIOClaimStatus CS5
																				Where	CS5.mapJobID = CS2.mapJobId
																					And CS5.ClaimStatusTypeCode = 'PAYINP'
																					And CS5.ClaimId = CS2.ClaimId
																					And CS5.BeginRowDate <= CS2.BeginRowDate))
						Group By CS3.ClaimId) CS4
			On CS4.ClaimID = C.ClaimId
		Left Join DataIOComponentPayee CPD
			On	CPD.mapJobID = C.mapJobID
			And CPD.ClaimID = C.ClaimId
			And CPD.ComponentCode = 'NPP'
			And Convert(VarChar, CPD.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CPD.EndRowDate,112)>= @srundate
			And CPD.mapRecordId = (Select Top 1 CP2.mapRecordID
								  From DataIOComponentPayee CP2
								  Where CP2.mapJobID = C.mapJobID
									And CP2.ClaimID = C.ClaimId
									And CP2.ComponentCode = 'NPP'
									And Convert(VarChar, CP2.BeginRowDate,112)<= @srundate
									And Convert(VarChar, CP2.EndRowDate,112)>= @srundate
								  Order By CP2.BeginRowDate Desc)

		Left Outer Join #TmpPLPDates PLP
			On PLP.KeyField1 = C.ClaimID
			And PLP.Latest = 1
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Left Join DataIOClaimPaymentDetail CPDNPP
			On	CPDNPP.mapJobID = C.mapJobID
			And CPDNPP.ClaimID = C.ClaimId
			And CPDNPP.ComponentCode = 'NPP'
			And Convert(VarChar, CPDNPP.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CPDNPP.EndRowDate,112)>= @srundate
			And CPDNPP.EndDate = (Select Top 1 CPDNPP2.EndDate
								  From DataIOClaimPaymentDetail CPDNPP2
								  Where CPDNPP2.mapJobID = C.mapJobID
									And CPDNPP2.ClaimID = C.ClaimId
									And CPDNPP2.ComponentCode = 'NPP'
									And Convert(VarChar, CPDNPP2.BeginRowDate,112)<= @srundate
									And Convert(VarChar, CPDNPP2.EndRowDate,112)>= @srundate
								  Order By CPDNPP2.BeginRowDate Desc)
		Where C.mapJobID = @intJobID
			And CS.ClaimStatusTypeCode = 'PAYINP'
			And C.AdminAreaCode In ('SIS','STD')
			and IsNull (CP.ComponentCode,'') Not In ('RBB','PBB')
			And CPD.ClaimID Is Null
			And Not Exists (Select * From DataIOClaimStatus CS2
						Where C.ClaimID  = CS2.ClaimID
							And C.mapJobID = CS2.mapJobID
							And CS2.ClaimStatusEventCode = 'OP'
							And CS2.ClaimStatusTypeCode = 'DECPEN'
							And Convert (VarChar,CS2.EndRowDate,112) = Convert (VarChar,CS.EndRowDate,112)
							And Convert (VarChar,CS2.BeginRowDate,112) = Convert (VarChar,CS2.EndRowDate,112))
			And Cast (Stuff (Stuff(Case
										When Exists (Select * From DataIOClaimStatus CS2 
														Where CS2.ClaimId = C.ClaimId
															And	CS2.mapJobId = C.mapJobID  
															And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate
															And CS2.ClaimStatusTypeCode = 'TERM') Then Replace (Convert(VarChar(10),DateAdd (dd,1,CPay.PaymentPeriodEndDate), 101),'/','')
										When Cs4.ClaimID Is Null Then Replace (Convert(VarChar(10),CLI.DisabilityBeginDate, 101),'/','')
										Else Coalesce (	PLP.Field9,
														Replace (Convert(VarChar(10),DateAdd(dd,1,(Select Max (CPD.EndDate)
																					  From DataIOClaimPaymentDetail CPD  
																					  Where	CPD.mapJobID = C.mapJobId
																						And CPD.ClaimId = C.ClaimId
																						And CPD.ComponentCode In ('NPP'))) , 101),'/',''),
														Replace (Convert(VarChar(10),CPay.PaymentPeriodBeginDate , 101),'/',''))
									End, 3, 0, '-'),6,0,'-') As Datetime) < CLI.DisabilityCertifyEndDate
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Update DO	Set 
			DO.Field9 = Replace (Convert(VarChar(10),DateAdd (dd,1,CPRBB.EndDate), 101),'/','')
		From DataIOGenericFMLA DO
		Inner Join DataIOComponentPayee CPRBB
			On	DO.KeyField1   = CPRBB.ClaimID
			And DO.mapJobID = CPRBB.mapJobID                                                                                                     
			And CPRBB.ComponentCode In ('RBB','PBB')
			And CPRBB.BeginDate <= Cast (Stuff (stuff(DO.Field9,3,0,'/'),6,0,'/') As DateTime) 
			And CPRBB.EndDate > =Cast (Stuff (stuff(DO.Field9,3,0,'/'),6,0,'/') As DateTime) 
		Where DO.mapJobID = @intJobID
			And DO.KeyField2 = 'LOA'
			And Do.KeyField3 In  ('DIS','STD')

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - LOA - STD NPP
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - LOA - STD NPP'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			'NPP',																												-- KeyField2
			Case
				When CP2.ComponentCode In ('ESTSD', 'SD') Then 'DIS'
				When CP2.ComponentCode In ('ESTWC', 'WCP', 'WCT') Then 'WKC'
				Else 'STD'
			End,																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'L',																												-- Employee Status 
			'LOA',																												-- Action
			Case
				When CP2.ComponentCode In ('ESTSD', 'SD') Then 'DIS'
				When CP2.ComponentCode In ('ESTWC', 'WCP', 'WCT') Then 'WKC'
				When IP.EligibilityGroupLabelCode In ('005','006','007','008') Then 'PAR'
				When IP.EligibilityGroupLabelCode = '009' Then 'CGR'
				Else 'STD'
			End,																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			Replace (Convert(VarChar(10), DateAdd (dd,1,CP.EndDate),101),'/',''),
			C.ClaimId,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOMember ME
				On C.SubscriberID = ME.SubscriberID
				And C.mapJobID = ME.mapJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On	C.ClaimID = CLI.ClaimID   
			And C.mapJobID = CLI.mapJobID  
		Inner Join DataIOComponentPayee CP
			On CP.mapJobID = C.mapJobID
			And CP.ClaimID = C.ClaimId
			And CP.ComponentCode = 'NPP'
			And Convert(VarChar, CP.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CP.EndRowDate,112)>= @srundate
			And CP.EndDate = (Select Top 1 CP2.EndDate
								  From DataIOComponentPayee CP2
								  Where CP2.mapJobID = C.mapJobID
									And CP2.ClaimID = C.ClaimId
									And CP2.ComponentCode = 'NPP'
									And Convert(VarChar, CP2.BeginRowDate,112)<= @srundate
									And Convert(VarChar, CP2.EndRowDate,112)>= @srundate
								  Order By CP2.EndDate Desc)
		Left Join DataIOComponentPayee CP2
			On	CP2.mapJobID = C.mapJobID
			And CP2.ClaimID = C.ClaimId
			And CP2.ComponentCode In ('ESTSD', 'SD','ESTWC', 'WCP', 'WCT')
			And Convert(VarChar, CP2.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CP2.EndRowDate,112)>= @srundate
			And CP2.mapRecordId = (Select Top 1 CP3.mapRecordID
								  From DataIOComponentPayee CP3
								  Where CP3.mapJobID = CP2.mapJobID
									And CP3.ClaimID = CP2.ClaimId
									And CP3.ComponentCode In ('ESTSD', 'SD','ESTWC', 'WCP', 'WCT')
									And Convert(VarChar, CP3.BeginRowDate,112)<= @srundate
									And Convert(VarChar, CP3.EndRowDate,112)>= @srundate
								  Order By CP3.BeginRowDate Desc)
		Left Join DataIOIndividualPlan IP
			On IP.mapJobID = C.mapJobID
			And IP.ClaimID = C.ClaimID
		Where C.mapJobID = @intJobID
			And C.AdminAreaCode In ('SIS','STD')
			And DateAdd (dd,1,CP.EndDate) < CLI.DisabilityCertifyEndDate
			And C.ClaimId <> 103844068

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - PLA STD
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - PLA STD'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			'PLA',																												-- KeyField2
			'STD',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'P',																												-- Employee Status 
			'PLA',																												-- Action
			'STD',																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			Replace (Convert(VarChar(10), CP.BeginDate, 101),'/',''),															-- Effective Date of the Action/Action Reason
			C.ClaimId,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID  
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Inner Join DataIOMember ME
				On C.SubscriberID = ME.SubscriberID
				And C.mapJobID = ME.mapJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On C.ClaimID = CLI.ClaimID   
			And C.mapJobID = CLI.mapJobID  
		Inner Join DataIOComponentPayee CP  
		 On C.ClaimID  = CP.ClaimID  
		 And C.mapJobID = CP.mapJobID  
		 And CP.ComponentCode In ('RBB','PBB')                           
		 And CP.mapRecordId = (Select Top 1 CP2.mapRecordId
			   From DataIOComponentPayee CP2  
			   Where C.ClaimID  = CP2.ClaimID  
				And C.mapJobID = CP2.mapJobID  
				And CP2.ComponentCode In ('RBB','PBB')   
				And Convert(VarChar, CP2.BeginDate,112)<= @srundate  
				And Convert(VarChar, CP2.EndDate,112)>= @srundate
				Order By CP2.BeginDate Desc)  
		Where C.mapJobID = @intJobID
			And CS.ClaimStatusTypeCode = 'PAYINP'
			And C.AdminAreaCode In ('SIS','STD')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
			
		/******************************************************************
		 Detail Record Mapping - Build Approved Leave List
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - Build Approved Leave List'

		Select Distinct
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
			End),6,25) As LeaveStatus,
			0 As CurrentLeave
		Into #TmpLeaveStatus
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Where LPPS.mapJobID = @intJobID
			And (   LPPS.ProtectionStatusDescription Like '%Approved%'
				 or LPPS.ProtectionStatusDescription Like '%Pending%')
			And L.PeriodTypeCode = 'Full'
			And LPT.LongDescription  <> 'NY State DBL/PFL Combined'
		Group By
			LPPS.EventID,
			LPPS.PeriodID
		Order By
			LPPS.EventID,
			LPPS.PeriodID

		Update #TmpLeaveStatus
		Set CurrentLeave = 1
		From #TmpLeaveStatus T
		Where T.PeriodID = (Select max (T2.PeriodId) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - FMLA LOA - PLP
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - FMLA LOA - PLP'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			Ev.EventId,																											-- KeyField1
			'LOA',																												-- KeyField2
			'PLP',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Emp.LastName,																										-- Last name
			Emp.FirstName,																										-- First Name
			'L',																												-- Employee Status 
			'LOA',																												-- Action
			'PLP',
			Replace (Convert(VarChar(10), Cast (Ev.LastWorkDate As DateTime), 101),'/',''),										-- Date Last Worked
			Replace (Convert(VarChar(10), Cast (Lv.BeginDate As DateTime), 101),'/',''),											-- Effective Date of the Action/Action Reason
			Ev.EventId,
			@varLogMsg
		From DataIOFMLEvent Ev
		Inner Join #TmpLeaveStatus TLS
			On 	TLS.EventID = Ev.EventID
			And	TLS.CurrentLeave = 1
		Inner join DataIOFMLLeave Lv
			On Lv.mapJobID = Ev.mapJobID
			And LV.EventID = Ev.EventID
			And Lv.PeriodID = TLS.PeriodId
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And R8.TaxpayerIdentifier = Emp.TaxPayerId
		Left Outer Join #TmpDataIOFMLEventSTDClaim STD
			On STD.mapJobId = Ev.mapJobId
			And STD.EventId = Ev.EventID
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = STD.ClaimId
			And	CS.mapJobId = STD.mapJobID   
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Left Join DataIOFMLEventProtectionEligibility PE
			On PE.mapJobID = Ev.mapJobID
			And PE.EventID = Ev.EventID
			And PE.EligibilityIndicatorCode	= 'Y'
		Where Ev.mapJobId = @intJobID 
			And (   STD.EventID Is Null
				 or (   CS.ClaimStatusEventCode = 'CL'
					And CS.ClaimStatusTypeCode <> 'PAYINP'))
			And TLS.LeaveStatus Like '%Pending%'
			And Not Exists (Select * From DataIOClaimStatus CS2
						Where STD.ClaimID  = CS2.ClaimID
							And STD.mapJobID = CS2.mapJobID
							And CS2.ClaimStatusEventCode = 'OP'
							And CS2.ClaimStatusTypeCode = 'DECPEN'
							And Convert (VarChar,CS2.BeginRowDate,112) = Convert (VarChar,CS.EndRowDate,112))
			And Not Exists (Select * From #TmpDataIOFMLEventSTDClaim STD2
						Left Outer Join DataIOClaimStatus CS2
							On	CS2.ClaimId = STD2.ClaimId
							And	CS2.mapJobId = STD2.mapJobID   
							And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate
							And Convert(VarChar, CS2.EndRowDate,112)>= @srundate
						Where 	STD2.mapJobId = Ev.mapJobId
							And STD2.EventId = Ev.EventID
							And Not (   CS2.ClaimStatusEventCode = 'CL'
									And CS2.ClaimStatusTypeCode <> 'PAYINP'))
														
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - FMLA LOA
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - FMLA LOA'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			Ev.EventId,																											-- KeyField1
			'LOA',																												-- KeyField2
			Case 
				When Charindex ('WC',CL.LongDescription) > 0 Then 'WKC'
				When RSN.ShortDescription = 'Military' Then 'MIL'
				When RSN.ShortDescription = 'EXTENDED PERSONAL' Then 'PER'
				Else 'FML'
			End,																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Emp.LastName,																										-- Last name
			Emp.FirstName,																										-- First Name
			'L',																												-- Employee Status 
			'LOA',																												-- Action
			Case 
				When Charindex ('WC',CL.LongDescription) > 0 Then 'WKC'
				When RSN.ShortDescription = 'Military' Then 'MIL'
				When RSN.ShortDescription = 'EXTENDED PERSONAL' Then 'PER'
				Else 'FML'
			End,																												-- Action Reason
			Replace (Convert(VarChar(10), Cast (Ev.LastWorkDate As DateTime), 101),'/',''),										-- Date Last Worked
			Replace (Convert(VarChar(10), Cast (Lv.BeginDate As DateTime), 101),'/',''),										-- Effective Date of the Action/Action Reason
			Ev.EventId,
			@varLogMsg
		From DataIOFMLEvent Ev
		Left Outer Join #TmpDataIOFMLEventSTDClaim STD
			On STD.mapJobId = Ev.mapJobId
			And STD.EventId = Ev.EventID
		Left Outer Join DataIOClaimantInfo CLI   
			On	STD.ClaimID = CLI.ClaimID   
			And STD.mapJobID = CLI.mapJobID  
		Left Outer Join DataIOFMLRefReasonForLeave RSN
			On	RSN.ID = Ev.ReasonForLeaveID
			And	RSN.mapJobID = Ev.mapJobId
		Left Join #TmpRFLCLS RFL
			On	RFL.KeyField1 = Ev.EventId
			And	RFL.Latest = 1
		Left Join #TmpPLPDates PLP
			On	PLP.KeyField1 = Ev.EventId
			And PLP.Latest = 1
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--			And RSN.ShortDescription = 'Military'

		Inner Join DataIOFMLLeave Lv
			On Lv.mapJobID = Ev.mapJobID
			And LV.EventID = Ev.EventID
			And Lv.BeginDate >= IsNull (dbo.mapMax3Date(Cast (Stuff (stuff(PLP.Field9,3,0,'/'),6,0,'/') As DateTime), CLI.DisabilityCertifyEndDate,RFL.RTWDate),'1900-01-01')
			And Lv.PeriodID = ( Select Min (Lv2.PeriodId)
								From DataIOFMLLeave Lv2
								Inner Join #TmpLeaveStatus TLS2
									On 	TLS2.EventID = Lv2.EventID
									And	TLS2.PeriodId = Lv2.PeriodId
								Where Lv2.mapJobID = Ev.mapJobID
									And LV2.EventID = Ev.EventID
									And (   (	RFL.KeyField3 = 'CLS'
											And Lv2.BeginDate >=IsNull (dbo.mapMax3Date(Cast (Stuff (stuff(PLP.Field9,3,0,'/'),6,0,'/') As DateTime), CLI.DisabilityCertifyEndDate,RFL.RTWDate),'1900-01-01')
										 or (	IsNull (RFL.KeyField3,'RFL') = 'RFL' 
											And (	(Lv2.BeginDate >= IsNull (dbo.mapMax3Date (Cast (Stuff (stuff(PLP.Field9,3,0,'/'),6,0,'/') As DateTime),CLI.DisabilityCertifyEndDate,dbo.mapMaxDate(Ev.RTWDate,RFL.RTWDate)),'1900-01-01') And Ev.RTWDateTypeCode = 'C')
												 or	(Lv2.BeginDate >= IsNull (dbo.mapMax3Date (Cast (Stuff (stuff(PLP.Field9,3,0,'/'),6,0,'/') As DateTime), CLI.DisabilityCertifyEndDate,RFL.RTWDate),'1900-01-01') And IsNull (Ev.RTWDateTypeCode,'') <> 'C')))))
									And TLS2.LeaveStatus Like '%Approved%')
/*
		Inner Join DataIOFMLLeave Lv
			On Lv.mapJobID = Ev.mapJobID
			And LV.EventID = Ev.EventID
			And Lv.BeginDate >= Coalesce(Cast (Stuff (stuff(PLP.Field9,3,0,'/'),6,0,'/') As DateTime),CLI.DisabilityCertifyEndDate,RFL.RTWDate,'1900-01-01')
			And Lv.PeriodID = ( Select Min (Lv2.PeriodId)
								From DataIOFMLLeave Lv2
								Inner Join #TmpLeaveStatus TLS2
									On 	TLS2.EventID = Lv2.EventID
									And	TLS2.PeriodId = Lv2.PeriodId
								Where Lv2.mapJobID = Ev.mapJobID
									And LV2.EventID = Ev.EventID
									And (   (	RFL.KeyField3 = 'CLS'
											And Lv2.BeginDate >= Coalesce(Cast (Stuff (stuff(PLP.Field9,3,0,'/'),6,0,'/') As DateTime),CLI.DisabilityCertifyEndDate,RFL.RTWDate,'1900-01-01')
										 or (	IsNull (RFL.KeyField3,'RFL') = 'RFL' 
											And (	(Lv2.BeginDate >= IsNull (dbo.mapMaxDate (CLI.DisabilityCertifyEndDate,Ev.RTWDate),IsNull(RFL.RTWDate,'1900-01-01')) And Ev.RTWDateTypeCode = 'C')
												 or	(Lv2.BeginDate >= IsNull (CLI.DisabilityCertifyEndDate,IsNull(RFL.RTWDate,'1900-01-01')) And IsNull (Ev.RTWDateTypeCode,'') <> 'C'))))
												 or Lv2.BeginDate >= Cast (Stuff (stuff(PLP.Field9,3,0,'/'),6,0,'/') As DateTime))
									And TLS2.LeaveStatus Like '%Approved%')
*/
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
		Inner Join #TmpLeaveStatus TLS
			On 	TLS.EventID = Ev.EventID
			And	TLS.PeriodId = LV.PeriodId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And R8.TaxpayerIdentifier = Emp.TaxPayerId
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = STD.ClaimId
			And	CS.mapJobId = STD.mapJobID   
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Where Ev.mapJobId = @intJobID 
			And TLS.LeaveStatus Like '%Approved%'
			And	(	  Ev.OpenLeaveIndicatorCode = 'O'
				 or (   Ev.RTWDateTypeCode = 'C'
				 And Ev.RTWDate Is Not Null))
			And (   STD.EventID Is Null
				 or (   CS.ClaimStatusEventCode = 'CL'
					And CS.ClaimStatusTypeCode <> 'PAYINP'))
			And (IsNull (CLI.DisabilityCertifyEndDate,'1900-01-01') = (Select Max (IsNull (CLI2.DisabilityCertifyEndDate,'1900-01-01'))
																		From #TmpDataIOFMLEventSTDClaim STD2
																		Left Outer Join DataIOClaimantInfo CLI2   
																			On	STD2.ClaimID = CLI2.ClaimID   
																			And STD2.mapJobID = CLI2.mapJobID  
																			Where STD2.mapJobId = Ev.mapJobId
																			And STD2.EventId = Ev.EventID)
 				or STD.EventID Is Null)
			And Not Exists (Select * From #TmpDataIOFMLEventSTDClaim STD2
						Left Outer Join DataIOClaimStatus CS2
							On	CS2.ClaimId = STD2.ClaimId
							And	CS2.mapJobId = STD2.mapJobID   
							And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate
							And Convert(VarChar, CS2.EndRowDate,112)>= @srundate
						Where 	STD2.mapJobId = Ev.mapJobId
							And STD2.EventId = Ev.EventID
							And Not (   CS2.ClaimStatusEventCode = 'CL'
									And CS2.ClaimStatusTypeCode <> 'PAYINP'))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/******************************************************************
		 Detail Record Mapping - FMLA RFL
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - RFL'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			Ev.EventId,																											-- KeyField1
			'RFL',																												-- KeyField2
			'RFL',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Emp.LastName,																										-- Last name
			Emp.FirstName,																										-- First Name
			'A',																												-- Employee Status 
			'RFL',																												-- Action
			'RFL',																												-- Action Reason
			Replace (Convert(VarChar(10), Cast (Ev.LastWorkDate As DateTime), 101),'/',''),										-- Date Last Worked
			Replace (Convert(VarChar(10), Cast (Ev.RTWDate As DateTime), 101),'/',''),											-- Effective Date of the Action/Action Reason
			Ev.EventId,
			@varLogMsg
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And R8.TaxpayerIdentifier = Emp.TaxPayerId
		Left Outer Join #TmpDataIOFMLEventSTDClaim STD
			On STD.mapJobId = Ev.mapJobId
			And STD.EventId = Ev.EventID
		Where Ev.mapJobId = @intJobID 
			And	Ev.RTWDateTypeCode = 'C'
			And Ev.RTWDate Is Not Null
			And STD.EventID Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - STD RFL
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - STD RFL'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			'RFL',																												-- KeyField2
			'RFL',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'A',																												-- Employee Status 
			'RFL',																												-- Action
			'RFL',																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			Replace (Convert(VarChar(10), Cast (Ev.RTWDate As DateTime), 101),'/',''),											-- Effective Date of the Action/Action Reason
			C.ClaimId,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID  
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Inner Join DataIOMember ME
				On C.SubscriberID = ME.SubscriberID
				And C.mapJobID = ME.mapJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On	C.ClaimID = CLI.ClaimID   
			And C.mapJobID = CLI.mapJobID  
		Inner Join (Select 
						STD.ClaimId,
						Ev.RTWDateTypeCode,
						Ev.RTWDate,
						Ev.ClosedReasonCode
					From #TmpDataIOFMLEventSTDClaim STD
					Inner Join DataIOFMLEvent Ev
						On	Ev.mapJobID  = STD.mapJobID
						And Ev.EventId = STD.EventId
					Where	STD.mapJobID = @intJobID
						And	Ev.RTWDateTypeCode = 'C'
						And Ev.RTWDate Is Not Null
						And STD.CreateDate = (Select Max (Cast (STD2.CreateDate As DateTime))
											From #TmpDataIOFMLEventSTDClaim STD2
											Inner Join DataIOFMLEvent Ev2
												On	Ev2.mapJobID  = STD2.mapJobID
												And Ev2.EventId = STD2.EventId
											Where	STD.mapJobID = STD2.mapJobID  
												And STD.ClaimID = STD2.ClaimID
												And	Ev2.RTWDateTypeCode = 'C'
												And Ev2.RTWDate Is Not Null)) Ev
			On Ev.ClaimId = C.ClaimId
		Where C.mapJobID = @intJobID
			And C.AdminAreaCode In ('SIS','STD')


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - STD Closed
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - STD Closed'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			'LOA',																												-- KeyField2
			'CLS',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'L',																												-- Employee Status 
			'LOA',																												-- Action
			'CLS',																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			IsNull (Replace (Convert(VarChar(10), DateAdd (day,1,C.LastPaymentEndDate), 101),'/',''),PLP.Field9),				-- Effective Date of the Action/Action Reason
			C.ClaimId,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID  
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Inner Join DataIOMember ME
				On C.SubscriberID = ME.SubscriberID
				And C.mapJobID = ME.mapJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On	C.ClaimID = CLI.ClaimID   
			And C.mapJobID = CLI.mapJobID  
		Left Outer Join #TmpDataIOFMLEventSTDClaim STD
			On	C.ClaimID = STD.ClaimID   
			And C.mapJobID = STD.mapJobID  
		Left Outer Join DataIOFMLEvent Ev
			On	C.mapJobID = Ev.mapJobID  
			And Ev.EventId = STD.EventId
		Left Outer Join #TmpPLPDates PLP
			On PLP.KeyField1 = C.ClaimID
			And PLP.Latest = 1
		Where C.mapJobID = @intJobID
			And CS.ClaimStatusEventCode = 'CL'
			And ClaimStatusTypeCode Not In ('PAYINP')
			And	(   IsNull (Ev.RTWDateTypeCode,'') <> 'C'
				 or Ev.RTWDate Is Null
				 or cs.ClaimStatusTypeCode = 'DENIAL')
			And IsNull (Ev.OpenLeaveIndicatorCode,'C') = 'C'
			And C.AdminAreaCode In ('SIS','STD')
			And IsNull (Replace (Convert(VarChar(10), DateAdd (day,1,C.LastPaymentEndDate), 101),'/',''), PLP.Field9) Is Not Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - FMLA Closed
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - FMLA Closed'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			Ev.EventId,																											-- KeyField1
			'LOA',																												-- KeyField2
			'CLS',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Emp.LastName,																										-- Last name
			Emp.FirstName,																										-- First Name
			'L',																												-- Employee Status 
			'LOA',																												-- Action
			'CLS',																												-- Action Reason
			Replace (Convert(VarChar(10), Cast (Ev.LastWorkDate As DateTime), 101),'/',''),										-- Date Last Worked
			Replace (Convert(VarChar(10), DateAdd (day,1,Cast (Lv.EndDate As DateTime)), 101),'/',''),							-- Effective Date of the Action/Action Reason
			Ev.EventId,
			@varLogMsg
		From DataIOFMLEvent Ev
		Inner Join #TmpLeaveStatus TLS
			On 	TLS.EventID = Ev.EventID
			And	TLS.CurrentLeave = 1
		Inner join DataIOFMLLeave Lv
			On Lv.mapJobID = Ev.mapJobID
			And LV.EventID = Ev.EventID
			And Lv.PeriodID = TLS.PeriodId
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And R8.TaxpayerIdentifier = Emp.TaxPayerId
		Left Outer Join #TmpDataIOFMLEventSTDClaim STD
			On STD.mapJobId = Ev.mapJobId
			And STD.EventId = Ev.EventID
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = STD.ClaimId
			And	CS.mapJobId = STD.mapJobID   
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Left Join #TmpLTDClaims LTD
			On LTD.EventId = Ev.EventId
		Where Ev.mapJobId = @intJobID 
			And	Ev.OpenLeaveIndicatorCode = 'C'
			And (Ev.RTWDate Is Null or Ev.RTWDateTypeCode <> 'C')
			And TLS.LeaveStatus Like '%Approved%'
			And (   STD.EventID Is Null
				 or (	 CS.ClaimStatusEventCode = 'CL'
					 And CS.ClaimStatusTypeCode <> 'PAYINP'))
			And LTD.EventID Is Null

				 
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - FMLA PLP Closed
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - FMLA PLP Closed'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			Ev.EventId,																											-- KeyField1
			'LOA',																												-- KeyField2
			'CLS',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Emp.LastName,																										-- Last name
			Emp.FirstName,																										-- First Name
			'L',																												-- Employee Status 
			'LOA',																												-- Action
			'CLS',																												-- Action Reason
			Replace (Convert(VarChar(10), Cast (Ev.LastWorkDate As DateTime), 101),'/',''),										-- Date Last Worked
			D.Field9,																											-- Effective Date of the Action/Action Reason
			Ev.EventId,
			@varLogMsg
		From ArchiveDataIOGenericFMLAHistory D
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobID = D.mapJobId
			And Ev.EventID = D.KeyField1
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And R8.TaxpayerIdentifier = Emp.TaxPayerId
		Left Outer Join #TmpDataIOFMLEventSTDClaim STD
			On STD.mapJobId = Ev.mapJobId
			And STD.EventId = Ev.EventID
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = STD.ClaimId
			And	CS.mapJobId = STD.mapJobID   
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Left Join #TmpLTDClaims LTD
			On LTD.EventId = Ev.EventId
		Left Outer Join DataIOClaimStatus CSL
			On	CSL.ClaimId = LTD.ClaimId
			And	CSL.mapJobId = D.mapJobID   
			And Convert(VarChar, CSL.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CSL.EndRowDate,112)>= @srundate
		Where Ev.mapJobId = @intJobID 
			And Ev.OpenLeaveIndicatorCode <> 'O'
			And (   STD.EventID Is Null
				 or (   CS.ClaimStatusEventCode = 'CL'
					And CS.ClaimStatusTypeCode <> 'PAYINP'))
			And (   LTD.EventID Is Null
				 or (   CSL.ClaimStatusEventCode = 'CL'
					And CSL.ClaimStatusTypeCode <> 'PAYINP'))
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.KeyField2 = 'LOA'
			And D.KeyField3 ='PLP'
			And Not Exists (Select * From #TmpLeaveStatus T Where T.EventID = Ev.EventID And T.LeaveStatus	= 'APPROVED')
			And D.mapArchiveBeginLogID <= @iRunLogId
			And D.mapArchiveEndLogID >= @iRunLogId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - FMLA Stand Alone Closed
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - FMLA Stand Alone Closed'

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
			Field8,
			Field9,
			Field10,
			Field51,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			Ev.EventId,																											-- KeyField1
			'LOA',																												-- KeyField2
			'CLS',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Emp.LastName,																										-- Last name
			Emp.FirstName,																										-- First Name
			'L',																												-- Employee Status 
			'LOA',																												-- Action
			'CLS',																												-- Action Reason
			Replace (Convert(VarChar(10), Cast (Ev.LastWorkDate As DateTime), 101),'/',''),										-- Date Last Worked
			Replace (Convert(VarChar(10), DateAdd (day,1,Cast (Lv.EndDate As DateTime)), 101),'/',''),							-- Effective Date of the Action/Action Reason
			Ev.EventId,
			'Reopen',
			@varLogMsg
		From DataIOFMLEvent Ev
		Inner Join #TmpLeaveStatus TLS
			On 	TLS.EventID = Ev.EventID
			And	TLS.CurrentLeave = 1
		Left Join #TmpRFL RFL
			On	RFL.KeyField1 = Ev.EventId
			And	RFL.Latest = 1
		Inner join DataIOFMLLeave Lv
			On Lv.mapJobID = Ev.mapJobID
			And LV.EventID = Ev.EventID
			And Lv.PeriodID = TLS.PeriodId
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And R8.TaxpayerIdentifier = Emp.TaxPayerId
		Left Outer Join #TmpDataIOFMLEventSTDClaim STD
			On STD.mapJobId = Ev.mapJobId
			And STD.EventId = Ev.EventID
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = STD.ClaimId
			And	CS.mapJobId = STD.mapJobID   
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Left Join DataIOGenericFMLA D
			On D.mapJobID = Ev.mapJobId
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.KeyField1 = Ev.EventId
			And D.KeyField2 = 'LOA'
			And D.KeyField3 = 'CLS'
		Where Ev.mapJobId = @intJobID 
			And	Ev.OpenLeaveIndicatorCode = 'C'
			And Lv.EndDate > RFL.RTWDate
			And TLS.LeaveStatus Like '%Approved%'
			And STD.EventID Is Null
			And D.Keyfield1 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - LOA LTD
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - LOA LTD'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			'LOA',																												-- KeyField2
			'LTD',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'L',																												-- Employee Status 
			'LOA',																												-- Action
			'LTD',																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			Replace (Convert (VarChar(10),IsNull (DateAdd (Day,1,LTD.UserEliminationPeriodEndDate),DateAdd (Day,1, LTD.PlanEliminationPeriodEndDate)),101),'/',''),	-- Effective Date of the Action/Action Reason
			C.ClaimId,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID  
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Inner Join DataIOMember ME
				On C.SubscriberID = ME.SubscriberID
				And C.mapJobID = ME.mapJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On C.ClaimID = CLI.ClaimID   
			And C.mapJobID = CLI.mapJobID  
		Inner Join DataIOLTDClaimCoverage LTD
			On C.ClaimID = LTD.ClaimID   
			And C.mapJobID = LTD.mapJobID  
		Left Outer Join #TmpPLPDates PLP
			On PLP.KeyField1 = C.ClaimID
			And PLP.Latest = 1
		Left Join DataIOComponentPayee CP  
		 On C.ClaimID  = CP.ClaimID  
		 And C.mapJobID = CP.mapJobID  
		 And CP.ComponentCode In ('RBB','PBB')                           
		 And CP.DeleteDate Is Null
		 And CP.mapRecordId = (Select Top 1 CP2.mapRecordId
			   From DataIOComponentPayee CP2  
			   Where C.ClaimID  = CP2.ClaimID  
				And C.mapJobID = CP2.mapJobID  
				And CP2.ComponentCode In ('RBB','PBB')   
				And Convert(VarChar, CP2.BeginDate,112)<= @srundate  
				And Convert(VarChar, CP2.EndDate,112)>= @srundate
				And CP2.DeleteDate Is Null
				Order By CP2.BeginDate Desc)  
		Where C.mapJobID = @intJobID
			And CS.ClaimStatusTypeCode = 'PAYINP'
			And C.AdminAreaCode In ('LTD','SIL')
			And DateAdd (mm,15,CLI.DisabilityBeginDate) >= GetDate()
			And CP.ClaimId Is Null
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - PLA LTD
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - PLA LTD'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			'PLA',																												-- KeyField2
			'LTD',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'P',																												-- Employee Status 
			'PLA',																												-- Action
			'LTD',																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			Replace (Convert(VarChar(10), CP.BeginDate, 101),'/',''),															-- Effective Date of the Action/Action Reason
			C.ClaimId,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID  
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Inner Join DataIOMember ME
				On C.SubscriberID = ME.SubscriberID
				And C.mapJobID = ME.mapJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On C.ClaimID = CLI.ClaimID   
			And C.mapJobID = CLI.mapJobID  
		Inner Join DataIOComponentPayee CP  
		 On C.ClaimID  = CP.ClaimID  
		 And C.mapJobID = CP.mapJobID  
		 And CP.ComponentCode In ('RBB','PBB')                           
		 And CP.DeleteDate Is Null
		 And CP.mapRecordId = (Select Top 1 CP2.mapRecordId
			   From DataIOComponentPayee CP2  
			   Where C.ClaimID  = CP2.ClaimID  
				And C.mapJobID = CP2.mapJobID  
				And CP2.ComponentCode In ('RBB','PBB')   
				And Convert(VarChar, CP2.BeginDate,112)<= @srundate  
				And Convert(VarChar, CP2.EndDate,112)>= @srundate
				And CP2.DeleteDate Is Null
				Order By CP2.BeginDate Desc)  
		Where C.mapJobID = @intJobID
			And CS.ClaimStatusTypeCode In ('PAYINP','ADVPAY')
			And C.AdminAreaCode In ('LTD','SIL')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
			
		/******************************************************************
		 Detail Record Mapping - LTD Closed
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - LTD Closed'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			'LOA',																												-- KeyField2
			'CLS',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'L',																												-- Employee Status 
			'LOA',																												-- Action
			'CLS',																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			IsNull (Replace (Convert(VarChar(10), DateAdd (day,1,C.LastPaymentEndDate), 101),'/',''),PLP.Field9),				-- Effective Date of the Action/Action Reason
			C.ClaimId,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID  
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Inner Join DataIOMember ME
				On C.SubscriberID = ME.SubscriberID
				And C.mapJobID = ME.mapJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On	C.ClaimID = CLI.ClaimID   
			And C.mapJobID = CLI.mapJobID  
		Left Outer Join #TmpLTDClaims LTD
			On	C.ClaimID = LTD.ClaimID   
		Left Outer Join DataIOFMLEvent Ev
			On	C.mapJobID = Ev.mapJobID  
			And Ev.EventId = LTD.EventId
		Left Outer Join #TmpPLPDates PLP
			On PLP.KeyField1 = C.ClaimID
			And PLP.Latest = 1
		Where C.mapJobID = @intJobID
			And CS.ClaimStatusEventCode = 'CL'
			And ClaimStatusTypeCode Not In ('PAYINP','ADVPAY')
			And	(   IsNull (Ev.RTWDateTypeCode,'') <> 'C'
				 or Ev.RTWDate Is Null
				 or cs.ClaimStatusTypeCode = 'DENIAL')
			And IsNull (Ev.OpenLeaveIndicatorCode,'C') = 'C'
			And C.AdminAreaCode In ('LTD','SIL')
			And IsNull (Replace (Convert(VarChar(10), DateAdd (day,1,C.LastPaymentEndDate), 101),'/',''), PLP.Field9) Is Not Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
			
		/******************************************************************
		 Detail Record Mapping - LTD RFL
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - LTD RFL'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			'RFL',																												-- KeyField2
			'RFL',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'A',																												-- Employee Status 
			'RFL',																												-- Action
			'RFL',																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			Replace (Convert(VarChar(10), Cast (Ev.RTWDate As DateTime), 101),'/',''),											-- Effective Date of the Action/Action Reason
			C.ClaimId,
			@varLogMsg
		From DataIOClaim C
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = C.mapJobID  
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Inner Join DataIOMember ME
				On C.SubscriberID = ME.SubscriberID
				And C.mapJobID = ME.mapJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = ME.mapJobId
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On	C.ClaimID = CLI.ClaimID   
			And C.mapJobID = CLI.mapJobID  
		Inner Join #TmpLTDClaims LTD
			On	C.ClaimID = LTD.ClaimID   
		Inner Join DataIOFMLEvent Ev
			On	C.mapJobID = Ev.mapJobID  
			And Ev.EventId = LTD.EventId
		Where C.mapJobID = @intJobID
			And	Ev.RTWDateTypeCode = 'C'
			And Ev.RTWDate Is Not Null
			And C.AdminAreaCode In ('SIL','LTD')
			And Ev.ClosedReasonCode <> 'ERROR'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Detail Record Mapping - Build Reduced Leave List
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - Build Reduced Leave List'


		Select Distinct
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
			End),6,25) As LeaveStatus,
			max (L.BeginDate) As BeginDate,
			max (L.EndDate) As EndDate,
			0 As CurrentLeave
		Into #TmpIntLeaveStatus
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLRefLeaveClassification LC
			On LC.mapJobId = LPPS.mapJobId
			And LC.ClassificationId = L.ClassificationId
		Where LPPS.mapJobID = @intJobID
			And LPPS.ProtectionStatusDescription Like '%Approved%'
			And L.PeriodTypeCode = 'RED'
			And LC.LongDescription = 'FMLA'
		Group By
			LPPS.EventID,
			LPPS.PeriodID
		Order By
			LPPS.EventID,
			LPPS.PeriodID

		Update #TmpIntLeaveStatus
		Set CurrentLeave = 1
		From #TmpIntLeaveStatus T
		Where T.PeriodID = (Select max (T2.PeriodId) From #TmpIntLeaveStatus T2 Where T2.EventID = T.EventID)

		Select EventId,
			   Min (BeginDate) As BeginDate
		Into #TmpIntPeriods
		From #TmpIntLeaveStatus
		Group By EventId

		/******************************************************************
		 Detail Record Mapping - FMLA PLA - FML
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - FMLA PLA - FML'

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
			Field8,
			Field9,
			Field10,
			Field48)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			Ev.EventId,																											-- KeyField1
			'PLA',																												-- KeyField2
			'FML',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Emp.LastName,																										-- Last name
			Emp.FirstName,																										-- First Name
			'L',																												-- Employee Status 
			'PLA',																												-- Action
			'FML',
			Replace (Convert(VarChar(10), Cast (Ev.LastWorkDate As DateTime), 101),'/',''),										-- Date Last Worked
			Replace (Convert(VarChar(10), Cast (TLS.BeginDate As DateTime), 101),'/',''),											-- Effective Date of the Action/Action Reason
			Ev.EventId,
			@varLogMsg
		From DataIOFMLEvent Ev
		Inner Join #TmpIntPeriods TLS
			On 	TLS.EventID = Ev.EventID
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And R8.TaxpayerIdentifier = Emp.TaxPayerId
		Left Outer Join #TmpDataIOFMLEventSTDClaim STD
			On STD.mapJobId = Ev.mapJobId
			And STD.EventId = Ev.EventID
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = STD.ClaimId
			And	CS.mapJobId = STD.mapJobID   
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
		Left Join DataIOFMLEventProtectionEligibility PE
			On PE.mapJobID = Ev.mapJobID
			And PE.EventID = Ev.EventID
			And PE.EligibilityIndicatorCode	= 'Y'
		Where Ev.mapJobId = @intJobID 
			And (   STD.EventID Is Null
				 or (   CS.ClaimStatusEventCode = 'CL'
					And CS.ClaimStatusTypeCode <> 'PAYINP'))
			And Not Exists (Select * From DataIOClaimStatus CS2
						Where STD.ClaimID  = CS2.ClaimID
							And STD.mapJobID = CS2.mapJobID
							And CS2.ClaimStatusEventCode = 'OP'
							And CS2.ClaimStatusTypeCode = 'DECPEN'
							And Convert (VarChar,CS2.BeginRowDate,112) = Convert (VarChar,CS.EndRowDate,112))
			And Not Exists (Select * From #TmpDataIOFMLEventSTDClaim STD2
						Left Outer Join DataIOClaimStatus CS2
							On	CS2.ClaimId = STD2.ClaimId
							And	CS2.mapJobId = STD2.mapJobID   
							And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate
							And Convert(VarChar, CS2.EndRowDate,112)>= @srundate
						Where 	STD2.mapJobId = Ev.mapJobId
							And STD2.EventId = Ev.EventID
							And Not (   CS2.ClaimStatusEventCode = 'CL'
									And CS2.ClaimStatusTypeCode <> 'PAYINP'))
														
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*
		/******************************************************************
		 Detail Record Mapping - Closed MUERR RFL
		*******************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - Closed MUERR RFL'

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
			Field8,
			Field9,
			Field10)
		Select Distinct
			@intJobID,																											-- mapJobID
			@intJobRunLogID,																									-- mapJobRunLogID
			0,																													-- mapDirectionFlag
			@intSystemID,																										-- mapSystemID
			@intClientID,																										-- mapClientID
			'DT',																												-- mapRecordType
			NULL,																												-- mapActionCode
			NULL,																												-- mapErrorCode
			C.ClaimId,																											-- KeyField1
			'RFL',																												-- KeyField2
			'RFL',																												-- KeyField3
			'D',																												-- Record Type
			R8.OrganizationGroupIdentifier,																						-- EEID
			Me.NameLast,																										-- Last name
			Me.NameFirst,																										-- First Name
			'A',																												-- Employee Status 
			'RFL',																												-- Action
			'RFL',																												-- Action Reason
			Replace (Convert(VarChar(10), CLI.LastWorkDate, 101),'/',''),														-- Date Last Worked
			H.Field9,																											-- Effective Date of the Action/Action Reason
			C.ClaimId
		From DataIOClaim C
		Inner Join ArchiveDataIOGenericFMLAHistory H
			On	H.mapJobId = @intJobID
			And	H.KeyField1 = Cast (C.ClaimId As Varchar)
			And H.KeyField2 In ('LOA','NPP','PLA')
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.mapErrorCode Is Null
			And H.mapActionCode In ('N','C')
			And H.Field49 = (Select Max (H2.Field49)
							From ArchiveDataIOGenericFMLAHistory H2
									Where	H2.mapJobId = @intJobID
										And	H2.KeyField1 = C.ClaimId
										And H2.mapRecordType = 'DT'
										And H2.mapDirectionFlag = 0
										And H2.KeyField2 In ('LOA','NPP','PLA'))
		Inner Join DataIOClaimStatus CS
			On	CS.ClaimId = C.ClaimId
			And	CS.mapJobId = @intJobID
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
			And CS.ClaimStatusTypeCode = 'MUERR'
		Inner Join DataIOMember ME
				On C.SubscriberID = ME.SubscriberID
				And C.mapJobID = @intJobID
		Inner Join dwMapRecord8 R8
			On	R8.mapJobId = @intJobID
			And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','')
		Inner Join DataIOClaimantInfo CLI   
			On	C.ClaimID = CLI.ClaimID   
			And C.mapJobID = @intJobID
		Left Join DataIOGenericFMLA D
			On	D.mapJobId = @intJobID
			And	D.KeyField1 = C.ClaimId
			And D.KeyField3 In ('RFL','CLS')
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
		Where C.mapJobID = @intJobID
			And C.AdminAreaCode In ('SIS','STD')
			And D.KeyField1 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/
	End Try

	Begin Catch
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


go
dba.stagetodbo
go
