Create Procedure stage.sp_TCS_JobLogic_MSKCC_Push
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
	Purpose	:	This Proc will run job-specific logic for MSKCC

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

		Set @sRunDate = Convert (VarChar(8),@RunDate,112) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/******************************************************************
		 Build Linked Claims
		*******************************************************************/
		Set @varLogMsg = 'Build Linked Claims'

		Create Table #TmpClaims (
			EventId Int,
			PeriodId Int,
			ClaimId Int,
			LeaveStatus VarChar (255))
		
		Insert Into #TmpClaims
		Select Distinct
			Lv.EventID,
			Lv.PeriodID,
			Max (STD.ClaimID),
			Max (Case  When CS.ClaimId Is Not Null And CLI.ClaimId Is Not Null  Then 'Approved' Else Lv.CurrentStatus End) As LeaveStatus
		From DataIOFMLLeave Lv
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = Lv.mapJobId
			And Ev.EventId = Lv.EventId
		Inner Join DataIOFMLEventSTDClaim STD
			On	STD.mapJobId = Lv.mapJobId
			And	STD.EventId = Lv.EventId
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Lv.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Inner Join DataIOClaim CLM
			On	CLM.mapjobid = Lv.mapJobId
			And	CLM.ClaimId = STD.ClaimId
		Left Join dataioclaimstatus CS
			On	CS.mapjobid = Lv.mapJobId
			And	CS.ClaimId = STD.ClaimId
			And CS.BeginRowDate <= Lv.EndDate
			And CS.EndRowDate >= Lv.BeginDate
			And CS.ClaimStatusTypeCode	= 'PAYINP'
		Left Join DataIOClaimantInfo CLI
			On	CLI.mapJobID = STD.mapJobID
			And	CLI.ClaimID = STD.ClaimID
			And CLI.DisabilityCertifyEndDate >= Lv.EndDate
		Where	Lv.mapJobID = @intJobID
			And CL.LongDescription Like '%STD%'
			And CLM.AdminAreaCode In ('STD','SIS')
		Group By
			Lv.EventID,
			Lv.PeriodID

		Insert Into #TmpClaims
		Select Distinct
			Lv.EventID,
			Lv.PeriodID,
			Max (CLM.ClaimID),
			Max (Case  When CS.ClaimId Is Not Null And CLI.ClaimId Is Not Null  Then 'Approved' Else Lv.CurrentStatus End) As LeaveStatus
		From DataIOFMLLeave Lv
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = Lv.mapJobId
			And Ev.EventId = Lv.EventId
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Lv.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Cl.mapJobID
			And Emp.PartyID = Ev.EmployeePartyId
		Left Join DataIOMember ME
			On	ME.mapJobID = CL.mapJobID
			And Emp.TaxpayerId = Replace (Me.SSN,'-','')
		Left Join DataIOClaim Clm
			On	Clm.mapJobID = ME.mapJobID
			And Clm.SubscriberID = ME.SubscriberID
		Inner Join dataioclaimstatus CS
			On	CS.mapjobid = Lv.mapJobId
			And	CS.ClaimId = Clm.ClaimId
			And CS.BeginRowDate <= Lv.EndDate
			And CS.EndRowDate >= Lv.BeginDate
			And CS.ClaimStatusTypeCode	= 'PAYINP'
		Inner Join DataIOClaimantInfo CLI
			On	CLI.mapJobID = Clm.mapJobID
			And CLI.ClaimID = Clm.ClaimID
			And CLI.DisabilityCertifyEndDate >= Lv.EndDate
		Left  Join #TmpClaims STD
			On	STD.EventId = Lv.EventId
		Where	Lv.mapJobID = @intJobID
			And CL.LongDescription Like '%STD%'
			And STD.ClaimId Is Null
			And CLM.AdminAreaCode In ('STD','SIS')
		Group By
			Lv.EventID,
			Lv.PeriodID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Get the Protection Status for Leaves
		*******************************************************************/
		Set @varLogMsg = 'Get the Protection Status for Leaves'	

		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			Case LPT.LongDescription
				When 'FMLA' Then LPT.LongDescription
				When 'FMLA MILITARY CAREGIVER' Then 'FMLA MC'
				When 'MSK Medical Leave' Then LPT.LongDescription
				When 'MSK Paid Parental' Then 'MSK Paid Parental'
				When 'MSK Paid Parental Part Time' Then 'MSK Paid Parental'
				When 'MSK Parental Leave for Research Scholars and Research Fellows Only' Then 'MSK Paid Parental'
				When 'NEW JERSEY ANTI-DISCRIMINATION' Then 'Other' --LPT.LongDescription
				When 'NJ Family Leave Act' Then LPT.LongDescription
				When 'NY Military Spouses Leave Law' Then 'Other' --LPT.LongDescription
				When 'NY Paid Family Leave' Then Case When L.PeriodTypeCode = 'INT' Then 'NY Paid Family Intermittent Leave' Else 'NY Paid Family Leave' End
				When 'NY Witness or Victim Leave' Then 'Other' --LPT.LongDescription
				Else 'FMLA'
			End As LongDescription,
			LPPS.ProtectionStatusDescription,
			IsNull (Replace (Replace (dbo.mapProperCase (IsNull (REF.[LeaveStatusReason],IsNull (STRSN.ShortDescription,LR.ProtectionStatusReason))),'Wc','WC'),'Std','STD'),'') as StatusReason,
			ROW_NUMBER() OVER (PARTITION BY LPPS.EventID, LPPS.PeriodID ORDER BY REF.[Priority]) AS Priority
		Into #TmpProtections
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Left  Join DataIOFMLRefProtectionStatusReason STRSN
			On	LPPS.ProtectionStatusReasonID = STRSN.ID
			And	STRSN.mapJobID = LPPS.mapJobID
		Left Join FMLOCIRefLeaveStatusReason REF
			On	L.CurrentStatus= REF.LeaveStatus
			And	STRSN.ShortDescription = REF.LeaveStatusReason
		Left Join carMSKCCLeaveReasons LR
			On LR.EventId = LPPS.EventId
			And LR.PeriodId = LPPS.PeriodId
			And LPPS.ProtectionStatusDescription In ('APPROVED','APPROVED-Non Count','Pending')
		Where	LPPS.mapJobID = @intJobID 
			And LPT.LongDescription  <> 'NY State DBL/PFL Combined'
			And Not (LPT.LongDescription = 'MSK Medical Leave' And LPPS.ProtectionStatusDescription = 'Denied' And L.PeriodTypeCode = 'INT')
			And Not (LPT.LongDescription = 'FMLA MILITARY CAREGIVER' And LPPS.ProtectionStatusDescription In ('Denied','Cancelled','Cancelled-Error'))
			And IsNull (Replace (Replace (dbo.mapProperCase (IsNull (REF.[LeaveStatusReason],IsNull (STRSN.ShortDescription,LR.ProtectionStatusReason))),'Wc','WC'),'Std','STD'),'') Not In ('Set Up In Erro','Set Up In Error')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Insert Into #TmpProtections
		Select Distinct
			Lv.EventID,
			Lv.PeriodID,
			'STD',
			TC.LeaveStatus,
			IsNull (T.StatusReason,''),
			1
		From DataIOFMLLeave Lv
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Lv.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Inner Join #TmpClaims TC
			On	TC.EventId = Lv.EventId
			And	TC.PeriodId = Lv.PeriodId
		Left Join #TmpProtections T
			On	T.EventId = Lv.EventId
			And	T.PeriodId = Lv.PeriodID
			And T.ProtectionStatusDescription = TC.LeaveStatus
		Where	Lv.mapJobID = @intJobID
			And CL.LongDescription Like '%STD%'

		Update SL
			Set StatusReason =	Case StatusReason
									When 'Employer Mandated' Then 'Employer Request'
									When 'Ncm Review' Then 'Medical Review'
									When 'No Response - Ee' Then 'Waiting Additional Info'
									When 'Reason Not Qualify' Then 'Reason Not Qualify'
									When 'Reason Not Qualifyin' Then 'Reason Not Qualify'
									When 'Rcd Documentation' Then 'Received Documentation'
									When 'Recd Documentation' Then 'Received Documentation'
									When 'Received Documentati' Then 'Received Documentation'
									When 'Set Up In Erro' Then 'Set Up In Error'
									When 'STD' Then 'STD Status'
									When 'Waiting - Cert Remin' Then 'Certification Reminder'
									When 'Waiting - Certificat' Then 'Certification Reminder'
									When 'Waiting - WC Decisio' Then 'Waiting - WC Decision'
									When 'Waiting- 1St Absenc' Then 'Waiting – 1st absence'
									When 'Waiting-1St Absence' Then 'Waiting – 1st absence'
									When 'Worker''Scomp' Then 'WC'
									Else StatusReason
								End
		From #TmpProtections SL
		Update P
			Set P.StatusReason = P2.StatusReason
		From #tmpProtections P
		Inner Join #tmpProtections P2
			On P2.EventId = P.EventId
			And P2.PeriodId = P.PeriodId
			And P2.ProtectionStatusDescription = P.ProtectionStatusDescription
			And P2.LongDescription = 'FMLA'
		Where P.StatusReason <> P2.StatusReason

		Create Index TmpIdx On #TmpProtections (EventId Asc, PeriodId Asc)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/******************************************************************
		 Write Detail Rcords
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Rcords'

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
			Field50,
			Field51,
			Field52,
			Field53,
			Field54)
		Select Distinct
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,																																-- mapErrorCode
			Cast (Lv.EventId As VarChar) + '-' + Cast (Lv.PeriodId As VarChar),																	-- KeyField1
			Stuff ((Select Distinct
						',' + Prot2.LongDescription
					From #TmpProtections Prot2
					Where	Prot2.EventID = LV.EventID
						And Prot2.PeriodID  =LV.PeriodID             
						And Prot2.ProtectionStatusDescription = Prot.ProtectionStatusDescription
					For XML Path ('')),1,1,'') + ' ' + IsNull (Prot.StatusReason,''),															-- KeyField2
			Case
				When Prot.ProtectionStatusDescription Like 'Approved%' Then IsNull (Cast (IA.BeginDate As Varchar) + Cast (IA.EndDate As VarChar) + Cast (IA.HoursAbsentQuantity As Varchar),Lv.EventId)
				When Lv.CurrentStatus Not Like 'Approved%' Then IsNull (Cast (IA.BeginDate As Varchar) + Cast (IA.EndDate As VarChar) + Cast (IA.HoursAbsentQuantity As Varchar),Lv.EventId)
				Else Cast (Lv.EventId As VarChar)
			End,																																-- KeyField3
			dbo.mapProperCase (Emp.LastName),																									-- Last Name
			dbo.mapProperCase (Emp.FirstName),																									-- First Name
			Rtrim(Ind.EmployeeID),																												-- EEID
			RTrim (FMLA2.ManagerFirstName) + ' ' + RTrim (FMLA2.ManagerLastName),																-- Sup
			Cast (Lv.EventId As VarChar) + '-' + Cast (Lv.PeriodId As Varchar),																	-- Leave Nbr & Period/Claim Nbr
			Case TCS.EarningTypeCode When 'S' Then 'Exempt' Else 'Non-Exempt' End,																-- FLSA (Exempt or Non-Exempt)
			Stuff ((Select Distinct
						',' + Prot2.LongDescription
					From #TmpProtections Prot2
					Where	Prot2.EventID = LV.EventID
						And Prot2.PeriodID  =LV.PeriodID             
						And Prot2.ProtectionStatusDescription = Prot.ProtectionStatusDescription
					For XML Path ('')),1,1,'') As 'Leave Type',																					-- Leave Type
			dbo.mapProperCase (Prot.ProtectionStatusDescription),																				-- Leave Status
			Replace (dbo.mapProperCase (RSN.ShortDescription),'Ee ','EE ') As 'A',																-- Leave Reason
			Case
				When Prot.ProtectionStatusDescription = 'Denied' And Prot.StatusReason = '' Then 'Ineligible'
				Else  Replace (Replace(Prot.StatusReason,'CERT ','Certification '),'Certification Reminder','Certification Not Received')
			End,																																-- Leave Status Reason
			Case Lv.PeriodTypeCode
				When 'INT'Then 'Intermittent' 
				When 'FULL'Then 'Continuous'
				When 'RED' Then 'Reduced'
			End,																																-- Schedule
			M.OCICurrentStatus,																													-- Claim Status
			M.OCIStatusReason,																													-- Claim Status Reason
 			Convert (Varchar,Cast (Lv.BeginDate As DateTime),101),																				-- Cert Start Date
			Case When Lv.EndDate  Like '3000%' Then Null Else Convert (Varchar,Cast (Lv.EndDate As DateTime),101) End,							-- Cert End Date
			Case When Lv.PeriodTypeCode <> 'INT' Then 
				Case Ev.RTWDateTypeCode
					When  'P' Then 'Projected'
					When  'V' Then 'Verified '
					When  'C' Then 'Confirmed'
				End
			End,																																-- RTW Status
			Case When Lv.PeriodTypeCode <> 'INT' Then 
				Convert (VarChar,Cast (Ev.RTWDate As DateTime),101)
			End,																																-- Estimated RTW 
			Case
				When Prot.ProtectionStatusDescription Like 'Approved%' Then Convert (VarChar,IA.BeginDate,101)
				When Lv.CurrentStatus Not Like 'Approved%' Then Convert (VarChar,IA.BeginDate,101)
			End,																																-- Intermittent Date
			Case
				When Prot.ProtectionStatusDescription Like 'Approved%' Then IA.HoursAbsentQuantity
				When Lv.CurrentStatus Not Like 'Approved%' Then IA.HoursAbsentQuantity
			End,																																-- Hours
			Case When Lv.PeriodTypeCode <> 'INT' Then Convert (Varchar,Cast (Ev.LastWorkDate As DateTime),101) End,								-- Last Day Worked
			Convert (Varchar,Cast (Ev.RequestDate As DateTime),101),																			-- Requested Date
			FMLA2.ManagerEmail,																													-- Report 1 Grouping
			R8.ElectronicAddressText,																											-- Report 2 Grouping
			Null,--			R8.ManagerElectronicAddressText,																					-- Report 3 Email
			R8.DivisionName,																													-- Report 3 Grouping
			R8.DepartmentDescriptionText
		From DataIOFMLLeave Lv
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId= Lv.mapJobId
			And	Ev.EventId = Lv.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Lv.mapJobID
			And Emp.PartyID = Ev.EmployeePartyId
		Inner Join DataIOTCSDemo Ind
			On	Ind.mapJobID = Lv.mapJobID
			And Ind.EmployeeTaxpayerID = Emp.TaxPayerID
		Inner Join DataIOTCSFMLA2 FMLA2
			On	FMLA2.mapJobID = Lv.mapJobID
			And FMLA2.EmployeeID = Ind.EmployeeID
		Inner Join tcsIndividualInfo TCS
			On	TCS.mapJobId = Ev.mapJobId
			And TCS.TaxpayerID = Emp.TaxpayerId
			And TCS.BeginRowDate = (Select MAX (BeginRowDate) From tcsIndividualInfo Where mapJobId = Ev.mapJobId And TaxpayerID = Emp.TaxpayerId)
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Outer Join DataIOFMLRefReasonForLeave RSN
			On	RSN.ID = Ev.ReasonForLeaveID
			And	RSN.mapJobID = Ev.mapJobId
		Left Outer Join #TmpClaims STD
			On	STD.EventId = Lv.EventId
			And	STD.PeriodId = Lv.PeriodId
		Left Outer Join DataIOClaimStatus CS
			On	CS.mapJobId = Ev.mapJobID
			And	CS.ClaimId = STD.ClaimId
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate) From DataIOClaimStatus CS2	Where CS2.ClaimId = STD.ClaimId And	CS2.mapJobId = Ev.mapJobID And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate And Convert(VarChar, CS2.EndRowDate,112)>= @srundate)
		Left Join carOCIBASClaimStatusMapping M                                                                
			On	M.BASEventCode = CS.ClaimStatusEventCode                                                                
			And	M.BASTypeCode = CS.ClaimStatusTypeCode                                                                
			And	M.BASReasonCode = CS.ClaimStatusReasonCode                                         
		Left Join DataIOFMLLeaveIntermittentAbsence IA
			On	IA.mapJobId = Lv.mapJobId
			And	IA.EventId = Lv.EventId
			And IA.PeriodID = Lv.PeriodID
			And Lv.PeriodTypeCode = 'Int'
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Lv.mapJobId
			And R8.EmployeeIdentifier = Ind.EmployeeID
		Left Outer Join DataIOClaimantInfo CLI   
			On	CLI.mapJobID = Ev.mapJobID
			And	CLI.ClaimID = STD.ClaimID   
		Inner Join #TmpProtections Prot
			On	Prot.EventId = Lv.EventId
			And Prot.PeriodID = Lv.PeriodID		
		Where Lv.mapjobid = @intJobID 
			And Cast (Lv.BeginDate As DateTime) >= '2017/09/11' 
			And (  (    Year (Lv.BeginDate) >= Year (@RunDate)
					 or Ev.OpenLeaveIndicatorCode = 'O')
				or Year (@RunDate) = 2018)
			And Not (Lv.PeriodTypeCode = 'Int' And IA.HoursAbsentQuantity	= 0.00)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Update Fields for FileName
		*******************************************************************/
		Set @varLogMsg = 'Update Fields for FileName'

		Select Distinct
			KeyField1,
			KeyField2,
			KeyField3,
			Dense_Rank () Over (Order By Field50 Desc) As Field60,
			Dense_Rank () Over (Order By Field51 Desc) As Field61,
			Dense_Rank () Over (Order By Field52 Desc) As Field62
		Into #TmpDIO
		From DataIOGenericFMLA
		Where mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null

		Update D
			Set Field60 = D2.Field60,
				Field61 = D2.Field61,
				Field62 = D2.Field62
		From DataIOGenericFMLA D
		Inner Join #TmpDIO D2
			On	D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = D.KeyField2
			And D2.KeyField3 = D.KeyField3
		Where mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		When a leave has time exhausted – display on a separate row
		*******************************************************************/
		Set @varLogMsg = 'When a leave has time exhausted – display on a separate row'

		Update D
			Set Field12 = Null,
				Field13 = Null,
				Field16 = Null,
				Field17 = Null,
				Field18 = Null,
				Field19 = Null
		From DataIOGenericFMLA D
		Where mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And Field10 = 'Time Exhausted'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
