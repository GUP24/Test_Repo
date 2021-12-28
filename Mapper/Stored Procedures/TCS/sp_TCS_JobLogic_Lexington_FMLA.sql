create Procedure stage.sp_TCS_JobLogic_Lexington_FMLA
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
	Purpose	:	This Proc will run job-specific logic for Costco

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	24-Jan-2018 TASK0215772

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)  
	Declare @dRunDate				DateTime
	Declare	@sRunDate				VarChar(8)
	Declare @RecCount				Int
	Declare @iRunLogId				Int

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

		Set @varSPName	= OBJECT_NAME(@@PROCID)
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
			Set @dRunDate = GetDate()
		End
		Else
		Begin
			Set @dRunDate = Convert (DateTime, @vcRegValue)
		End

		Set @sRunDate = Convert (VarChar(8),@dRunDate,112) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


		/******************************************************************
		Write Header Records
		*******************************************************************/
		Set @varLogMsg = 'Write Header Records'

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
			Field3)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'HD',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			'HD',																													-- KeyField1
			'HD',																													-- KeyField2
			'HD',																													-- KeyField3
			'H',																													-- RecordType
			Convert (VarChar,@dRunDate, 112),																						-- ProcessDate
			'1965571'																												-- CaseID


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Summary Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write Summary Detail Records'

		Select
			LPS.EventID As Eventid, 
			LPS.PeriodID As PERIODId,
			Case When OCIStatus = 'Approved' Then dbo.mapProperCase (LPS.ProtectionStatusDescription) Else OCIStatus End As OCIStatus,
			row_number() Over (Partition By LPS.EventID, LPS.PeriodID Order By [Priority],ProtectionStatusDescription) As Priority
		Into #TmpStatus
 		From DataIOFMLLeaveProtectionStatus LPS
		Inner Join FMLOCIRefLeaveStatus REF
			On REF.[FMLLeaveProtectionStatusID] = LPS.ProtectionStatusID
 		Where LPS.mapJobID = 7346

		Update L
			Set CurrentStatus = Stat.OCIStatus
		From DataIOFMLLeave L
		Inner Join #TmpStatus Stat	
			On	Stat.EventId = L.EventId
			And Stat.PeriodID = L.PeriodId
			And Stat.Priority = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Summary Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write Summary Detail Records'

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
			Field13)
		Select Distinct
			@intJobID,																														-- mapJobID
			@intJobRunLogID,																												-- mapJobRunLogID
			0,																																-- mapDirectionFlag
			@intSystemID,																													-- mapSystemID
			@intClientID,																													-- mapClientID
			'LS',																															-- mapRecordType
			NULL,																															-- mapActionCode
			NULL,																															-- mapErrorCode
			Ev.EventId,																														-- KeyField1
			Ev.EventId,																														-- KeyField2
			Lv.PeriodId,																													-- KeyField3
			'LS',																															-- RecordType
			Rtrim (Emp.EmployeeId),																											-- EmployeeUniqueIdentifier
			Cast (Ev.EventId As VarChar) + '-' + Cast (Lv.PeriodId As VarChar),																-- AbsenceID
			Null,																															-- LeaveChangedDate
			CL.LongDescription,																												-- LeaveConcurrency
			Rtrim (RL.LongDescription),																										-- LeaveReason
			Case Ev.OpenLeaveIndicatorCode
				When 'C' Then 'Closed'
				Else 'Open'
			End,																															-- LeaveStatusOverall
--			Lv.CurrentStatus,																												-- LeaveStatus
----------------
			Case
				When STD.EVentId Is Not Null Then 'Approved'
				Else Lv.CurrentStatus
			End,																															-- LeaveStatus
----------------
			Convert (VarChar,Cast (Lv.BeginDate As Date), 112),																				-- LeavePeriodStartDate
			Case
				When Lv.EndDate Not Like '%3000%' Then Convert (VarChar,Cast (Lv.EndDate As Date), 112)
				When STD.EndRowdate Not Like '%9999%' Then Convert (VarChar,Cast (STD.EndRowdate As Date), 112)
				Else Convert (VarChar,Cast (Lv.BeginDate As Date), 112)
			End As EndDate,																													-- LeavePriodEndDate
			Case When Lv.PeriodTypeCode = 'FULL' Then 'Y' End,																				-- ContinuousIndicator
			Case
				When Lv.PeriodTypeCode = 'RED' Then 'R' 
				When Lv.PeriodTypeCode = 'INT' Then 'I' 
			End,																															-- IntermittentorReducedIndicator
			Case When CL.LongDescription Like '%WC%' Then 'Y' End																			-- WorkRelatedIndicator
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Inner join DataIOFMLLeave Lv
			On	Lv.mapJobID = Ev.mapJobID
			And	Lv.EventId = Ev.EventId
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = Lv.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOFMLLeaveIntermittentAbsence LVI
			On	LvI.mapJobID = Ev.mapJobID
			And	LvI.EventId = Ev.EventId
			And	LvI.PeriodId = Lv.PeriodId
