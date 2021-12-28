Create Procedure stage.sp_TCS_JobLogic_MSKCC_RTW_V2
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

	Authors	:	Sean Macklin	16-Dec-2017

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
	Declare @DetailRecords			Int
	declare @LOAJobNumber			int
	declare @CurrentJobRunLogIDForLOAJob	int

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
		  Set LOAJobNumber
		*******************************************************************/	
		Set @varLogMsg = 'Set LOA Job Number'	

		Exec sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'LOAJobNumber',
								@vcRegValue OUTPUT
									
		If (@vcRegValue Is Null or isNumeric(@vcRegValue) = 0)
		Begin
			Set @LOAJobNumber = 5599
		End
		Else
		Begin
			Set @LOAJobNumber = Convert (int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + convert(varchar(5),@LOAJobNumber)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		  Set CurrentJobRunLogIDForLOAJob
		*******************************************************************/	
		Set @varLogMsg = 'Set CurrentJobRunLogIDForLOAJob'	

		Exec sp_mapGetDBRegValue @intClientID, 
								@LOAJobNumber,
								'CurrentJobRunLogID',
								@vcRegValue OUTPUT
									
		If (@vcRegValue Is Null or isNumeric(@vcRegValue) = 0)
		Begin
			Set @CurrentJobRunLogIDForLOAJob = -1
		End
		Else
		Begin
			Set @CurrentJobRunLogIDForLOAJob = Convert (int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + convert(varchar,@CurrentJobRunLogIDForLOAJob)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Load Archive History
		*******************************************************************/	
		Set @varLogMsg = 'Load Archive History'	

		Delete
		From ArchiveDataIOGenericFMLA
		Where	mapJobId=@LOAJobNumber 
			And mapDirectionFlag=0

		Insert Into ArchiveDataIOGenericFMLA 
		Select * 
		From ArchiveDataIOGenericFMLAHistory 
		Where	mapJobId=@LOAJobNumber 
			And	mapDirectionFlag=0 
--			And	mapaCtionCode = 'N'

		and maparchivebeginlogid <= @CurrentJobRunLogIDForLOAJob
		and maparchiveendlogid >= @CurrentJobRunLogIDForLOAJob


		Set @varLogMsg = @varLogMsg + ' - ' + convert(varchar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Store Termed LOA Records
		*******************************************************************/	
		Set @varLogMsg = 'Store Termed LOA Records'

		Update H
			Set mapActionCode = 'T'
		From ArchiveDataIOGenericFMLA H
		Inner Join ArchiveDataIOGenericFMLAHistory HT
			On	HT.mapJobId = @LOAJobNumber 
			And	HT.mapDirectionFlag = 0 
			And	HT.mapActionCode = 'T'
			And HT.mapArchiveIsCurrent = 1
			And HT.KeyField1 = H.KeyField1
			And HT.KeyField2 = H.KeyField2
			And HT.KeyField3 = H.KeyField3

		Set @varLogMsg = @varLogMsg + ' - ' + convert(varchar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Create LOA Table
		*******************************************************************/	
		Set @varLogMsg = 'Create LOA Table'

		create table #LOA
		(
			mapACtionCode VarChar (1),
			KeyField1 varchar(255),
			KeyField2 varchar(255),
			KeyField3 varchar(255),
			SpreadsheetKey varchar(255),
			Worker varchar(255),
			RequestLeaveOfAbsenceID varchar(255),
			Correction varchar(255),
			LeaveOfAbsenceType varchar(255),
			LeaveReason varchar(255),
			PositionID varchar(255),
			FirstDayOfLeave varchar(255),
			LastDayOfWork varchar(255),
			EstimatedLastDayOfLeave varchar(255),
			WorkRelated varchar(255)
		)

		insert into #LOA
		select
			mapActionCode,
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
			Field11
		From ArchiveDataIOGenericFMLA
		Where	mapJobID = @LOAJobNumber
			and mapRecordType = 'DT'

		Set @varLogMsg = @varLogMsg + ' - ' + convert(varchar,@@RowCount)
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
			Field2)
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
			Convert(VarChar(10), @RunDate, 120)								-- Create Date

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
		Left  Join DataIOFMLEventSTDClaim STD
			On	STD.mapJobId = Lv.mapJobId
			And	STD.EventId = Lv.EventId
		Left Join DataIOClaimantInfo CLI
			On	CLI.mapJobID = Clm.mapJobID
			And CLI.ClaimID = Clm.ClaimID
			And CLI.DisabilityCertifyEndDate >= Lv.EndDate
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
		 Build Protection Type List
		*******************************************************************/
		Set @varLogMsg = 'Build Protection Type List'

		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			LPT.LongDescription,
			Max (LPPS.ProtectionStatusDescription) As ProtectionStatusDescription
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
		Where	LPPS.mapJobID = @intJobID
			And LPPS.ProtectionStatusDescription Like 'Approved%'
		Group By
			LPPS.EventID,
			LPPS.PeriodID,
			LPT.LongDescription

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Build Protection Type List STD
		*******************************************************************/
		Set @varLogMsg = 'Build Protection Type List'

		Insert Into #TmpProtections
		Select Distinct
			Lv.EventID,
			Lv.PeriodID,
			'STD',
			TC.LeaveStatus
		From DataIOFMLLeave Lv
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Lv.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Inner Join #TmpClaims TC
			On	TC.EventId = Lv.EventId
			And	TC.PeriodId = Lv.PeriodId
		Where	Lv.mapJobID = @intJobID
			And CL.LongDescription Like '%STD%'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Create Table 
		*******************************************************************/

		Set @varLogMsg = 'Write Detail Records'
		Create NonClustered Index ix_TmpProtections
		On #TmpProtections ([LongDescription],[ProtectionStatusDescription])
		Include ([EventID],[PeriodID])

		Create NonClustered Index ix_TmpProtections_2
		On #TmpProtections ([EventID],[PeriodID],[ProtectionStatusDescription])
		Include ([LongDescription])

		create table #DataIOGenericFMLA
		(
			KeyField1		varchar(255),
			KeyField2		varchar(255),
			KeyField3		varchar(255),
			Field1			varchar(255),
			Field2			varchar(255),
			Field3			varchar(255),
			Field4			varchar(255),
			Field5			varchar(255),
			Field6			varchar(255),
			Field7			varchar(255),
			Field12			varchar(255)
		)

		/******************************************************************
		 Build Leaves List
		*******************************************************************/
		Set @varLogMsg = 'Build Leaves List'

		Select Distinct
			Cast (L.EventId As VarChar) + '-'
			  + Right ('00' + Cast (L.PeriodId As VarChar),2) + '-'
			  + Case 
				When LPT.LongDescription = 'MSK Medical Leave' Then 'CORP MEDICAL'
				When LPT.LongDescription = 'MSK Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When LPT.LongDescription = 'MSK RS/RF Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When LPT.LongDescription = 'MSK Graduate Medical Education' Then 'GME'
				When LPT.LongDescription Like 'MSK Paid Parental%' Then 'CORP PAID'
				When LPT.LongDescription Like '%FML%' And L.PeriodTypeCode = 'FULL' Then 'FML'
				When LPT.LongDescription Like '%FML%' And L.PeriodTypeCode <> 'FULL' Then 'FML'
				When LPT.LongDescription = 'STD' And IA.PolicyId = '00211600' Then 'STD'
				When LPT.LongDescription = 'STD' And IA.PolicyId In ('00211599','00425598') And IP.EligibilityGroupLabelCode In ('015', '016', '017', '018') Then 'STD'
				When LPT.LongDescription = 'STD' And IA.PolicyId In ('00211599','00425598') Then 'STD'
				When LPT.LongDescription = 'STD' And IA.PolicyId = '00224597' Then 'STD'
				When LPT.LongDescription = 'NJ Family Leave Act' Then 'STATE'
				When LPT.LongDescription = 'NY Paid Family Leave' Then 'PFL'
				Else 'OTHER'
			  End + '-'
			  + Case L.PeriodTypeCode
					When 'INT'Then 'I' 
					When 'FULL'Then 'C'
					When 'RED' Then 'R'
				End
			  + Case When LPT.LongDescription = 'STD' Then
					  Case
							When IA.PolicyId = '00211600' Then '-NJ'
							When IA.PolicyId In ('00211599','00425598') And IP.EligibilityGroupLabelCode In ('015', '016', '017', '018') Then '-Non NY/Non NJ'
							When IA.PolicyId In ('00211599','00425598') Then '-NY'
							When IA.PolicyId = '00224597' Then '-SI'
							Else ''
						End
			  Else ''
			End As RequestLeaveOfAbsenceID,
			SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
				When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
				When 'APPROVED-NON COUNT' Then '5Approved'
				When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
				When 'Cancelled-Error' Then '3'+LPPS.ProtectionStatusDescription
				When 'Cancelled' Then '2'+LPPS.ProtectionStatusDescription
				When 'Denied' Then '1'+LPPS.ProtectionStatusDescription
				Else '4Pending'
			End),6,25) As LeaveStatus
		Into #TmpProtectionsAll
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Left Join #TmpClaims STD
			On	STD.EventId = L.EventId
			And	STD.PeriodId = L.PeriodId
		Left Join DataIOIndividualAgreement IA
			On	IA.mapJobID = L.mapJobID  
			And	IA.ClaimID = STD.ClaimID  
		Left Join DataIOIndividualPlan IP
			On	IP.mapJobId = L.mapJobId
			And	IP.ClaimId = STD.ClaimId
		Where	LPPS.mapJobID = @intJobID
		Group By
			Cast (L.EventId As VarChar) + '-'
			  + Right ('00' + Cast (L.PeriodId As VarChar),2) + '-'
			  + Case 
				When LPT.LongDescription = 'MSK Medical Leave' Then 'CORP MEDICAL'
				When LPT.LongDescription = 'MSK Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When LPT.LongDescription = 'MSK RS/RF Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When LPT.LongDescription = 'MSK Graduate Medical Education' Then 'GME'
				When LPT.LongDescription Like 'MSK Paid Parental%' Then 'CORP PAID'
				When LPT.LongDescription Like '%FML%' And L.PeriodTypeCode = 'FULL' Then 'FML'
				When LPT.LongDescription Like '%FML%' And L.PeriodTypeCode <> 'FULL' Then 'FML'
				When LPT.LongDescription = 'STD' And IA.PolicyId = '00211600' Then 'STD'
				When LPT.LongDescription = 'STD' And IA.PolicyId In ('00211599','00425598') And IP.EligibilityGroupLabelCode In ('015', '016', '017', '018') Then 'STD'
				When LPT.LongDescription = 'STD' And IA.PolicyId In ('00211599','00425598') Then 'STD'
				When LPT.LongDescription = 'STD' And IA.PolicyId = '00224597' Then 'STD'
				When LPT.LongDescription = 'NJ Family Leave Act' Then 'STATE'
				When LPT.LongDescription = 'NY Paid Family Leave' Then 'PFL'
				Else 'OTHER'
			  End + '-'
			  + Case L.PeriodTypeCode
					When 'INT'Then 'I' 
					When 'FULL'Then 'C'
					When 'RED' Then 'R'
				End
			  + Case When LPT.LongDescription = 'STD' Then
					  Case
							When IA.PolicyId = '00211600' Then '-NJ'
							When IA.PolicyId In ('00211599','00425598') And IP.EligibilityGroupLabelCode In ('015', '016', '017', '018') Then '-Non NY/Non NJ'
							When IA.PolicyId In ('00211599','00425598') Then '-NY'
							When IA.PolicyId = '00224597' Then '-SI'
							Else ''
						End
			  Else ''
			End

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Write Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records'

		insert into #DataIOGenericFMLA
		Select Distinct
			Lv.EventId,																															-- KeyField1
			Lv.PeriodId,																														-- KeyField2
			Cast (Lv.EventId As VarChar) + '-'
			  + Right ('00' + Cast (LV.PeriodId As VarChar),2) + '-'
			  + Case 
				When Prot.LongDescription = 'MSK Medical Leave' Then 'CORP MEDICAL'
				When Prot.LongDescription = 'MSK Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When Prot.LongDescription = 'MSK RS/RF Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When Prot.LongDescription = 'MSK Graduate Medical Education' Then 'GME'
				When Prot.LongDescription Like 'MSK Paid Parental%' Then 'CORP PAID'
				When Prot.LongDescription Like '%FML%' And Lv.PeriodTypeCode = 'FULL' Then 'FML'
				When Prot.LongDescription Like '%FML%' And Lv.PeriodTypeCode <> 'FULL' Then 'FML'
				When Prot.LongDescription = 'STD' And IA.PolicyId = '00211600' Then 'STD'
				When Prot.LongDescription = 'STD' And IA.PolicyId In ('00211599','00425598') And IP.EligibilityGroupLabelCode In ('015', '016', '017', '018') Then 'STD'
				When Prot.LongDescription = 'STD' And IA.PolicyId In ('00211599','00425598') Then 'STD'
				When Prot.LongDescription = 'STD' And IA.PolicyId = '00224597' Then 'STD'
				When Prot.LongDescription = 'NJ Family Leave Act' Then 'STATE'
				When Prot.LongDescription = 'NY Paid Family Leave' Then 'PFL'
				Else 'OTHER'
			  End + '-'
			  + Case Lv.PeriodTypeCode
					When 'INT'Then 'I' 
					When 'FULL'Then 'C'
					When 'RED' Then 'R'
				End
			  + Case When Prot.LongDescription = 'STD' Then
					  Case
							When IA.PolicyId = '00211600' Then '-NJ'
							When IA.PolicyId In ('00211599','00425598') And IP.EligibilityGroupLabelCode In ('015', '016', '017', '018') Then '-Non NY/Non NJ'
							When IA.PolicyId In ('00211599','00425598') Then '-NY'
							When IA.PolicyId = '00224597' Then '-SI'
							Else ''
						End
			  Else ''
			End,																																-- KeyField3
			0,																																	-- Spreassheet Key
			Rtrim(Ind.EmployeeID),																												-- Worker
			Convert (Varchar(10) ,DateAdd (dd,1,Lv.EndDate),120),																				-- First Day Back At Work
			1,																																	-- Row ID
			Cast (Lv.EventId As VarChar) + '-'
			  + Right ('00' + Cast (LV.PeriodId As VarChar),2) + '-'
			  + Case 
				When Prot.LongDescription = 'MSK Medical Leave' Then 'CORP MEDICAL'
				When Prot.LongDescription = 'MSK Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When Prot.LongDescription = 'MSK RS/RF Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When Prot.LongDescription = 'MSK Graduate Medical Education' Then 'GME'
				When Prot.LongDescription Like 'MSK Paid Parental%' Then 'CORP PAID'
				When Prot.LongDescription Like '%FML%' And Lv.PeriodTypeCode = 'FULL' Then 'FML'
				When Prot.LongDescription Like '%FML%' And Lv.PeriodTypeCode <> 'FULL' Then 'FML'
				When Prot.LongDescription = 'STD' And IA.PolicyId = '00211600' Then 'STD'
				When Prot.LongDescription = 'STD' And IA.PolicyId In ('00211599','00425598') And IP.EligibilityGroupLabelCode In ('015', '016', '017', '018') Then 'STD'
				When Prot.LongDescription = 'STD' And IA.PolicyId In ('00211599','00425598') Then 'STD'
				When Prot.LongDescription = 'STD' And IA.PolicyId = '00224597' Then 'STD'
				When Prot.LongDescription = 'NJ Family Leave Act' Then 'STATE'
				When Prot.LongDescription = 'NY Paid Family Leave' Then 'PFL'
				Else 'OTHER'
			  End + '-'
			  + Case Lv.PeriodTypeCode
					When 'INT'Then 'I' 
					When 'FULL'Then 'C'
					When 'RED' Then 'R'
				End
			  + Case When Prot.LongDescription = 'STD' Then
					  Case
							When IA.PolicyId = '00211600' Then '-NJ'
							When IA.PolicyId In ('00211599','00425598') And IP.EligibilityGroupLabelCode In ('015', '016', '017', '018') Then '-Non NY/Non NJ'
							When IA.PolicyId In ('00211599','00425598') Then '-NY'
							When IA.PolicyId = '00224597' Then '-SI'
							Else ''
						End
			  Else ''
			End,																																-- Request Leave of Absences ID
			'N',																																-- Correction
			Convert (Varchar(10) ,Cast (Lv.EndDate As DateTime), 120),																			-- Actual Last Day of Leave
			'New Rows'
		From DataIOFMLLeave Lv
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId= Lv.mapJobId
			And	Ev.EventId = Lv.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Lv.mapJobID
			And Emp.PartyID = Ev.EmployeePartyId
		Inner Join DataIOTCSDemo Ind
			On Ind.mapJobID = Lv.mapJobID
			And Ind.EmployeeTaxpayerID = Emp.TaxPayerID
		Inner Join DataIOFMLRefReasonForLeave RSN
			On	RSN.ID = Ev.ReasonForLeaveID
			And	RSN.mapJobID = Ev.mapJobId
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Inner  Join #TmpProtections Prot
			On	Prot.EventId = Lv.EventId
			And Prot.PeriodId = Lv.PeriodId
			And Prot.LongDescription <> 'NY State DBL/PFL Combined'
		Left Join #TmpClaims STD
			On	STD.EventId = Lv.EventId
			And	STD.PeriodId = Lv.PeriodId
		Left Join DataIOIndividualAgreement IA
			On	IA.mapJobID = Lv.mapJobID  
			And	IA.ClaimID = STD.ClaimID  
		Left Join DataIOIndividualPlan IP
			On	IP.mapJobId = Lv.mapJobId
			And	IP.ClaimId = STD.ClaimId
		Left Join #TmpProtections ProtPFL
			On	ProtPFL.EventId = Lv.EventId
			And ProtPFL.PeriodId = Lv.PeriodId
			And ProtPFL.LongDescription = 'NY State DBL/PFL Combined'
		Where Lv.mapjobid = @intJobID 
			And Convert (VarChar,Cast (Ev.BeginDate As DateTime),112) >= '20180401'
			And Cast (Lv.BeginDate As DateTime) <= @runDate
			And Prot.ProtectionStatusDescription Like 'Approved%'
			And DateAdd (dd,1,Lv.EndDate) <= @runDate
			And Not (ProtPFL.EventId Is Not Null And Prot.LongDescription = 'STD')
			And Not (Lv.PeriodTypeCode = 'RED' And DateAdd (dd,1,Lv.EndDate) > @runDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/******************************************************************
		 Write LOA Missing Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write LOA Missing Detail Records'

		Insert Into #DataIOGenericFMLA
		Select KeyField1,																															-- KeyField1
			KeyField2,																																-- KeyField2
			KeyField3,																																-- KeyField3
			0,																																		-- Spreassheet Key
			Worker,																																	-- Worker
			Case
				When L.RequestLeaveOfAbsenceID Not Like '%STD%' And IsNull (T.LeaveStatus,Lv.CurrentStatus) In ('DENIED','CANCELLED-ERROR','DENIED') Then Convert (Varchar(10) ,DateAdd (dd,1,convert(datetime,L.FirstDayOfLeave)),120)
				When L.RequestLeaveOfAbsenceID Not Like '%STD%' And L.mapActionCode = 'T' Then Convert (Varchar(10) ,DateAdd (dd,1,convert(datetime,L.FirstDayOfLeave)),120)
				When L.RequestLeaveOfAbsenceID Not Like '%STD%' And Ev.OpenLeaveIndicatorCode = 'C' And Ev.ClosedReasonCode = 'ERROR' Then Convert (Varchar(10) ,DateAdd (dd,1,convert(datetime,L.FirstDayOfLeave)),120)
				Else Convert (Varchar(10) ,DateAdd (dd,1,convert(datetime,EstimatedLastDayOfLeave)),120)
			End,																																	-- First Day Back At Work
			1,																																		-- Row ID
			L.RequestLeaveOfAbsenceID,																												-- Request Leave of Absences ID
			'N',																																	-- Correction
			Case
				When L.RequestLeaveOfAbsenceID Not Like '%STD%' And IsNull (T.LeaveStatus,Lv.CurrentStatus) In ('DENIED','CANCELLED-ERROR') Then L.FirstDayOfLeave
				When L.RequestLeaveOfAbsenceID Not Like '%STD%' And L.mapActionCode = 'T' Then L.FirstDayOfLeave
				When L.RequestLeaveOfAbsenceID Not Like '%STD%' And Ev.OpenLeaveIndicatorCode = 'C' And Ev.ClosedReasonCode = 'ERROR' Then L.FirstDayOfLeave
				Else Convert (Varchar(10) ,Cast (EstimatedLastDayOfLeave As DateTime), 120)
			End,																																	-- Actual Last Day of Leave
			Case
				When L.RequestLeaveOfAbsenceID Not Like '%STD%' And IsNull (T.LeaveStatus,Lv.CurrentStatus) In ('DENIED','CANCELLED-ERROR') Then 'Leave Denied'
				When L.RequestLeaveOfAbsenceID Not Like '%STD%' And L.mapActionCode = 'T' Then 'Termed Record' 
				When L.RequestLeaveOfAbsenceID Not Like '%STD%' And Ev.OpenLeaveIndicatorCode = 'C' And Ev.ClosedReasonCode = 'ERROR' Then 'Closed Error'
				Else 'Close in past'
			End
		From #LOA l
		Inner join DataIOFMLEvent Ev
			On	Ev.mapJobId = @intJobId
			And	Ev.EventId = L.KeyField1
		Inner join DataIOFMLLeave LV
			On	Lv.mapJobId = @intJobId
			And	Lv.EventId = L.KeyField1
			And	Lv.PeriodId = L.KeyField2
		Left Join #TmpProtectionsAll T
			On	T.RequestLeaveOfAbsenceID = L.RequestLeaveOfAbsenceID
		Where Not Exists (	Select *
							From #DataIOGenericFMLA d
							Where	l.KeyField1 = d.KeyField1
								And l.KeyField2 = d.KeyField2
								And l.keyField3 = d.KeyField3)
			And (	DateAdd (dd,1,convert(datetime,EstimatedLastDayOfLeave)) <= @runDate
				 or (	L.RequestLeaveOfAbsenceID Not Like '%STD%'
					And (	IsNull (T.LeaveStatus,Lv.CurrentStatus) In ('DENIED','CANCELLED-ERROR','DENIED')
						 or L.mapActionCode = 'T'
						 or (	OpenLeaveIndicatorCode = 'C'
							And ClosedReasonCode = 'ERROR'))))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Write All Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write All Detail Records'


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
			Field12)
		select Distinct
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,	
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
			Field12
		from #DataIOGenericFMLA

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		Delete
		From ArchiveDataIOGenericFMLA
		Where	mapJobId = @LOAJobNumber 
			And	mapDirectionFlag = 0

		drop table #LOA
		drop table #DataIOGenericFMLA
		drop table #TmpClaims
		drop table #TmpProtections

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
