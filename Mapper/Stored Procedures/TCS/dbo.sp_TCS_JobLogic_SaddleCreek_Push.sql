Create Procedure stage.sp_TCS_JobLogic_SaddleCreek_Push (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As
Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for the Saddle Creek Status File

Inputs : ClientID
JobID
TestMode
AuditMode
TrackChanges

Returns : None

Authors : Sean Macklin 14 July 2017 QC# 207568

Notes :

*******************************************************************/
	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @RunDate DateTime
	Declare @PeriodBeginDate DateTime
	Declare @PeriodEndDate DateTime
	Declare @LTDPeriodBeginDate DateTime
	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intClientID = 22054
	SET @intJobID = 3529
	Set @intSystemID = 3
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/

	Set @varStoredProc = OBJECT_NAME(@@PROCID)

	Begin Try

		/******************************************************************
		Set Run Date, Period Begin Date & Period End Dates
		*******************************************************************/
		Set @varLogMsg = 'Set Run Date, Period Begin Date & Period End Dates'

		Exec sp_mapGetDBRegValue @intClientID,
			@intJobID,
			'JobRunDate',
			@vcRegValue OUTPUT

		If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
		Begin
			Set @RunDate = GetDate()
		End
		Else
		Begin
			Set @RunDate = Convert (DateTime, @vcRegValue)
		End

		Set @PeriodBeginDate = DateAdd (dd,(-1 * Day(@RunDate) + 1),dateadd (mm,-2,@RunDate))
		Set @PeriodEndDate = @RunDate
		Set @LTDPeriodBeginDate = DateAdd (dd,(-1*DatePart (DayOfYear,@RunDate) + 1),@RunDate)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@RunDate,106) + ' Period ' + Convert (Varchar,@PeriodBeginDate,106) + ' To '+ Convert (Varchar,@PeriodEndDate,106)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/***************************************************
		Create Status Reason Lookup Table
		***************************************************/
		Set @varLogMsg = 'Create Status Reason Lookup Table'

		Declare @StatusReasonList Table (	EventId Int,
											PeriodId Int,
											Status VarChar(80),
											StatusReason VarChar(20))

		Insert Into @StatusReasonList
		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			LPPS.ProtectionStatusDescription,
			PSR.ShortDescription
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

		/*******************************************************************************************
		FMLA Detail Mapping
		*******************************************************************************************/
		Set @varLogMsg = 'FMLA Detail Mapping'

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
			Field30,
			Field31,
			Field60)
		Select Distinct
			@intJobID,																									-- mapJobID
			@intJobRunLogID,																							-- mapJobRunLogID
			0,																											-- mapDirectionFlag
			@intSystemID,																								-- mapSystemID
			@intClientID,																								-- mapClientID
			'Detail',																									-- mapRecordType
			NULL,																										-- mapActionCode
			NULL,																										-- mapErrorCode
			Ev.EventId,																									-- KeyField1
			Ev.EventId,																									-- KeyField2
			Lv.PeriodId,																								-- KeyField3
			RTrim (Emp.LastName) + ',' + RTrim (Emp.FirstName) + ' ' + Left (Emp.MiddleName,1),							-- Name
			Emp.EmployeeId,																								-- Employee ID
			Right (RTrim (Emp.TaxPayerID),4),																			-- SSN
			RG.LongName,																								-- Report Group
			Ev.EventID,																									-- Leave #
			Lv.PeriodID,																								-- Leave Period
			Convert (VarChar,Cast (Ev.RequestDate As DateTime),101),													-- Leave Request Date
			RL.ShortDescription,																						-- Leave Reason
			Case Lv.PeriodTypeCode
				When 'RED' Then 'Reduced'
				When 'FULL' Then 'Full'
				When 'INT' Then 'Intermittent'
				Else Lv.PeriodTypeCode
			End,																										-- Leave Schedule Type
			IsNull (Lv.HoursPerWeekScheduledOffQuantity,0),																-- RS Hours
			RLC.LongDescription,																						-- Classification
			Convert (VarChar,Cast (Ev.LastWorkDate As DateTime),101),													-- Last Day Worked
			Convert (VarChar,Cast (Lv.BeginDate As DateTime),101),														-- Leave Period Start Date
			Convert (VarChar,Cast (Case When Lv.EndDate = '3000-12-31' Then Null Else Lv.EndDate End As DateTime),101),	-- Leave Period End Date
			Convert (VarChar,Cast (Ev.RTWDate As DateTime),101),														-- RTW Date
			Case Ev.RTWDateTypeCode
				When 'C' Then 'Confirmed'
				When 'V' Then 'Verified'
				When 'P' Then 'Projected'
			End,																										-- RTW Status
			Lv.CurrentStatus,																							-- Period Status
			Stuff((Select Distinct ( ',' + LST.StatusReason)
					From @StatusReasonList LST
					Where	LST.EventID= LV.EventID
						And	LST.PeriodId= LV.PeriodID
						And	LST.Status = LV.CurrentStatus
					For XML Path('')),1,1,''),																			-- Period Status Reason
			Convert (VarChar,@PeriodBeginDate,101) + ' - ' + Convert (VarChar,@PeriodEndDate,101),						-- Reporting Period
			'Saddle Creek Corporation',																					-- Organisation
			Ev.OpenLeaveIndicatorCode
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventId = Ev.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Inner Join DataIOFMLPolicyHolderReportGroup Rg
			On	Rg.mapJobID = Emp.mapJobID
			And Rg.ReportGroupID = Emp.ReportGroupID
		Inner Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobID = Ev.mapJobID
			and RL.Id = Ev.ReasonForLeaveId
		Inner Join DataIOFMLRefLeaveClassification RLC
			On	RLC.mapJobID = Lv.mapJobID
			and RLC.ClassificationID = Lv.ClassificationID
		Where	Ev.mapJobId = @intJobID
		
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		/*******************************************************************************************
		FMLA Intermittent Mapping
		*******************************************************************************************/
		Set @varLogMsg = 'FMLA Intermittent Mapping'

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
			Field30,
			Field31)
		Select Distinct
			@intJobID,																									-- mapJobID
			@intJobRunLogID,																							-- mapJobRunLogID
			0,																											-- mapDirectionFlag
			@intSystemID,																								-- mapSystemID
			@intClientID,																								-- mapClientID
			'Int',																										-- mapRecordType
			NULL,																										-- mapActionCode
			NULL,																										-- mapErrorCode
			IA.EventId,																									-- KeyField1
			IA.PeriodId,																								-- KeyField2
			Cast (IA.BeginDate As Varchar) + Cast (IA.EndDate As VarChar) + Cast (IA.HoursAbsentQuantity As Varchar),	-- KeyField3
			RTrim (Emp.LastName) + ',' + RTrim (Emp.FirstName) + ' ' + Left (Emp.MiddleName,1),							-- Name
			Emp.EmployeeId,																								-- Employee ID
			Right (RTrim (Emp.TaxPayerID),4),																			-- SSN
			RG.LongName,																								-- Report Group
			IA.EventID,																									-- Leave #
			IA.PeriodID,																								-- Leave Period
			RL.ShortDescription,																						-- Leave Reason
			Convert (VarChar,IA.ReportDate,101),																		-- Date Reported
			Convert (VarChar,IA.BeginDate,101),																			-- Intermittent Date
			IsNull (IA.HoursAbsentQuantity,0),																						-- Hours
			SubString (Convert (VarChar, IA.BeginDate , 109),13,8) + Right (Convert (VarChar, IA.BeginDate , 109),2),	-- Start Time
			SubString (Convert (VarChar, IA.EndDate , 109),13,8) + Right (Convert (VarChar, IA.EndDate , 109),2),		-- End Time
			Lv.CurrentStatus,																							-- Period Status
			Convert (VarChar,@PeriodBeginDate,101) + ' - ' + Convert (VarChar,@PeriodEndDate,101),						-- Reporting Period
			'Saddle Creek Corporation'																					-- Organisation
		From DataIOFMLLeaveIntermittentAbsence IA
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = IA.mapJobId
			And	Ev.EventId = IA.EventId
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventId = Ev.EventId
			And Lv.PeriodID = IA.PeriodID
		Inner Join DataIOFMLEmployee Emp
			On	Ev.mapJobID = Emp.mapJobID
			And Ev.EmployeePartyID = Emp.PartyId
		Inner Join DataIOFMLPolicyHolderReportGroup Rg
			On	Rg.mapJobID = Emp.mapJobID
			And Rg.ReportGroupID = Emp.ReportGroupID
		Inner Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobID = Ev.mapJobID
			and RL.Id = Ev.ReasonForLeaveId
		Where	Ev.mapJobId = @intJobID
			And IA.ReportDate = (Select Max (ReportDate) From DataIOFMLLeaveIntermittentAbsence IA2
									Where IA2.mapJobId = IA.mapJobId
										And IA2.EventId = IA.EventId
										And IA2.PeriodId = IA.PeriodId
										And IA2.BeginDate = IA.BeginDate
										And IA2.EndDate = IA.EndDate
										And IA2.HoursAbsentQuantity = IA.HoursAbsentQuantity)
			And Cast (IA.EndDate As DateTime) >= @PeriodBeginDate
			And Cast (IA.BeginDate As DateTime) <= @PeriodEndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*******************************************************************************************
		LTD Mapping
		*******************************************************************************************/
		Set @varLogMsg = 'LTD Mapping'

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
			Field30,
			Field31)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'LTD',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			CL.ClaimId,																												-- KeyField1
			CL.ClaimId,																												-- KeyField2
			CL.ClaimId,																												-- KeyField3
			RTrim (Me.NameLast) + ',' + RTrim (Me.NameFirst) + ' ' + Left (Me.NameMiddle,1),										-- Name
			TCS.EmployeeId,																											-- Employee ID
			Right (RTrim (Me.SSN),4),																								-- SSN
			Cast (IA.DivisionID As Int),																							-- Division
			CD.NavilinkClaimId,																										-- Claim #
			Convert (VarChar,CLI.LastWorkDate,101),																					-- Date Last Worked
			Convert (VarChar,CLI.DisabilityBeginDate,101),																			-- Disability Date
			Convert (Char(10),DateAdd (dd,1,IsNull (LTD.UserEliminationPeriodEndDate,LTD.PlanEliminationPeriodEndDate)), 101),		-- LTD Start Date
			Convert (VarChar,IsNull (CS.ClaimStatusEffectiveDate,CS.BeginRowDate),101),												-- Current Status Date
			M.OCICurrentStatus,																										-- Current Status
			M.OCIStatusReason,																										-- Status Reason
			Convert (VarChar,@LTDPeriodBeginDate,101) + ' - ' + Convert (VarChar,@PeriodEndDate,101),								-- Reporting Period
			'Saddle Creek Corporation'																								-- Organisation
		From DataIOClaim Cl
		Inner Join DataIOClaimDiagnosis CD  
			On	CD.mapJobID = CL.mapJobId
			And CD.SourceClaimID = CL.ClaimId
		Inner Join DataIOMember Me
			On	Me.mapJobId = Cl.mapJobId
			And	Me.MemberId = Cl.MemberId
		Left Join (	Select
						TaxPayerId, 
						Max (EmployeeId) As EmployeeId 
					From tcsIndividualInfo 
					Where mapJobId = @intJobID 
					Group By TaxPayerId) TCS
			On	TCS.TaxpayerID = Replace (Me.SSN,'-','')
		Inner Join DataIOClaimStatus CS
			On	CS.SubscriberID = Cl.SubscriberID
			And CS.ClaimID = Cl.ClaimID
			And CS.mapJobID = Cl.mapJobID
			And CS.BeginRowDate = (Select Max (BeginRowDate) From DataIOClaimStatus Where ClaimID = CS.ClaimID And mapJobID = CS.mapJobID)
		Inner Join carOCIBASClaimStatusMapping M
			On	M.BASEventCode = CS.ClaimStatusEventCode
			And M.BASTypeCode = CS.ClaimStatusTypeCode
			And M.BASReasonCode = CS.ClaimStatusReasonCode
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = Cl.SubscriberID
			And CLI.ClaimID = Cl.ClaimID
			And CLI.mapJobID = Cl.mapJobID
			And CLI.BeginRowDate = (Select Max(BeginRowDate) From DataIOClaimantInfo Where ClaimID=CLI.ClaimID And mapJobID = CLI.mapJobID)
		Inner Join DataIOIndividualAgreement IA
			On	IA.SubscriberID = Cl.SubscriberID
			And IA.ClaimID = Cl.ClaimID
			And IA.mapJobID = Cl.mapJobID
		Inner Join DataIOLTDClaimCoverage LTD  
			On	LTD.mapJobId = CL.mapJobId  
			And LTD.ClaimId = CL.ClaimId  
		Where	Cl.mapJobId = @intJobID
			And Cl.AdminAreaCode = 'LTD'
			And (   Convert (VarChar, IsNull (CS.ClaimStatusEffectiveDate, CS.BeginRowDate),112) >= @LTDPeriodBeginDate
				 or M.OCICurrentStatus = 'Open')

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

Exec DBA.STAGETODBO
Go