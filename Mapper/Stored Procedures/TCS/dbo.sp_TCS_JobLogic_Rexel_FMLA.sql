Create Procedure stage.sp_TCS_JobLogic_Rexel_FMLA
				(
				@intClientID As int,
				@intJobID As int,
				@intSystemID As int,
				@intJobRunLogID As int,
				@intTestMode As int,
				@intAuditMode As int,
				@intTrackChanges As int
				)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for Rexel FMLA Feed

	Inputs : ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges

	Returns : None

	Authors : Sean Macklin 22-July-2019

	History :

	Notes : FMLA

	*******************************************************************/
	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate DateTime
	Declare @sdteRunDate Varchar(8)
	Declare @key varchar(30)
	Declare @iRunLogId Int

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intClientID = 22043
	Set @intJobID = 2678
	Set @intJobRunLogID = -1
	Set @intTestMode = 1
	Set @intAuditMode = 0
	Set @intTrackChanges = 0
	*/

	Begin Try

		Set @varSPName = OBJECT_NAME(@@PROCID)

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
		Set Run Date
		*******************************************************************/
		Set @varLogMsg = 'Set Run Date'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'JobRunDate',
								@vcRegValue OUTPUT

		If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
		Begin
			Set @dteRunDate = GetDate()
		End
		Else
		Begin
			Set @dteRunDate = Convert (DateTime, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @sdteRunDate = Convert (VarChar(8), @dteRunDate, 112)

		Set @varLogMsg = @varLogMsg + ' - ' + @sdteRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Sent RTW
		*******************************************************************/
		Set @varLogMsg = 'Build Sent RTW'

		Select
			KeyField1 As EventId,
			Cast (Stuff (stuff(D.Field40,5,0,'/'),8,0,'/') As Date) As RTWDate
		Into #TmpRTW
		From ArchiveDataIOGenericFMLAHistory D
		Where	D.mapJobId = @intJobID
			And D.KeyField3 = 'RFL'
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field40 Is Not Null
			And D.mapDataChangeDate = (Select Max (D2.mapDataChangeDate)
										From ArchiveDataIOGenericFMLAHistory D2
										Where	D2.mapJobId = @intJobID
											And D2.mapRecordType = 'DT'
											And D2.mapDirectionFlag = 0
											And D2.mapErrorCode Is Null
											And D2.mapActionCode In ('N','C')
											And D2.KeyField1 = D.KeyField1
											And D2.KeyField3 = 'RFL'
											And D2.Field40 Is Not Null)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List'

		Select Distinct
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			Cast (L.BeginDate As Date) As BeginDate,
			Case
				When RL.LongDescription = 'Employee Health' And Cl.LongDescription Like '%WC%' And Cl.LongDescription Like '%fml%' Then 'FWC'
				When RL.LongDescription = 'Employee Health' And Cl.LongDescription Like '%WC%' And Cl.LongDescription Not Like '%fml%' Then 'WCP'
				When LPT.ShortDescription = 'Rexel Military Leave' Then 'MIL'
				When RL.LongDescription = 'Military Caregiver' Then 'FMF'
				When CL.LongDescription Like '%STD%' Then 'STD'
				When LPT.ShortDescription = 'Rexel Non-FMLA' And Cl.LongDescription = 'Corporate' Then 'PER'
				When CL.LongDescription Not Like '%STD%'  And CL.LongDescription Not Like '%WC%' Then 'HEA'
				Else 'HEA'
			End As ADPReasonCode,
			Max (Case
				When Cast (Ev.RTWDate As Date) <= @dteRunDate  And Cast (Ev.RTWDate As Date) >=Cast (L.BeginDate As Date) Then Convert (VarChar,Cast (Ev.RTWDate As Date),112) 
			End)	As RTWDate,
			0 As CurrentLeave
		Into #TmpLeaveStatus
		From DataIOFMLLeave L
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Inner Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = Ev.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join DataIOFMLRefLeaveProtectionType LPT 
			On	LPT.mapJobID = LPPS.mapJobId 
			And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
		Left Join #TmpRTW RTW
			On RTW.EventId = Ev.EventId
		Where	L.mapJobID = @intJobID
			And	L.PeriodTypeCode = 'Full'
			And (LPPS.ProtectionStatusDescription Like 'Approved%' or RTW.RTWDate Is Null)
			And Cast (L.BeginDate As Date) > Cast (IsNull (RTW.RTWDate,'1900-01-01') As Date)
			And RL.LongDescription Not Like 'ADA%'
			And Cl.LongDescription <> ''
		Group By
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			L.BeginDate,
			Case
				When RL.LongDescription = 'Employee Health' And Cl.LongDescription Like '%WC%' And Cl.LongDescription Like '%fml%' Then 'FWC'
				When RL.LongDescription = 'Employee Health' And Cl.LongDescription Like '%WC%' And Cl.LongDescription Not Like '%fml%' Then 'WCP'
				When LPT.ShortDescription = 'Rexel Military Leave' Then 'MIL'
				When RL.LongDescription = 'Military Caregiver' Then 'FMF'
				When CL.LongDescription Like '%STD%' Then 'STD'
				When LPT.ShortDescription = 'Rexel Non-FMLA' And Cl.LongDescription = 'Corporate' Then 'PER'
				When CL.LongDescription Not Like '%STD%'  And CL.LongDescription Not Like '%WC%' Then 'HEA'
				Else 'HEA'
			End

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/******************************************************************
		Build Leave List - Reduced
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Reduced'

		Insert Into #TmpLeaveStatus (
			EventID,
			PeriodID,
			PeriodTypeCode,
			BeginDate,
			ADPReasonCode,
			RTWDate,
			CurrentLeave)
		Select Distinct
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			Cast (L.BeginDate As Date) As BeginDate,
			Case
				When RL.LongDescription = 'Employee Health' And Cl.LongDescription Like '%WC%' And Cl.LongDescription Like '%fml%' Then 'FWC'
				When RL.LongDescription = 'Employee Health' And Cl.LongDescription Like '%WC%' And Cl.LongDescription Not Like '%fml%' Then 'WCP'
				When LPT.ShortDescription = 'Rexel Military Leave' Then 'MIL'
				When LPT.ShortDescription = 'Rexel Military Leave' And CL.LongDescription Not Like '%STD%'  And CL.LongDescription Not Like '%WC%' Then 'HEA'
				When CL.LongDescription Like '%STD%' Then 'STD'
				When LPT.ShortDescription = 'Rexel Non-FMLA' And Cl.LongDescription = 'Corporate' Then 'PER'
				Else 'FMF'
			End As ADPReasonCode,
			Max (Case
				When Cast (Ev.RTWDate As Date) <= @dteRunDate  And Cast (Ev.RTWDate As Date) >=Cast (L.BeginDate As Date) Then Convert (VarChar,Cast (Ev.RTWDate As Date),112) 
			End) As RTWDate,
			0 As CurrentLeave
		From DataIOFMLLeave L
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID	 = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = L.mapJobId
			And	Ev.EventId = L.EventId
		Inner Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = L.ClassificationID
		Inner Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = Ev.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Join DataIOFMLRefLeaveProtectionType LPT 
			On	LPT.mapJobID = LPPS.mapJobId 
			And LPT.ProtectionTypeID = LPPS.ProtectionTypeID 
		Left Join #TmpRTW RTW
			On RTW.EventId = Ev.EventId
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = L.EventId
			And	TLS.BeginDate < Cast (L.BeginDate As Date)
		Where	L.mapJobID = @intJobID
			And	L.PeriodTypeCode = 'RED'
			And LPPS.ProtectionStatusDescription Like 'Approved%'
			And Cast (L.BeginDate As Date) > Cast (IsNull (RTW.RTWDate,'1900-01-01') As Date)
			And RL.LongDescription Not Like 'ADA%'
			And Cl.LongDescription <> ''
		Group By
			L.EventID,
			L.PeriodID,
			L.PeriodTypeCode,
			L.BeginDate,
			Case
				When RL.LongDescription = 'Employee Health' And Cl.LongDescription Like '%WC%' And Cl.LongDescription Like '%fml%' Then 'FWC'
				When RL.LongDescription = 'Employee Health' And Cl.LongDescription Like '%WC%' And Cl.LongDescription Not Like '%fml%' Then 'WCP'
				When LPT.ShortDescription = 'Rexel Military Leave' Then 'MIL'
				When LPT.ShortDescription = 'Rexel Military Leave' And CL.LongDescription Not Like '%STD%'  And CL.LongDescription Not Like '%WC%' Then 'HEA'
				When CL.LongDescription Like '%STD%' Then 'STD'
				When LPT.ShortDescription = 'Rexel Non-FMLA' And Cl.LongDescription = 'Corporate' Then 'PER'
				Else 'FMF'
			End

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/******************************************************************
		Build Leave List - Set Current Leave
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set Current Leave'

		Update T
			Set CurrentLeave = 1
		From #TmpLeaveStatus T
		Where T.PeriodId = (Select Top 1 PeriodId From #TmpLeaveStatus T2 Where T2.EventId = T.EventId Order By Cast (T2.BeginDate As Date), T2.PeriodId)
	
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/******************************************************************
		Build Leave List - Set single Action Code
		*******************************************************************/
		Set @varLogMsg = 'Build Leave List - Set single Action Code'

		Update T
			Set CurrentLeave = 0
		From #TmpLeaveStatus T
		Inner Join (Select EventId, PeriodId, Count (*) As RCount From #TmpLeaveStatus T2 Where CurrentLeave = 1 Group By EventId, PeriodId Having Count (*) > 1) T2
			On	T2.EventId = T.EventId
			And	T2.PeriodId = T.PeriodId
		Where T.ADPReasonCode <> (	Select Top 1 T2.ADPReasonCode 
									From #TmpLeaveStatus T2
									Where	T2.EventId = T.EventId
										And T2.PeriodId = T.PeriodId
									Order By Case T2.ADPReasonCode
												When 'FWC' Then 1
												When 'HEA' Then 2
												When 'MIL' Then 3
												When 'PER' Then 4
												When 'STD' Then 5
												When 'WCP' Then 6
												When 'FMF' Then 7
											End)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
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
			Field3)
		Select Distinct
			@intJobID,													-- mapJobID
			@intJobRunLogID,											-- mapJobRunLogID
			0,															-- mapDirectionFlag
			@intSystemID,												-- mapSystemID
			@intClientID,												-- mapClientID
			'H',														-- mapRecordType
			NULL,														-- mapActionCode
			NULL,														-- mapErrorCode
			@key,														-- KeyField1
			@key,														-- KeyField2
			@key,														-- KeyField3
			'H',														-- RecordType
			'036225',													-- Customer Number
			 @sdteRunDate												-- Creation Date

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/***********************************************************************************************
		Detail Record Mapping
		************************************************************************************************/
		Set @varLogMsg = 'Detail Record Mapping'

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
			Field1,																				-- Record Type
			Field6,																				-- Employee ID
			Field7,																				-- Claim type
			Field8,																				-- Claim Number Code Absence Number	Char			Leave Number, no period number
			Field12,																			-- Leave Frequency
			Field15,																			-- Overall Absence Request Status Code
			Field17,																			-- Absence Request Type Start Date
			Field21,																			-- Absence  Request  Type Code (ADP Action code)
			Field23,																			-- Absence Reason Code (ADP Reason Code)
			Field40)																			-- Return to Work date
		Select Distinct
			@intJobID,																			-- mapJobID
			@intJobRunLogID,																	-- mapJobRunLogID
			0,																					-- mapDirectionFlag
			@intSystemID,																		-- mapSystemID
			@intClientID,																		-- mapClientID
			'DT',																				-- mapRecordType
			Null,																				-- mapActionCode
			Null,																				-- mapErrorCode
			Ev.EventId,																			-- KeyField1
			Ev.EventId,																			-- KeyField2
			'LOA',																				-- KeyField3
			'A',																				-- Record Type
			Emp.EmployeeID,																		-- Employee ID
			'TAM',																				-- Claim type
			Ev.EventId,																			-- Claim Number Code Absence Number
			'C',																				-- Leave Frequency
			'APPR',																				-- Overall Absence Request Status Code
			Convert (VarChar,Cast (TLS.BeginDate As Date),112),									-- Absence Request Type Start Date
			'LOA',																				-- Absence  Request  Type Code (ADP Action code)
			TLS.ADPReasonCode,																	-- Absence Reason Code (ADP Reason Code)
			Null																				-- Return to Work date
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join #TmpLEaveStatus TLS
			On	TLS.EventId = Ev.EVentId
			And	TLS.CurrentLeave = 1
		Where Ev.mapJobId = @intJobID
			And TLS.BeginDate < @dteRunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/***********************************************************************************************
		Detail Record Mapping - RTW
		************************************************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - RTW'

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
			Field1,																				-- Record Type
			Field6,																				-- Employee ID
			Field7,																				-- Claim type
			Field8,																				-- Claim Number Code Absence Number	Char			Leave Number, no period number
			Field12,																			-- Leave Frequency
			Field15,																			-- Overall Absence Request Status Code
			Field17,																			-- Absence Request Type Start Date
			Field21,																			-- Absence  Request  Type Code (ADP Action code)
			Field23,																			-- Absence Reason Code (ADP Reason Code)
			Field40)																			-- Return to Work date
		Select Distinct
			@intJobID,																			-- mapJobID
			@intJobRunLogID,																	-- mapJobRunLogID
			0,																					-- mapDirectionFlag
			@intSystemID,																		-- mapSystemID
			@intClientID,																		-- mapClientID
			'DT',																				-- mapRecordType
			Null,																				-- mapActionCode
			Null,																				-- mapErrorCode
			Ev.EventId,																			-- KeyField1
			Ev.EventId,																			-- KeyField2
			'RFL',																				-- KeyField3
			'A',																				-- Record Type
			Emp.EmployeeID,																		-- Employee ID
			'TAM',																				-- Claim type
			Ev.EventId,																			-- Claim Number Code Absence Number
			'C',																				-- Leave Frequency
			'APPR',																				-- Overall Absence Request Status Code
			Convert (VarChar,Cast (TLS.BeginDate As Date),112),									-- Absence Request Type Start Date
			'LOA',																				-- Absence  Request  Type Code (ADP Action code)
			'RFL',																				-- Absence Reason Code (ADP Reason Code)
			Convert (VarChar,Cast (TLS.RTWDate As Date),112)									-- Return to Work date
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And	Emp.PartyID = Ev.EmployeePartyID
		Inner Join #TmpLEaveStatus TLS
			On	TLS.EventId = Ev.EVentId
			And	TLS.CurrentLeave = 1
		Where Ev.mapJobId = @intJobID
			And TLS.BeginDate < @dteRunDate
			And TLS.RTWDate Is Not Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		Select @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() As varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() As varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')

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
