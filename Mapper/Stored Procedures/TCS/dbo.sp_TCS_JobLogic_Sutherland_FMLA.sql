Create Procedure stage.sp_TCS_JobLogic_Sutherland_FMLA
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
	Purpose	:	This Proc will run job-specific logic for Sutherland FMLA Change Report

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	07-Apr-2021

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
		  Rollup Leave Treatments
		*******************************************************************/	
		Set @varLogMsg = 'Rollup Leave Treatments'

		Create Table #TmpDataIOFMLLeaveTreatmentDetails (
			LeaveTreatmentDetailIdx Int Identity (1,1),
			EventId Int,
			PeriodId Int ,
			LeaveCertificationBeginDate Date,
			LeaveCertificationEndDate Date ,
			EpisodeSchedule VarChar (255),
			TreatmentSchedule VarChar (255))

		Insert Into #TmpDataIOFMLLeaveTreatmentDetails (
			EventId,
			PeriodId,
			LeaveCertificationBeginDate,
			LeaveCertificationEndDate,
			EpisodeSchedule,
			TreatmentSchedule)
		Select Distinct
			LT.EventId,
			LT.PeriodId,
			Convert (VarChar,LT.LeaveCertificationBeginDate,101) As LeaveCertificationBeginDate,
			Convert (VarChar,LT.LeaveCertificationEndDate,101) As LeaveCertificationEndDate,
			LT.EpisodeSchedule As EpisodeSchedule,
			LT.TreatmentSchedule As TreatmentSchedule
		From DataIOFMLLeaveTreatmentDetails LT
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId= LT.mapJobId
			And	Lv.EventId = LT.EventId
			And Lv.PeriodId = LT.PeriodId
		Where LT.mapJobId= @intJobId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		  Remove Blank Leave Treatments
		*******************************************************************/	
		Set @varLogMsg = 'Remove Blank Leave Treatments'	

		Delete LT
		From #TmpDataIOFMLLeaveTreatmentDetails LT
		Inner Join #TmpDataIOFMLLeaveTreatmentDetails LT2
			On	LT2.EventId = LT.EventId
			And	LT2.PeriodId = LT.PeriodId
			And	LT2.LeaveCertificationBeginDate Is Not Null
			And LT2.LeaveCertificationEndDate Is Not Null
		Where 
				LT.LeaveCertificationBeginDate Is Null
			And LT.LeaveCertificationEndDate Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/***************************************************
		Create Status Reason Lookup Table
		***************************************************/
		Set @varLogMsg = 'Create Status Reason Lookup Table'

		Declare @StatusReasonList Table (	EventId Int,
											PeriodId Int,
											Status VarChar(80),
											StatusReason VarChar(60))

		Insert Into @StatusReasonList
		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			Rtrim (LPPS.ProtectionStatusDescription),
			Rtrim (PSR.LongDescription)
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Left Outer Join DataIOFMLRefProtectionStatusReason PSR
			On	PSR.mapJobID = LPPS.mapJobId
			And PSR.ID = LPPS.ProtectionStatusReasonID
		Where LPPS.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/***************************************************
		Create Protections Lookup Table
		***************************************************/
		Set @varLogMsg = 'Create Protections Lookup Table'

		Declare @ProtectionsList Table (	EventId Int,
											PeriodId Int,
											Status VarChar(80),
											Protection VarChar(100))

		Insert Into @ProtectionsList
		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			Rtrim (LPPS.ProtectionStatusDescription),
			Rtrim (LPT.longdescription)
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Where LPPS.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		/******************************************************************
		  Write Detail Leaves
		*******************************************************************/	
		Set @varLogMsg = 'Write Detail Leaves'	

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
			Field22,
			Field23,
			Field24,
			Field25,
			Field26,
			Field27,
			Field28,
			Field29,
			Field30,
			Field34,
			Field35,
			Field31,
			Field32,
			Field33,
			Field38)
		Select Distinct
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,																																-- mapErrorCode
			Ev.EventId,																															-- KeyField1
			Lv.PeriodId,																														-- KeyField2
			Case
				When LT.EventId Is Null Then Cast (Lv.PeriodId As VarChar(3))
				Else Convert (VarChar,LeaveCertificationBeginDate,101) + ' - ' + Convert (VarChar,LeaveCertificationEndDate,101)
			+ IsNull (LT.EpisodeSchedule,'') + IsNull (LT.TreatmentSchedule,'')
			End,																																-- KeyField3
			Convert (Varchar,Cast (Ev.RequestDate As Date),101),																				-- Leave request date
			RG.ShortName,																														-- Report Group
			TCSDemo.WorkStateProvince,																											-- Work State
			Emp.EmployeeId,																														-- Employee ID 
			Rtrim (dbo.mapProperCase (Emp.LastName)) + ', ' + Rtrim (dbo.mapProperCase (Emp.FirstName)),										-- Name
			Case TCSFMLA2.SalaryorHourlyWageIndicator
				When 'H' Then 'Hourly'
				When 'S' Then 'Salary'
			End,																																-- Hourly/Salary
			RSN.ShortDescription,																												-- Leave Reason