/*
		/******************************************************************
		When a claim has Max duration – display on a separate row
		*******************************************************************/
		Set @varLogMsg = 'When a claim has Max duration – display on a separate row'
		Update D
			Set
--				Field8 = Null,
--				Field9 = Null,
--				Field11 = Null,
--				Field14 = Null,
--				Field15 = Null,
--				Field16 = Null,
--				Field17 = Null,
				Field18 = Null,
				Field19 = Null
			From DataIOGenericFMLA D
		Where mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And Field13 = 'Maximum Benefits'
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/		

		/******************************************************************
		Error out records were all Leaves are Cancelled-Error
		*******************************************************************/
		Set @varLogMsg = 'Error out records were all Leaves are Cancelled-Error'

		Update DIO
			Set mapErrorCode = 99
		From DataIOGenericFMLA DIO
		Left Join DataIOGenericFMLA DIO2
			On	DIO2.mapJobId = DIO.mapJobId
			And DIO2.mapRecordType = 'DT'
			And DIO2.mapDirectionFlag = 0
			And DIO2.mapErrorCode Is Null
			And	DIO2.KeyField1 = DIO.KeyField1
			And	DIO2.KeyField3 = DIO.KeyField3
			And DIO2.Field8 <> 'Cancelled-Error'
		Where DIO.mapJobID = @intJobID
			And DIO.mapRecordType = 'DT'
			And DIO.mapDirectionFlag = 0
			And DIO.mapErrorCode Is Null
			And DIO.Field8 = 'Cancelled-Error'
			And DIO2.KeyField1 Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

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
Go

Exec dba.StageToDBO
Go