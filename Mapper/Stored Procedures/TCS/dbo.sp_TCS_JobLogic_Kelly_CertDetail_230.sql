Create Procedure stage.sp_TCS_JobLogic_Kelly_CertDetail_230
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
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		  Get Leave Closed Date
		*******************************************************************/	
		Set @varLogMsg = 'Get Leave Closed Date'	

		Select
			KeyField1,
			KeyField2,
			Field17,
			Field18
		Into #TmpClosed
		From ArchiveDataIOGenericFMLA_230History H
		Where	mapjobid = @intJobID
			And mapRecordTYpe = 'DT'
			And	mapArchiveBeginLogID <= @iRunLogId
			And	mapArchiveEndLogID >= @iRunLogId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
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
			Case When Lv.PeriodTypeCode = 'INT' Then LT.EpisodeSchedule End As EpisodeSchedule,
			Case When Lv.PeriodTypeCode = 'INT' Then LT.TreatmentSchedule End As TreatmentSchedule
		From DataIOFMLLeaveTreatmentDetails_230 LT
		Inner Join DataIOFMLLeave_230 Lv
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

		/******************************************************************
		  Write Detail
		*******************************************************************/	
		Set @varLogMsg = 'Write Detail'	

		Insert Into DataIOGenericFMLA_230 (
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
			Field19,
			Field20,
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
			Field18)
		Select Distinct
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			NULL,																																-- mapActionCode
			Case
				When @iRunLogId = -1 And Ev.OpenLeaveIndicatorCode = 'C' Then '99'
				When Ev.OpenLeaveIndicatorCode = 'C' And IsNull (TC.Field18,Convert (VarChar,GetDate(),112))  < Convert (Varchar,DateAdd (dd,-30, GetDate()),112) Then '99' 
			End,																																-- mapErrorCode	
			Ev.EventId,																															-- KeyField1
			Lv.PeriodId,																														-- KeyField2
			IsNull (LeaveTreatmentDetailIdx,Lv.PeriodID),																						-- KeyField3
			Emp.EmployeeID,																														-- Employee ID (Field1)
			Right (RTrim (Emp.TaxpayerId),4),																									-- Last 4 Digits SSN (Field2)
			dbo.mapProperCase (Emp.LastName),																									-- Last Name (Field3)
			dbo.mapProperCase (Emp.FirstName),																									-- First Name (Field4)
			Ev.EventId,																															-- Leave # (Field5)
			Case 
				When Lv.CurrentStatus Like 'Cancelled%' Then 'Cancelled'
				When Ev.OpenLeaveIndicatorCode = 'C' Then 'Closed'
				When Lv.CurrentStatus Like 'Pending%' Then 'Pending'
				When Ev.OpenLeaveIndicatorCode = 'O' Then 'Open'
			End,																																-- Event Status (Field6)
			Lv.PeriodTypeCode,																													-- Leave Type (Field7)
			Convert (VarChar,Lv.BeginDate,101),																									-- Leave Begin Date (Field19)
			Convert (VarChar,Lv.EndDate,101),																									-- Leave End Date (Field20)
			Convert (VarChar,Ev.CreateDate,101),																								-- Create Date (Field8)
			KB.Branch,																															-- Branch # (Field9)   -TCS Input, not stored
			KB.Customer,																														-- Customer # (Field10) -TCS Input, not stored
			Rtrim (Ev.SpecialistLastName) + ', '+ Rtrim (Ev.SpecialistFirstName),																-- Unum Specialist Name (Field11)
			RSN.ShortDescription,																												-- Leave Reason (Field12)
			Convert (VarChar,LT.LeaveCertificationBeginDate,101),																				-- Cert Begin Date (Field13)
			Convert (VarChar,LT.LeaveCertificationEndDate,101),																					-- Cert End Date (Field14)
			Case When Lv.PeriodTypeCode = 'INT' Then LT.EpisodeSchedule End,																	-- Episode Detail  (Field15)
			Case When Lv.PeriodTypeCode = 'INT' Then LT.TreatmentSchedule End,																	-- Frequency/Duration Detail (Field16)
			Ev.OpenLeaveIndicatorCode,
			Case 
				When @iRunLogId = -1 And Ev.OpenLeaveIndicatorCode = 'C' Then Convert (Varchar,DateAdd (dd,-31, GetDate()),112)
				When Ev.OpenLeaveIndicatorCode = 'C' Then IsNull (TC.Field18,Convert (VarChar,GetDate(),112))
			End
		From DataIOFMLEvent_230 Ev
		Inner Join DataIOFMLLeave_230 Lv
			On	Lv.mapJobId= Ev.mapJobId
			And	Lv.EventId = Ev.EventId
		Left Join #TmpDataIOFMLLeaveTreatmentDetails LT
			On	LT.EventId = Ev.EventId
			And LT.PeriodId = Lv.PeriodId			
		Inner Join DataIOFMLEmployee_230 Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyID = Ev.EmployeePartyId
		Left Outer Join DataIOFMLRefReasonForLeave_230 RSN
			On	RSN.ID = Ev.ReasonForLeaveID
			And	RSN.mapJobID = Ev.mapJobId
		Left Join #TmpClosed  TC
			On	TC.Keyfield1 = Ev.EventId
			And	TC.Keyfield2 = Lv.PeriodId
		Left Join carKellyBranches KB
			On KB.EESSN = Emp.TaxpayerId
		Where	Lv.mapjobid = @intJobID 
			And Cast (Lv.BeginDate As Date) >= '2020-01-01'
			And Lv.CurrentStatus = 'Approved'
			And Emp.ReportGroupId In (5,6,7)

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