/*
			Case
				When RSN.ShortDescription = 'Pandemic' Then Ev.LeaveDescription
			End,																																-- Pandemic Leave Reason
*/
			Case 
				When Ev.LeaveDescription In ('School/business closure','Coronavirus','EE quarantine - not sick','Other quarantine - not sick',
											'Other','EE quarantine - sick','Other quarantine - sick') or RSN.ShortDescription = 'Pandemic' Then Ev.LeaveDescription 
			End,																											-- Pandemic Leave Reason
			Case Lv.PeriodTypeCode
				When 'INT' Then 'Intermittent'
				When 'RED' Then 'Reduced'
				Else 'Continuous'
			End,																																-- Leave Sched. Type
			Case Ev.OpenLeaveIndicatorCode
				When 'C' Then 'CL'
				Else 'OP'
			End,																																-- Leave Event Status
			dbo.mapProperCase (Lv.CurrentStatus),																								-- Leave Period Status
			Stuff((Select Distinct ( ',' + LST.StatusReason)
					From @StatusReasonList LST
					Where	LST.EventID= LV.EventID
						And	LST.PeriodId= LV.PeriodID
						And	LST.Status = LV.CurrentStatus
					For XML Path('')),1,1,''),																									-- Period Status Reason 
			Convert (VarChar,IsNull ((Select Max (UpdateDate)
			From DataIOFMLLeaveProtectionStatus
			Where	mapjobid = @intJobID 
				And EventID = Lv.EventID
				And	PeriodID = Lv.PeriodID),Lv.UpdateDate),101),															-- Leave Period Status  Date
			Ev.EventId,																															-- Leave #
			Lv.PeriodId,																														-- Leave Period
			Case Lv.PeriodTypeCode
				When 'RED' Then Lv.HoursPerWeekScheduledOffQuantity
			End,																																-- RS Hours
			Convert (Varchar,Cast (Lv.BeginDate As Date),101),																					-- Leave Period Start
			Case
				When Lv.EndDate Not Like '3000%' Then Convert (Varchar,Cast (Lv.EndDate As Date),101)
			End,																																-- Leave Period End
			STD.ClaimId,																														-- STD Claim #
			Convert (VarChar,CLI.DisabilityBeginDate,101),																						-- STD DOD
			Upper (Left (M.OCICurrentStatus,2)),																								-- STD Status
			M.OCIStatusReason,																													-- STD Status Reason
			Convert(VarChar(10), CS.ClaimStatusEffectiveDate, 101),																				-- STD status date
			Convert(VarChar(10), CLI.DisabilityCertifyEndDate, 101),																			-- STD Approved Thru
			Convert (Varchar,Cast (Ev.RTWDate As Date),101),																					-- Leave RTW Date
			Case Ev.RTWDateTypeCode
				When 'P' Then 'Projected'
				When 'V' Then 'Verified'
				When 'C' Then 'Confirmed'
			End,																																-- Leave RTW Status
			Rtrim (dbo.mapProperCase (Ev.SpecialistLastName)) + ', ' + Rtrim (dbo.mapProperCase (Ev.SpecialistFirstName)),						-- Name
--			TCSFMLA1.EmployeeHomeEmail,																											-- EE home email address
			Emp.HomeEmail,
			Case When RSN.ShortDescription = 'ADA' Then 'ADA' Else RLC.LongDescription End,														-- Leave Classification
