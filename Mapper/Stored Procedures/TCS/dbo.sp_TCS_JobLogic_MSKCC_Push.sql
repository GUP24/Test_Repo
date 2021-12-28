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
		 Build Reason For Leave table
		*******************************************************************/
		Set @varLogMsg = 'Build Reason For Leave table'

		Declare @TmpReasonForLeave Table (Id Int, ShortDescription VarChar (255))

		Insert Into @TmpReasonForLeave
		Select 14042, 'ADA' Union All
		Select 9845, 'ADOPTION' Union All
		Select 9875, 'BEREAVEMENT' Union All
		Select 9870, 'BLOOD DONOR' Union All
		Select 9847, 'BONE MARROW DONATION' Union All
		Select 9837, 'CHILD HEALTH' Union All
		Select 9826, 'CHILD NSHC' Union All
		Select 9872, 'CIVIL UNION PARTNER' Union All
		Select 8995, 'DOMESTIC PART-CORP' Union All
		Select 9874, 'DOMESTIC PART-STATE' Union All
		Select 9873, 'DOMESTIC PARTNER' Union All
		Select 9862, 'DOMESTIC VIOLENCE' Union All
		Select 9864, 'DRUGS/ALCOHOL PROG' Union All
		Select 9836, 'EE HEALTH' Union All
		Select 12117, 'EMERGENCY EVACUATION' Union All
		Select 9869, 'EMERGENCY RESPONSE' Union All
		Select 9851, 'EXTENDED PERSONAL' Union All
		Select 9501, 'FAMILY MILITARY' Union All
		Select 9846, 'FOSTER CARE' Union All
		Select 9844, 'GRANDCHILD HEALTH' Union All
		Select 9840, 'GRANDPARENT HEALTH' Union All
		Select 9842, 'GRPARENT IN LAW HLTH' Union All
		Select 9849, 'JURY DUTY' Union All
		Select 10488, 'MATERNITY' Union All
		Select 9784, 'MILITARY' Union All
		Select 9876, 'MILITARY CAREGIVER' Union All
		Select 9865, 'NEWBORN RELATIVE' Union All
		Select 9860, 'NEWBORN/MOTHER' Union All
		Select 14062, 'NEWBORN/PATERNITY' Union All
		Select 10763, 'ORGAN DONOR' Union All
		Select 8188, 'OTHER' Union All
		Select 14784, 'PAID LEAVE' Union All
		Select 9838, 'PARENT HEALTH' Union All
		Select 9839, 'PARENT IN LAW HEALTH' Union All
		Select 9866, 'PREGNANCY-RELATED' Union All
		Select 9857, 'PROF APPT-CHILD' Union All
		Select 9859, 'PROF APPT-PAR IN LAW' Union All
		Select 9858, 'PROF APPT-PARENT' Union All
		Select 9861, 'PROF APPT-SPOUSE' Union All
		Select 9871, 'PUBLIC HEALTH' Union All
		Select 9843, 'RELATIVE HEALTH' Union All
		Select 9850, 'SABBATICAL' Union All
		Select 9863, 'SCHOOL DISCIPLINE' Union All
		Select 9856, 'SCHOOL FUNCTION' Union All
		Select 9877, 'SIBLING HEALTH' Union All
		Select 9841, 'SPOUSE HEALTH' Union All
		Select 9852, 'ST WELLNS - CHILD' Union All
		Select 9855, 'ST WELLNS - ELDER' Union All
		Select 9853, 'ST WELLNS - PARENT' Union All
		Select 9854, 'ST WELLNS - SPOUSE' Union All
		Select 10764, 'ST WELLNS-PRT INLAW' Union All
		Select 14063, 'VETERAN''S DAY' Union All
		Select 14043, 'VETERN''S APPT' Union All
		Select 9868, 'VICTIM OF CRIME' Union All
		Select 9848, 'VICTIM OF VIOLENCE' Union All
		Select 14061, 'VOLTR FIREFIGHTER' Union All
		Select 16032, 'PANDEMIC' Union All
		Select 9867, 'WITNESS'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Build Protection Status table
		*******************************************************************/
		Set @varLogMsg = 'Build Protection Status table'

		Declare @TmpRefProtectionStatusReason Table (ID Int, ShortDescription Varchar (255))

		Insert Into @TmpRefProtectionStatusReason
		Select 214835, 'Bonding Timeframe Expired' Union All
		Select 210237, 'CERT INCOMPLETE' Union All
		Select 210238, 'CERT NOT RECEIVED' Union All
		Select 315003, 'Certification Grace' Union All
		Select 115075, 'Change in Circumstances' Union All
		Select 214834, 'Change in Circumstances' Union All
		Select 610231, 'COMPANY POLICY' Union All
		Select 615004, 'Concurrent Leave' Union All
		Select 210239, 'Condition Not Qualify' Union All
		Select 410232, 'EMPLOYEE REQUEST' Union All
		Select 214833, 'EMPLOYER MANDATED' Union All
		Select 210240, 'EMPLOYER REQUEST' Union All
		Select 310228, 'EMPLOYER REQUEST' Union All
		Select 610228, 'Employer Request' Union All
		Select 214832, 'Family Relationship Not Qualifying' Union All
		Select 610230, 'IMPROPER DESIGNATION' Union All
		Select 210188, 'INELIGIBLE' Union All
		Select 214836, 'Leave Schedule Not Permitted' Union All
		Select 309783, 'LTD' Union All
		Select 410233, 'No Intermittent Time' Union All
		Select 210242, 'NOT CONCURRENT' Union All
		Select 615005, 'Not Scheduled' Union All
		Select 210241, 'NOTICE REQUIREMENT' Union All
		Select 208188, 'OTHER' Union All
		Select 108188, 'OTHER' Union All
		Select 308188, 'OTHER' Union All
		Select 608188, 'OTHER' Union All
		Select 408188, 'OTHER' Union All
		Select 615006, 'Overtime' Union All
		Select 310226, 'PAID FAMILY LEAVE' Union All
		Select 310229, 'PROCESS APPROVAL' Union All
		Select 210235, 'REASON NOT QUALIFY' Union All
		Select 310227, 'RECD DOCUMENTATION' Union All
		Select 509793, 'SET UP IN ERROR' Union All
		Select 309782, 'STD' Union All
		Select 310176, 'TAKEOVER LEAVE' Union All
		Select 210236, 'TIME EXHAUSTED' Union All
		Select 110982, 'TRANSLATION' Union All
		Select 110248, 'WAITING-1ST ABSENCE' Union All
		Select 110244, 'WAITING-2ND OPINION' Union All
		Select 110245, 'WAITING-3RD OPINION' Union All
		Select 110247, 'Waiting - Additional Info' Union All
		Select 110237, 'Incomplete Cert' Union All
		Select 110851, 'Waiting - Cert Remin' Union All
		Select 110243, 'Waiting - Certificat' Union All
		Select 115007, 'Waiting – Eligibility Information' Union All
		Select 110246, 'Medical Review' Union All
		Select 115008, 'Waiting - STD Claim' Union All
		Select 115009, 'Waiting - WC Decisio' Union All
		Select 410234, 'WC NO LOST TIME' Union All
		Select 309471, 'WC'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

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
				When 'GME Paid Parental Leave' Then 'GME'
				When 'NEW JERSEY ANTI-DISCRIMINATION' Then 'Other' --LPT.LongDescription
				When 'NJ Family Leave Act' Then LPT.LongDescription
				When 'NY Military Spouses Leave Law' Then 'Other' --LPT.LongDescription
				When 'NY Paid Family Leave' Then Case When L.PeriodTypeCode = 'INT' Then 'NY Paid Family Intermittent Leave' Else 'NY Paid Family Leave' End
				When 'NY Witness or Victim Leave' Then 'Other' --LPT.LongDescription
				Else 'FMLA'
			End As LongDescription,
			LPPS.ProtectionStatusDescription,
			IsNull (Replace (Replace (dbo.mapProperCase (IsNull (REF.[LeaveStatusReason],STRSN.ShortDescription)),'Wc','WC'),'Std','STD'),'') as StatusReason,
			ROW_NUMBER() OVER (PARTITION BY LPPS.EventID, LPPS.PeriodID ORDER BY REF.[Priority]) AS Priority
		Into #TmpProtections
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = LPPS.mapJobId
			And Ev.EventID = LPPS.EventID
		Inner Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Left  Join @TmpRefProtectionStatusReason STRSN
			On	LPPS.ProtectionStatusReasonID = STRSN.ID
		Left Join FMLOCIRefLeaveStatusReason REF
			On	L.CurrentStatus= REF.LeaveStatus
			And	STRSN.ShortDescription = REF.LeaveStatusReason
		Left Outer Join @TmpReasonForLeave RSN
			On	RSN.ID = Ev.ReasonForLeaveID
