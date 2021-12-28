Create Procedure stage.sp_TCS_JobLogic_MSKCC_LOA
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
	Declare @RecCount				Int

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

		Set @RecCount = @@RowCount 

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

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RecCount + @@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Write Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records'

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
			Field11)
		Select Distinct
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,																																-- mapErrorCode
			Lv.EventId,																															-- KeyField1
			Lv.PeriodId,																														-- KeyField2
			Cast (Lv.EventId As VarChar) + '-'
			  + Right ('00' + Cast (LV.PeriodId As VarChar),2) + '-'
			  + Case 
				When Prot.LongDescription = 'MSK Medical Leave' Then 'CORP MEDICAL'
				When Prot.LongDescription = 'MSK Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When Prot.LongDescription = 'MSK RS/RF Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When Prot.LongDescription =  'MSK Graduate Medical Education' Then 'GME'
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
			0,																																	-- Spreadsheet Key
			Rtrim(Ind.EmployeeID),																												-- Worker
			Cast (Lv.EventId As VarChar) + '-'
			  + Right ('00' + Cast (LV.PeriodId As VarChar),2) + '-'
			  + Case 
				When Prot.LongDescription = 'MSK Medical Leave' Then 'CORP MEDICAL'
				When Prot.LongDescription = 'MSK Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When Prot.LongDescription = 'MSK RS/RF Parental Leave for Research Scholars and Research Fellows Only' Then 'CORP PARENTAL'
				When Prot.LongDescription =  'MSK Graduate Medical Education' Then 'GME'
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
			End,																																-- Leave Reason
			'N',																																-- Correction
			Case 
				When Prot.LongDescription = 'MSK Medical Leave' Then 'MSK Medical Leave'
				When Prot.LongDescription = 'MSK Parental Leave for Research Scholars and Research Fellows Only' And Lv.PeriodTypeCode = 'FULL' Then 'MSK Parental Continuous Leave (RS/RF)'
				When Prot.LongDescription = 'MSK Parental Leave for Research Scholars and Research Fellows Only' And Lv.PeriodTypeCode <> 'FULL' Then 'MSK Parental Intermittent Leave (RS/RF)'
				When Prot.LongDescription = 'MSK RS/RF Parental Leave for Research Scholars and Research Fellows Only' And Lv.PeriodTypeCode = 'FULL' Then 'MSK Parental Continuous Leave (RS/RF)'
				When Prot.LongDescription = 'MSK RS/RF Parental Leave for Research Scholars and Research Fellows Only' And Lv.PeriodTypeCode <> 'FULL' Then 'MSK Parental Intermittent Leave (RS/RF)'
------------------
--				When Prot.LongDescription = 'GME Paid Parental Leave' And Lv.PeriodTypeCode = 'FULL' Then 'GME Parental Continuous Leave (RS/RF)'
--				When Prot.LongDescription = 'GME Paid Parental Leave' And Lv.PeriodTypeCode <> 'FULL' Then 'GME Parental Intermittent Leave (RS/RF)'
				When Prot.LongDescription = 'MSK Graduate Medical Education' And Lv.PeriodTypeCode = 'FULL' Then 'GME Paid Parental Continuous Leave'
				When Prot.LongDescription = 'MSK Graduate Medical Education' And Lv.PeriodTypeCode <> 'FULL' Then 'GME Paid Parental Intermittent Leave'
				When Prot.LongDescription Like 'MSK Paid Parental%' And Lv.PeriodTypeCode = 'FULL' Then 'MSK Paid Parental Continuous Leave'
				When Prot.LongDescription Like 'MSK Paid Parental%' And Lv.PeriodTypeCode <> 'FULL' Then 'MSK Paid Parental Intermittent Leave'
-----------------------
				When Prot.LongDescription Like '%FML%' And Lv.PeriodTypeCode = 'FULL' Then 'FMLA Continuous Leave'
				When Prot.LongDescription Like '%FML%' And Lv.PeriodTypeCode <> 'FULL' Then 'FMLA Intermittent Certified Period'
				When Prot.LongDescription = 'STD' And IA.PolicyId = '00211600' Then 'STD (NJ)'
				When Prot.LongDescription = 'STD' And IA.PolicyId In ('00211599','00425598') And IP.EligibilityGroupLabelCode In ('015', '016', '017', '018') Then 'STD (Non NY/Non NJ)'
				When Prot.LongDescription = 'STD' And IA.PolicyId In ('00211599','00425598') Then 'STD (NY)'
				When Prot.LongDescription = 'STD' And IA.PolicyId = '00224597' Then 'STD (SI)'
				When Prot.LongDescription = 'NJ Family Leave Act' Then 'NJ Family Leave'
				When Prot.LongDescription = 'NY Paid Family Leave' Then	Case When Lv.PeriodTypeCode = 'INT' Then 'NY Paid Family Intermittent Leave' Else 'NY Paid Family Leave' End
				When Prot.LongDescription = 'NY Family Leave' Then	Case When Lv.PeriodTypeCode = 'INT' Then 'NY Family Intermittent Leave' Else 'NY Family Leave' End
				Else 'Other Protected Leave'
			 End,																																--Leave of Absence Type
			Case
				When RSN.CategoryDescription = 'Family' Then 'Family'
				When RSN.ShortDescription In ('NEWBORN RELATIVE')  Then 'Family'
				Else 'Self'
			End,																																-- Leave Reason
			Null,																																-- Position ID
			Convert (Varchar(10) ,Cast (Lv.BeginDate As DateTime), 120),																		-- First Day of Leave
			Case When Lv.PeriodTypeCode <> 'INT' Then 
				Case
					When Cast (Ev.LastWorkDate As DateTime) > Cast (Lv.BeginDate As DateTime) Then Convert (Varchar(10) ,DateAdd (dd, -1,Cast (Lv.BeginDate As DateTime)), 120)
					Else Convert (Varchar(10) ,Cast (Ev.LastWorkDate As DateTime), 120)
				End
			End,																																-- Last Day of Work
			Case
				When Cast (Lv.EndDate As DateTime) = '3000-12-31' Then Null
				Else Convert (Varchar(10) ,Cast (Lv.EndDate As DateTime), 120)
			End,																																-- Estimate Last Day of Leave
			Case When CL.LongDescription like '%WC%' Then 'True' Else 'False' End																-- Work Related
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
--			And Year (Lv.BeginDate) = Year (@runDate) 
			And Cast (Lv.BeginDate As DateTime) <= @runDate
			And Prot.ProtectionStatusDescription Like 'Approved%'
			And Not (ProtPFL.EventId Is Not Null And Prot.LongDescription = 'STD')
			And Not (Lv.PeriodTypeCode = 'RED' And Cast (Lv.EndDate As DateTime) > @runDate)
			And Not (Cast (IsNull (Lv.EndDate,'3000-12-31') As DateTime) = '3000-12-31'  And  Prot.LongDescription = 'STD')
			And Case
				When Cast (Lv.EndDate As DateTime) = '3000-12-31' Then Null
				Else Convert (Varchar(10) ,Cast (Lv.EndDate As DateTime), 120)
			End Is Not Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Error PFL Leaves with no current Classification
		*******************************************************************/
		Set @varLogMsg = 'Error PFL Leaves with no current Classification'

		Update D
			Set mapErrorCode = '77',
				Field50 = @varLogMsg
		From DataIOGenericFMLA D
		Where D.mapJobId = @intJobId
			And D.mapRecordType = 'DT'
			And D.Field3 Like '%PFL%'
			And D.Field5 = 'Other Protected Leave'
		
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

exec dba.stagetodbo
Go