--			RLC.LongDescription,																												-- Leave Classification
			Stuff((Select Distinct ( ',' + LST.Protection)
					From @ProtectionsList LST
					Where	LST.EventID= LV.EventID
						And	LST.PeriodId= LV.PeriodID
						And	LST.Status = LV.CurrentStatus
					For XML Path('')),1,1,''),																									-- Leave Protections
			Convert (VarChar,LeaveCertificationBeginDate,101),																					-- Leave Certification Begin Date
			Convert (VarChar,LeaveCertificationEndDate,101),																					-- Leave Certification End Date
			LT.EpisodeSchedule,																													-- Leave Episode Detail
			LT.TreatmentSchedule,																												-- Leave Treatment Detail
			Null,																																-- New/Change identifier (N, C or blank)
			Case Ev.OpenLeaveIndicatorCode
				When 'C' Then 'CL'
				Else 'OP'
			End																																	-- Leave Event Status
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EVentId = Ev.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyID = Ev.EmployeePartyId
		Left Join DataIOFMLPolicyHolderReportGroup RG
			On	RG.mapJobId = Ev.mapJobId
			And RG.REportGroupId = Emp.ReportGroupId
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = Ev.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Emp.TaxpayerId
		Left Join DataIOTCSFMLA1 TCSFMLA1
			On	TCSFMLA1.mapJobId = Ev.mapJobId
			And TCSFMLA1.EmployeeID = TCSDemo.EmployeeID
		Left Join DataIOTCSFMLA2 TCSFMLA2
			On	TCSFMLA2.mapJobId = Ev.mapJobId
			And TCSFMLA2.EmployeeID = TCSDemo.EmployeeID
		Left Outer Join DataIOFMLRefReasonForLeave RSN
			On	RSN.ID = Ev.ReasonForLeaveID
			And	RSN.mapJobID = Ev.mapJobId
		Left Join #TmpDataIOFMLLeaveTreatmentDetails LT
			On	LT.EventId = Ev.EventId
			And LT.PeriodId = Lv.PeriodId	
			And LT.LeaveCertificationBeginDate Is Not Null
			And LT.LeaveCertificationEndDate Is Not Null
		Left Join DataIOFMLEventSTDClaim STD
			On STD.mapJobId = Ev.mapJobId
			And STD.EventId = Ev.EventId
			And STD.ClaimId = (Select Top 1 STD2.ClaimId
									From DataIOFMLEventSTDClaim STD2
									Where	STD2.mapJobId = STD.mapJobId
										And STD2.EventId = STD.EventId
										And STD2.ClaimId <> 0
									Order By STD2.CreateDate Desc)
		Left Join DataIOClaim CL
			On	CL.mapJobId = Ev.mapJobId
			And	CL.ClaimId = STD.ClaimId
		Left Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
			And CLI.BeginRowDate = (Select Max(BeginRowDate) From DataIOClaimantInfo Where ClaimID=CLI.ClaimID And mapJobID = CLI.mapJobID)
		Left Join DataIOClaimStatus CS
			On	CS.mapJobID = CL.mapJobID
			And CS.ClaimID = CL.ClaimID
			And CS.BeginRowDate = (Select Max(BeginRowDate) From DataIOClaimStatus Where ClaimID=CLI.ClaimID And mapJobID = CLI.mapJobID)
		Left Join carOCIBASClaimStatusMapping M
			On	M.BASEventCode = CS.ClaimStatusEventCode
			And M.BASTypeCode = CS.ClaimStatusTypeCode
			And M.BASReasonCode = CS.ClaimStatusReasonCode
		Inner Join DataIOFMLRefLeaveClassification RLC
			On	RLC.mapJobID = Lv.mapJobID
			and RLC.ClassificationID = Lv.ClassificationID
		Where Ev.mapjobid = @intJobId
			And Cast (Lv.BeginDate As Date) <= DateAdd (dd,30,@RunDate)
--			And Cast (Ev.BeginDate As Date) >= '2019-01-01'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		  Write Detail Claims
		*******************************************************************/	
		Set @varLogMsg = 'Write Detail Claims'	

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
			Field38)
		Select Distinct
			@intJobID,																										-- mapJobID
			@intJobRunLogID,																								-- mapJobRunLogID
			0,																												-- mapDirectionFlag
			@intSystemID,																									-- mapSystemID
			@intClientID,																									-- mapClientID
			'DT',																											-- mapRecordType
			NULL,																											-- mapActionCode
			NULL,																											-- mapErrorCode
			CL.ClaimId,																										-- KeyField1
			CL.ClaimId,																										-- KeyField2
			CL.ClaimId,																										-- KeyField3
			Convert (Varchar,ClaimReceiveDate,101),																			-- Leave request date
