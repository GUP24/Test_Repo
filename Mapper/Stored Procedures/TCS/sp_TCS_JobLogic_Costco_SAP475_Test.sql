Create Procedure stage.sp_TCS_JobLogic_Costco_SAP475_Test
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
		Build Sent RTW Dates
		*******************************************************************/
		Set @varLogMsg = 'Build Sent RTW Dates'

		Select Distinct
			KeyField2 As EventId,
			Cast (Stuff (stuff(Field27,3,0,'/'),6,0,'/') As DateTime) As 'RTWDate'
		Into #TmpRTW
		From ArchiveDataIOGenericFMLAHistory
		Where	mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And Field27 Is Not Null
			and mapArchiveBeginLogID <= @iRunLogId
			and mapArchiveEndLogID >= @iRunLogId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Linked Leaves
		*******************************************************************/
		Set @varLogMsg = 'Build Linked Leaves'

		Select
			EvP.EventId As InitialEventId,
			EvN.EventId As EventId,
			Case
				When EvP.RTWDateTypeCode = 'C' Then Cast (EvP.RTWDate As DateTime)
				When EvN.RTWDateTypeCode = 'C' Then Cast (EvN.RTWDate As DateTime)
			End As ConfirmedRTWDate
		Into #TmpLinkedLeaves
		From DataIOFMLEvent EvN
		Inner Join DataIOFMLEvent EvP
			On EvP.mapJobId = EvN.mapJobId
			And EvP.EmployeePartyId = EvN.EmployeePArtyId
			And EvP.LastWorkDate = EvN.LastWorkDate
			And EvN.EventId <> EvP.EventId
		Where EvN.mapJobId = @intJobID
			And EvN.EventId = (Select Min (Ev2.EventId)
								From DataIOFMLEvent Ev2
								Where EvP.mapJobId = Ev2.mapJobId
									And EvP.EmployeePartyId = Ev2.EmployeePArtyId
									And EvP.LastWorkDate = Ev2.LastWorkDate)

/*
		Select
			EvN.EventId As InitialEventId,
			EvP.EventId As EventId,
			Case When EvN.RTWDateTypeCode = 'C' Then Cast (EvN.RTWDate As DateTime) End As ConfirmedRTWDate
		Into #TmpLinkedLeaves
		From DataIOFMLEvent EvN
		Inner Join DataIOFMLRefReasonForLeave RflN
			On	RflN.mapJobID = EvN.mapJobID
			And	RflN.ID = EvN.ReasonForLeaveID
			And RflN.ShortDescription Like 'NEWBORN%'
		Inner Join DataIOFMLEvent EvP
			On EvP.mapJobId = EvN.mapJobId
			And EvP.EmployeePartyId = EvN.EmployeePArtyId
			And EvP.LastWorkDate = EvN.LastWorkDate
		Inner Join DataIOFMLRefReasonForLeave RflP
			On	RflP.mapJobID = EvP.mapJobID
			And	RflP.ID = EvP.ReasonForLeaveID
			And RflP.ShortDescription = 'PREGNANCY-RELATED'
		Where EvN.mapJobId = @intJobID
*/
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Build Approved Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List'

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
			Case
				When Ev.RTWDateTypeCode = 'C' Then Cast (EV.RTWDate As DateTime)
				When	Ev.OpenLeaveIndicatorCode = 'C'
					And RL.ShortDescription Like '%Pregnancy%'
					And	(IsNull (R8.EmployeeTypeCode,'') <> 'B2'  And Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8) <> '00100485')
					And L.EndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (L.EndDate As DateTime))
			End As ConfirmedRTWDate,
			L.BeginDate,
			0 As CurrentLeave
		Into #TmpLeaveStatus
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Inner Join DataIOFMLRefLeaveProtectionType LPT
			On	L.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
--			And LPT.LongDescription <> 'NY State DBL/PFL Combined'
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = LPPS.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join #TmpRTW RTW
			On RTW.EventId = LPPS.EventId
		Where LPPS.mapJobID = @intJobID
			And L.PeriodTypeCode = 'Full'
			And Cast (L.BeginDate As DateTime) >= IsNull (RTW.RTWDate,Cast ('1900-01-01' As DateTime))
		Group By
			LPPS.EventID,
			LPPS.PeriodID,
			Case
				When Ev.RTWDateTypeCode = 'C' Then Cast (EV.RTWDate As DateTime)
				When	Ev.OpenLeaveIndicatorCode = 'C'
					And RL.ShortDescription Like '%Pregnancy%'
					And	(IsNull (R8.EmployeeTypeCode,'') <> 'B2'  And Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8) <> '00100485')
					And L.EndDate Not Like '3000%'
					Then DateAdd (dd,1,Cast (L.EndDate As DateTime))
			End,
			L.BeginDate
		Order By
			LPPS.EventID,
			LPPS.PeriodID

		Update #TmpLeaveStatus
			Set CurrentLeave = 1
		From #TmpLeaveStatus T
		Where	T.LeaveStatus <> 'CANCELLED'
			And T.PeriodId = (	Select	Top 1 T2.PeriodId
								From #TmpLeaveStatus T2
								Where	T2.EventID = T.EventID
									And T2.LeaveStatus <> 'CANCELLED'
									And Cast (T2.BeginDate As DateTime) >= IsNull ((Select Max (T3.BeginDate)
																			From #TmpLeaveStatus T3
																			Where	T3.EventID = T.EventID
																			And T3.LeaveStatus = 'CANCELLED'
																			And T3.BeginDate <> (Select Max (T4.BeginDate) From #TmpLeaveStatus T4
																			Where	T4.EventID = T.EventID)), '1900-01-01')
								Order By T.PeriodId)


		Set @RecCount = @@RowCount

		Update #TmpLeaveStatus
			Set CurrentLeave = 1
		From #TmpLeaveStatus T
		Where	T.PeriodId = (Select Top 1 T2.PeriodId From #TmpLeaveStatus T2 Where T2.EventID = T.EventID Order By BeginDate)
			And Not Exists (Select * From #TmpLeaveStatus T2 Where T2.EventID = T.EventId And CurrentLeave = 1)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@RecCount + @@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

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
			Field11,
			Field13,
			Field27,
			Field28)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			Ev.EventId,																												-- KeyField1
			Ev.EventId,																												-- KeyField2
			Ev.EventId,																												-- KeyField3
			'999999',																												-- AIC Record ID
			Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8),											-- Personnel Number
			IsNull (Lo.CMSNumber,Right ('0000000000' + Cast ( Ev.EventId As VarChar),10) + '-' + Right ('00' + Cast (Lv.PeriodId As VarChar),2)),			-- Leave Number
			Case