--			And	RSN.mapJobID = Ev.mapJobId
		Where	LPPS.mapJobID = @intJobID 
			And LPT.LongDescription  <> 'NY State DBL/PFL Combined'
			And Not (LPT.LongDescription = 'MSK Medical Leave' And LPPS.ProtectionStatusDescription = 'Denied' And L.PeriodTypeCode = 'INT')
			And Not (LPT.LongDescription = 'FMLA MILITARY CAREGIVER' And LPPS.ProtectionStatusDescription In ('Denied','Cancelled','Cancelled-Error'))
			And IsNull (Replace (Replace (dbo.mapProperCase (IsNull (REF.[LeaveStatusReason],STRSN.ShortDescription)),'Wc','WC'),'Std','STD'),'') Not In ('Set Up In Erro','Set Up In Error')
			And Not (	 RSN.ShortDescription = 'Pregnancy-Related'
					 And LPT.LongDescription In ('MSK Paid Parental Part Time','MSK Parental Leave for Research Scholars and Research Fellows Only','MSK Paid Parental'))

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
									When 'Waiting - Additional' Then 'Waiting Additional Info'
									When 'Waiting - Cert Remin' Then 'Certification Reminder'
									When 'Waiting - Certificat' Then 'Certification Reminder'
									When 'Waiting - Eligibilit' Then 'Waiting Eligibility'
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
		 Build List of Leaves Sent In Current Year
		*******************************************************************/
		Set @varLogMsg = 'Build List of Leaves Sent In Current Year'

		Select
			Left (KeyField1,8) As EventId
		Into #TmpReportedDate
		From ArchiveDataIOGenericFMLAHistory
		Where mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And Year (mapArchiveBeginDate) = Year (@runDate)
		Group By Left (KeyField1,8)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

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
			Field54,
			Field55,
			Field22,
			Field23)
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
						',' + RTrim (Prot2.LongDescription)
					From #TmpProtections Prot2
					Where	Prot2.EventID = LV.EventID
						And Prot2.PeriodID  =LV.PeriodID             
						And Prot2.ProtectionStatusDescription = Prot.ProtectionStatusDescription
					For XML Path ('')),1,1,'') As 'Leave Type',																					-- Leave Type
			dbo.mapProperCase (Prot.ProtectionStatusDescription),																				-- Leave Status
			Replace (dbo.mapProperCase (RSN.ShortDescription),'Ee ','EE ') As 'A',																-- Leave Reason
			Case
				When Prot.ProtectionStatusDescription = 'Denied' And Prot.StatusReason = '' Then 'Ineligible'