Null,--			RG.ShortName,																								-- Report Group
			TCSDemo.WorkStateProvince,																						-- Work State
			TCSDemo.EmployeeID,																								-- Employee ID 
			Rtrim (dbo.mapProperCase (Me.NameLast)) + ', ' + Rtrim (dbo.mapProperCase (Me.NameFirst)),						-- Name
			Case TCSFMLA2.SalaryorHourlyWageIndicator
				When 'H' Then 'Hourly'
				When 'S' Then 'Salary'
			End,																											-- Hourly/Salary
			Null,																											-- Leave Reason
			Null,																											-- Pandemic Leave Reason
			Null,																											-- Leave Sched. Type
			Null,																											-- Leave Event Status
			Null,--,																										-- Leave Period Status
			Null,																											-- Period Status Reason 
			Null,																											-- Leave Period Status  Date
			Null,																											-- Leave #
			Null,																											-- Leave Period
			Null,																											-- RS Hours
			Null,																											-- Leave Period Start
			Null,																											-- Leave Period End
			CL.ClaimId,																										-- STD Claim #
			Convert (VarChar,CLI.DisabilityBeginDate,101),																	-- STD DOD
			Upper (Left (M.OCICurrentStatus,2)),																			-- STD Status
			M.OCIStatusReason,																								-- STD Status Reason
			Convert(VarChar(10), CS.ClaimStatusEffectiveDate, 101),															-- STD status date
			Convert(VarChar(10), CLI.DisabilityCertifyEndDate, 101),														-- STD Approved Thru
			Null,																											-- Leave RTW Date
			Null,																											-- Leave RTW Status
			Null,																											-- Name
			Null,																											-- EE home email address
			Null,																											-- Leave Classification
			Null,																											-- Leave Protections
			Null,																											-- Leave Episode Detail
			Null,																											-- Leave Treatment Detail
			Null,																											-- New/Change identifier (N, C or blank)
			Upper (Left (M.OCICurrentStatus,2))																				-- STD Status
		From DataIOClaim CL
		Inner Join DataIOMember Me
			On	Me.mapJobId = CL.mapJobId
			And Me.SubscriberID = CL.SubscriberID 
		Left Join DataIOTCSDemo TCSDemo
			On	TCSDemo.mapJobID = CL.mapJobId
			And	TCSDemo.EmployeeTaxpayerID = Replace (Me.SSN,'-','')
		Left Join DataIOTCSFMLA1 TCSFMLA1
			On	TCSFMLA1.mapJobId = CL.mapJobId
			And TCSFMLA1.EmployeeID = TCSDemo.EmployeeID
		Left Join DataIOTCSFMLA2 TCSFMLA2
			On	TCSFMLA2.mapJobId = CL.mapJobId
			And TCSFMLA2.EmployeeID = TCSDemo.EmployeeID
		Left Join DataIOFMLEventSTDClaim STD
			On STD.mapJobId = CL.mapJobId
			And STD.ClaimId = CL.ClaimId
			And STD.ClaimId = (Select Top 1 STD2.ClaimId
									From DataIOFMLEventSTDClaim STD2
									Where	STD2.mapJobId = STD.mapJobId
										And STD2.EventId = STD.EventId
									Order By STD2.CreateDate Desc)
		Left Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
			And CLI.BeginRowDate = (Select Max(BeginRowDate) From DataIOClaimantInfo Where ClaimID=CLI.ClaimID And mapJobID = CLI.mapJobID)
		Left Join DataIOClaimStatus CS
			On	CS.mapJobID = CL.mapJobID
			And CS.ClaimID = CL.ClaimID
			And CS.BeginRowDate = (Select Max(BeginRowDate) From DataIOClaimStatus Where ClaimID=CLI.ClaimID And mapJobID = CLI.mapJobID)
		Left Join carOCIBASClaimStatusMapping M
			On	M.BASEventCode = CS.ClaimStatusEventCode
			And M.BASTypeCode = CS.ClaimStatusTypeCode
			And M.BASReasonCode = CS.ClaimStatusReasonCode
		Where CL.mapjobid = @intJobId
			And STD.ClaimId Is Null
--			And CLI.DisabilityBeginDate >= '2019-01-01'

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