---------------------------------
/*
		Left Join (Select STD.EventId,
						  CS.BeginRowDate,
						  CS.EndRowDate
					From dataiofmleventstdclaim STD
					Inner Join dataioclaimStatus CS
						On	CS.mapjobid = STD.mapJobID
						and CS.ClaimId = STD.ClaimId
					Where STD.mapjobid = @intJobID
--					And (CS.ClaimStatusEventCode = 'OP' or CS.ClaimStatusTypeCode = 'PAYINP')) STD
					And CS.ClaimStatusTypeCode = 'PAYINP') STD
			On STD.EventId = Lv.EventId
			And (Cast (Lv.BeginDate As Date) <= STD.EndRowDate
			And Cast (Lv.EndDate As Date) >= STD.BeginRowDate)
			And CL.LongDescription Like '%STD%'
*/
		Left Join (Select STD.EventId,
						  Max (STD.ClaimId) As ClaimId,
						  Min (CS.PaymentPeriodBeginDate) As BeginRowDate,
						  Max (CS.PaymentPeriodEndDate) As EndRowDate
					From dataiofmleventstdclaim STD
					Inner Join dataioclaimpayment CS
						On	CS.mapjobid = STD.mapJobID
						and CS.ClaimId = STD.ClaimId
					Where STD.mapjobid = @intJobID
					Group By STD.EventId) STD
			On STD.EventId = Lv.EventId
			And Cast (Lv.BeginDate As Date) <= STD.EndRowDate
			And Cast (Lv.EndDate As Date) >= STD.BeginRowDate
			And CL.LongDescription Like '%STD%'
---------------------------------
		Where	Ev.mapJobId=  @intJobID
			And IsNull (Ev.ClosedReasonCode,'') <> 'Error'
			And (  Lv.CurrentStatus In ('Denied','Approved','Cancelled','Pending')
				 or STD.EVentId Is Not Null And Lv.CurrentStatus = 'Approved-Non Count')
			And Cast (Lv.BeginDate As Date) <= @dRunDate
			And (	LvI.EventId Is Not Null
				or	Lv.PeriodTypeCode <> 'INT')
			and cast(Lv.EndDate as Date) >= '2020-01-01'
			--And Cast (Lv.BeginDate As Date) >= '2020-01-01'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


		/******************************************************************
		Write Usage Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write Usage Detail Records'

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
			Field8)
		Select Distinct
			@intJobID,																														-- mapJobID
			@intJobRunLogID,																												-- mapJobRunLogID
			0,																																-- mapDirectionFlag
			@intSystemID,																													-- mapSystemID
			@intClientID,																													-- mapClientID
			'LU',																															-- mapRecordType
			NULL,																															-- mapActionCode
			NULL,																															-- mapErrorCode
			Ev.EventId,																														-- KeyField1
			Lv.PeriodId,																													-- KeyField2
			Convert (VarChar,lvi.BeginDate,120) + Convert (VarChar,lvi.EndDate,120)  + '-' + Cast (LVI.IntermittentAbsenceID As VarChar),	-- KeyField3
			'LU',																															-- RecordType
			Rtrim (Emp.EmployeeId),																											-- EmployeeUniqueIdentifier
			Cast (Ev.EventId As VarChar) + '-' + Cast (Lv.PeriodId As VarChar)  + '-' + Cast (LVI.IntermittentAbsenceID As VarChar),		-- AbsenceID
			Convert (Varchar,Cast (LVI.BeginDate As Date),112),																				-- IntermittentUsagedate,
			Rtrim (RL.LongDescription),																										-- LeaveReason
			Null,																															-- IntermittentUsageadjustmentdate
			Null,																															-- Timeperintermittentplanusageadjustmentdate
			lVi.HoursAbsentQuantity																											-- Timeusedperintermittentincidentusagedate
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Inner join DataIOFMLLeave Lv
			On	Lv.mapJobID = Ev.mapJobID
			And	Lv.EventId = Ev.EventId
		Inner Join DataIOFMLLeaveIntermittentAbsence LVI
			On	LvI.mapJobID = Ev.mapJobID
			And	LvI.EventId = Ev.EventId
			And	LvI.PeriodId = Lv.PeriodId
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = Lv.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Where	Ev.mapJobId=  @intJobID
			And IsNull (Ev.ClosedReasonCode,'') <> 'Error'
			And Lv.CurrentStatus In ('Approved','Cancelled')
			And Lv.CurrentStatus = 'Approved'
			And Lv.PeriodTypeCode = 'INT'
			And	Cast (LVI.BeginDate As Date) <= @dRunDate
			And Lvi.BeginDate >= '2020-01-01'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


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