--				When LongDescription Like '%STATE%' And LongDescription Like '%Corp%' Then '05'
				When CL.LongDescription Like '%WC%' Then '05'
				Else CLR.SAPLeaveReason
			End,																													-- Action Reason
			Replace (Convert (VarChar(10),Cast (Lv.BeginDate As DateTime),101),'/',''),												-- LOA Begin Date
			Null,																													-- Benefits Stop Date
			Case When DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)) > Cast (Lv.BeginDate As DateTime) Then
				Replace (Convert (VarChar(10),DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)),101),'/','')
			End,																													-- LOA End Date
			Case
				When R8.EmployeeTypeCode = 'B2' Then Replace (Convert (VarChar(10),DateAdd (dd,13,Cast (Lv.BeginDate As DateTime)),101),'/','')
			End,																													-- Last Day of Waiting Period
			Null,																													-- Indicator
			TLS.LeaveStatus,
			Ev.OpenLeaveIndicatorCode,
			Right ('0000000000' + Cast ( Ev.EventId As VarChar),10) + '-' + Right ('00' + Cast (Lv.PeriodId As VarChar),2),
			Replace (Convert (VarChar(10),DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)),101),'/',''),
			Case When DateAdd (dd,-1,IsNUll (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate)) > Cast (Lv.BeginDate As DateTime) Then
				Case When Not (DateDiff (dd,Lv.BeginDate,IsNull (TLS.ConfirmedRTWDate,@dRunDate)) >= 5 or DateDiff (dd,Lv.BeginDate,IsNull (TLS.ConfirmedRTWDate,@dRunDate)) < 0) Then 1 End
				Else Case When Not (DateDiff (dd,Lv.BeginDate,@dRunDate) >= 5 or DateDiff (dd,Lv.BeginDate,@dRunDate) < 0) Then 1 End
			End
		From DataIOFMLEvent Ev
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = Ev.EventId
			And	TLS.CurrentLeave = 1
		Inner Join DataIOFMLLeave Lv
			On	Lv.mapJobId = Ev.mapJobId
			And	Lv.EventId = Ev.EventId
			And	Lv.PeriodId = TLS.PeriodId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join carCostcoLeaveReasons CLR
			On	CLR.UnumId = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId
		Left Join CarCostcoCMSNumberLookup Lo
			On Lo.EventId = Ev.EventId
			And Not Exists (Select * From DataIOFMLLeave Lv2
							Where Lv2.mapJobId = Lv.mapJobId
							And Lv2.EventId = Lv.EventId
							And Lv2.PeriodId < Lv.PeriodId
							And Lv2.PeriodTypeCode <> 'FULL')
			And (  Cast (Lv.BeginDate As DateTime) <= TLS.ConfirmedRTWDate
				 or TLS.ConfirmedRTWDate Is Null)
		Left Join #TmpLinkedLeaves TLL
			On	TLL.InitialEventId = Ev.EventId
			And	(IsNull (R8.EmployeeTypeCode,'') = 'B2'  or Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8) = '00100485')
		Left Join #TmpLinkedLeaves TPL
			On	TPL.EventId = Ev.EventId
			And	(IsNull (R8.EmployeeTypeCode,'') = 'B2'  or Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8) = '00100485')
		Where	Ev.mapJobId = @intJobID
--			And R8.DepartmentLocationText	In ('0116', '0662', '0667', '1016', '1081')
			And Convert (VarChar(10),Cast (Lv.BeginDate As DateTime),112) <= @sRunDate
			And Convert (VarChar(10),Cast (Lv.BeginDate As DateTime),112) >= '20060101'
			And (   CLR.SAPLeaveReason Is Not Null
--				 or (	CL.LongDescription Like '%STATE%' And CL.LongDescription Like '%Corp%')
				 or CL.LongDescription Like '%WC%')
			And (	Ev.OpenLeaveIndicatorCode <> 'C'
				 or IsNull (TPL.ConfirmedRTWDate,TLS.ConfirmedRTWDate) Is Not Null)
			And TLL.EventId Is Null
			And Right ('00000000' + RTrim (IsNull (Emp.EmployeeId,R8.EmployeeIdentifier)),8) <> '0000ABCD'
			And Ev.EventId <> '66131'
			And Ev.EventId In (14411917,14400184)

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