--				Else  Replace (Replace(Prot.StatusReason,'CERT ','Certification '),'Certification Reminder','Certification Not Received')
				Else  Replace(Prot.StatusReason,'CERT ','Certification ')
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
			R8.DepartmentDescriptionText,
			Case
				When R8.ElectronicAddressText In ('mccormi1@mskcc.org','beguea@mskcc.org') Then 'Y'
				When R8.DepartmentDescriptionText In ('Nursing') Then 'Y'
				When R8.DivisionName In ('Allied RN Management',
										'Ancillary Direct Care',
										'Case Management',
										'Central Processing',
										'Clinical Fitness Specialist',
										'Clinical Nurse I',
										'Clinical Nurse II',
										'Clinical Nurse III',
										'Clinical Nurse IV',
										'Clinical Nurse Specialist',
										'Clinical Trials Nurse',
										'Education',
										'Fertility Nurse Specialist',
										'Infection Ctl Pract',
										'Nurse Anesthetist',
										'Nurse Coordinator, EHS',
										'Nurse Practitioner',
										'Nursing Clinical Assistant Program',
										'Nursing Fellow',
										'Nursing Informatics',
										'Nursing Per Diem',
										'Nursing Professional Development',
										'Nursing Support',
										'Nursing Support Management',
										'Per Diem Nursing Advanced Degree',
										'Per Diem Nursing Support',
										'Quality Management Nursing',
										'RN Management',
										'RN Non Direct Care') Then 'Y'
				Else 'N'
			End,
			Case Ev.OpenLeaveIndicatorCode
				When 'O' Then 'Open'
				Else 'Closed'
			End,																																	-- Leave Status
			Case
				When RSN.ShortDescription Like '%Health' And RSN.ShortDescription <> 'PUBLIC HEALTH' And Ev.LeaveDescription = 'Coronavirus' Then Ev.LeaveDescription
				When RSN.ShortDescription = 'Pandemic' Then Ev.LeaveDescription
			End																																		-- Pandemic Leave Reason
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
		Left Outer Join @TmpReasonForLeave RSN
			On	RSN.ID = Ev.ReasonForLeaveID
--			And	RSN.mapJobID = Ev.mapJobId
		Left Outer Join #TmpClaims STD
			On	STD.EventId = Lv.EventId
			And	STD.PeriodId = Lv.PeriodId
		Left Outer Join DataIOClaimStatus CS
			On	CS.mapJobId = Ev.mapJobID
			And	CS.ClaimId = STD.ClaimId
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
			And CS.BeginRowDate = (	Select Max (CS2.BeginRowDate)
									From DataIOClaimStatus CS2
									Where CS2.ClaimId = STD.ClaimId
										And	CS2.mapJobId = Ev.mapJobID
										And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate
										And Convert(VarChar, CS2.EndRowDate,112)>= @srundate)
		Left Join carOCIBASClaimStatusMapping M                                                                
			On	M.BASEventCode = CS.ClaimStatusEventCode                                                                
			And	M.BASTypeCode = CS.ClaimStatusTypeCode                                                                
			And	M.BASReasonCode = CS.ClaimStatusReasonCode                                         
		Left Join DataIOFMLLeaveIntermittentAbsence IA
			On	IA.mapJobId = Lv.mapJobId
			And	IA.EventId = Lv.EventId
			And IA.PeriodID = Lv.PeriodID
			And Lv.PeriodTypeCode = 'Int'
		Inner Join dwmapRecord8 R8
			On	R8.mapJobId = Lv.mapJobId
			And R8.EmployeeIdentifier = Ind.EmployeeID
		Left Outer Join DataIOClaimantInfo CLI   
			On	CLI.mapJobID = Ev.mapJobID
			And	CLI.ClaimID = STD.ClaimID   
		Inner Join #TmpProtections Prot
			On	Prot.EventId = Lv.EventId
			And Prot.PeriodID = Lv.PeriodID		
		Left Join #TmpReportedDate RD
			On RD.EventId = Lv.EventId
		Where Lv.mapjobid = @intJobID 
			And Cast (Lv.BeginDate As DateTime) >= '2017/09/11' 
			And (    Year (Lv.BeginDate) >= Year (@RunDate)
				 or Ev.OpenLeaveIndicatorCode = 'O'
				 or RD.EventId Is Not Null)
			And Not (Lv.PeriodTypeCode = 'Int' And IA.HoursAbsentQuantity	= 0.00)
			And IsNull (Cast (Ind.EmploymentTerminationDate As DateTime),@RunDate) >= @RunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/*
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
*/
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