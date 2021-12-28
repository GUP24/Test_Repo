Create Procedure stage.sp_TCS_JobLogic_WVUH_Ultimate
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
	Purpose	:	This Proc will run job-specific logic for WVUH

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	19-Nov-2018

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
		Build Approved Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List'

		Select Distinct
			Lv.EventID,
			Lv.PeriodID,
			Max (Case
				When CL.LongDescription Like '%FMLA%' and RL.ShortDescription Not In ('EE Health', 'Pregnancy-Related', 'Newborn Mother','Newborn Paternity') Then '101'
				When (CL.LongDescription Like '%FMLA%' or CL.LongDescription Like '%STATE%') And RL.ShortDescription = 'Pregnancy-Related' Then '102'
				When (CL.LongDescription Like '%FMLA%' or CL.LongDescription Like '%STATE%') And RL.ShortDescription In ('Newborn Mother','Newborn Paternity') Then '104'
				When (CL.LongDescription Like '%FMLA%' or CL.LongDescription Like '%STATE%') And CL.LongDescription Not Like '%WC%' and RL.ShortDescription = 'EE Health' Then '100'
				When (CL.LongDescription Like '%FMLA%' or (CL.LongDescription Like '%STATE%' And CL.LongDescription Like '%WC%')) Then '108'
				When CL.LongDescription = 'STD' And STD.ClaimId Is Not Null Then '500'
				When CL.LongDescription Not Like '%Corporate%' And RL.ShortDescription = 'Military' Then '301'
				When CL.LongDescription Like '%Corporate%' And RL.ShortDescription = 'Military' Then '300'
				When CL.LongDescription = 'Corporate' And RL.ShortDescription = 'Extended Personal' Then '200'
				When CL.LongDescription = 'Corporate' And LPT.LongDescription = 'Union Business Leave' Then '211'																		--- ?
				When CL.LongDescription Like '%Corporate%' And CL.LongDescription Like '%FMLA%' and LPT.LongDescription = 'Union Medical Leave' Then '212'								--- ?
				When CL.LongDescription Like '%Corporate%' And CL.LongDescription Not Like '%FMLA%' and LPT.LongDescription = 'Union Medical Leave' Then '213'							--- ?
				When CL.LongDescription = 'Corporate' And LPT.LongDescription = 'Union Personal Leave' Then '214'																		--- ?
				When CL.LongDescription Not Like '%FMLA%' And CL.LongDescription Like '%WC%' Then '400'
				When CL.LongDescription = 'Corporate' And LPT.LongDescription = 'Traveler Leave' Then '210'																		--- ?
				When LPT.LongDescription Like '%Corporate%' And CL.LongDescription In ('','Corporate') Then '300'
			End) As ReasonForAbsence,
			Cast(LV.BeginDate As DateTime) As LeaveBeginDate,
			Cast(LV.EndDate As DateTime) As LeaveEndDate,
			Case
				When CL.LongDescription Like '%STD%' Then 1
				Else 0
			End As STDLeave
		Into #T1
		From DataIOFMLLeave Lv
		Left Join DataIOFMLLeaveProtectionStatus LPPS
			On	Lv.mapJobId = LPPS.mapJobId
			And Lv.EventID	 = LPPS.EventID
			And Lv.PeriodID = LPPS.PeriodID
			And Lv.mapErrorCode Is Null
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = Lv.mapJobId
			And	Ev.EventId = Lv.EventId
		Left Join DataIOFMLRefLeaveProtectionType LPT
			On	Lv.mapJobId = LPT.mapJobId
			And LPPS.ProtectionTypeID = LPT.ProtectionTypeID
		Left Join DataIOFMLRefReasonForLeave RL
			On	RL.mapJobId = Lv.mapJobId
			And RL.Id = Ev.ReasonForLeaveId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOFMLEventSTDClaim STD
			On	STD.mapJobId =  Ev.mapJobId
			And	STD.EventId = Ev.EventId
		Where Lv.mapJobID = @intJobID
			And LPPS.ProtectionStatusDescription Like 'Approved%'
			And LV.PeriodTypeCode = 'FULL'
		Group By
			Lv.EventID,
			Lv.PeriodID,
			Cast(LV.BeginDate As DateTime),
			Cast(LV.EndDate As DateTime),
			Case
				When CL.LongDescription Like '%STD%' Then 1
				Else 0
			End

		-- If any period of a Event is STD then treat the entire Event as an STD.
		Update T1
			Set STDLeave = T1STD.STDLeave
		From #T1 T1
		Inner Join #T1 T1STD
			On	T1.EventId = T1STD.EventID
			And T1STD.STDLeave = 1

		-- Create column with index of Approved Period Ids
		Select 
			Row_Number () Over (Partition By Ta.EventID Order By Ta.LeaveBeginDate  Asc) As RowNumber,
			Ta.*,
			0 As StartLeave,
			0 As EndLeave
		Into #T2
		From #T1 Ta

		-- Mark first Leave after a Period or Reason has changed
		Update T2
			Set StartLeave = 	Case
									When TPrior.EventId Is Null	Then 1
									When T2.ReasonForAbsence <> TPrior.ReasonForAbsence Then 1
									When T2.LeaveBeginDate <> DateAdd (dd,1,TPrior.LeaveEndDate) Then 1
									Else 0
								End
		From #T2 T2
		Left Join #T2 TPrior
			On	TPrior.EventId = T2.EventId
			And	TPrior.RowNumber = T2.RowNumber - 1

		-- Mark Last Leave after a Period or Reason has changed
		Update T2
			Set EndLeave = 	Case
								When TNext.EventId Is Null	Then 1
								When T2.ReasonForAbsence <> TNext.ReasonForAbsence Then 1
								When TNext.LeaveBeginDate <> DateAdd (dd,1,T2.LeaveEndDate) Then 1
								Else 0
							End
		From #T2 T2
		Left Join #T2 TNext
			On	TNext.EventId = T2.EventId
			And	TNext.RowNumber = T2.RowNumber + 1

		-- Store End Date of last Leave in Continuse Reason Code set to first Leave in set 
		Update T2
			Set LeaveEndDate = T3.LeaveEndDate
		From #T2 T2
		Inner Join #T2 T3
			On	T3.EventId = T2.EventId
			And T3.StartLeave = 0
			And	T3.RowNumber = (Select Min (T4.RowNumber)
								From #T2 T4
								Where	T4.EventId = T3.EventId
									And	T4.RowNumber >= T2.RowNumber
									And T4.StartLeave = 0
									And T4.EndLeave = 1)
		Where
				T2.StartLeave = 1
			And T2.EndLeave = 0

		-- Select just the First Leave in each set since it now has the Begin And End Date of each set of Leaves with the same ReasonForAbsense and no gaps in the dates.
		Select
			EventID,
			PeriodId,
			ReasonForAbsence,
			LeaveBeginDate,
			LeaveEndDate,
			STDLeave,
			0 As CurrentLeave
		Into #TmpLeaveStatus
		From #T2
		Where StartLeave = 1
		Order By EventId, LeaveBeginDate

		Create Index Idx1 On #TmpLeaveStatus (
			EventId, LeaveBeginDate
		)


		--Mark the first set for each Leave as Current, since the last sent RTW date was used in the selection, this will be the first leave after the RTW date.
		Update #TmpLeaveStatus
			Set CurrentLeave = 1
		From #TmpLeaveStatus T
		Where	T.PeriodId = (Select Top 1 T2.PeriodId From #TmpLeaveStatus T2 Where T2.EventID = T.EventID Order By T2.LeaveBeginDate Desc, T2.LeaveEndDate Desc)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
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
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'HD',																													-- mapRecordType
			'HD',																													-- KeyField1
			'HD',																													-- KeyField2
			'HD',																													-- KeyField3
			'H',																													-- Record Type
			Convert (Varchar,@dRunDate,101)																							-- Create Date

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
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
			Field9)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			Ev.EventId,																												-- KeyField1
			Ev.EventId,																												-- KeyField2
			Ev.EventId,																												-- KeyField3
			Case
				When H.KeyField1 Is Null Then 'A'
			End,																													-- Import Changes for UltiPro 
			RTrim (Emp.EmployeeId),																									-- Employee ID Number 
			TLS.ReasonForAbsence,																									-- Reason for Absence 
/*
			Case
				When TLS.ReasonForAbsence = '500' Then Replace (Convert (Char(10),IsNull (STDCov.UserEliminationPeriodEndDate,STDCov.PlanEliminationPeriodEndDate), 101),'/','')
				Else Replace (Convert (VarChar,Cast (TLS.LeaveBeginDate As DateTime),101),'/','')
			End,																													-- Leave Period Start Date
			Case
				When TLS.ReasonForAbsence = '500' Then Replace (Convert (Char(10),IsNull (Cast (EV.RTWDate As DateTime),DateAdd (dd,1,Cast (TLS.LeaveEndDate As DateTime))), 101),'/','')
				Else Replace (Convert (VarChar,Cast (TLS.LeaveEndDate As DateTime),101),'/','')
			End,																													-- Leave Period End Date
			Case
				When Ev.RTWDate Is Not Null And Ev.RTWDateTypeCode = 'C' And H.KeyField1 Is Not Null Then Replace (Convert (VarChar,Cast (EV.RTWDate As DateTime),101),'/','')
				Else Null
			End,																													-- Full Time RTW Date
*/
			Case
				When TLS.ReasonForAbsence = '500' Then Convert (Char(10),IsNull (STDCov.UserEliminationPeriodEndDate,STDCov.PlanEliminationPeriodEndDate), 101)
				Else Convert (VarChar,Cast (TLS.LeaveBeginDate As DateTime),101)
			End,																													-- Leave Period Start Date
			Case
				When TLS.ReasonForAbsence = '500' Then Convert (Char(10),IsNull (Cast (EV.RTWDate As DateTime),DateAdd (dd,1,Cast (TLS.LeaveEndDate As DateTime))), 101)
				Else Convert (VarChar,Cast (TLS.LeaveEndDate As DateTime),101)
			End,																													-- Leave Period End Date
			Case
				When Ev.RTWDate Is Not Null And Ev.RTWDateTypeCode = 'C' And H.KeyField1 Is Not Null Then Convert (VarChar,Cast (EV.RTWDate As DateTime),101)
				Else Null
			End,																													-- Full Time RTW Date

			Case
				When STDLeave = 0 Then Null
				When Cov.Choice  = 1 Then 'N'
				Else 'Y'
			End,																													-- PTO Indicator
			Case
				When Ev.RTWDate Is Not Null And Ev.RTWDateTypeCode = 'C' And H.KeyField1 Is Not Null Then 'A'
				Else 'L'
			End,																													-- Employment Status
			R8.CompanyCode																											-- Company Code
		From DataIOFMLEvent Ev
		Inner Join #TmpLeaveStatus TLS
			On	TLS.EventId = Ev.EventId
			And	TLS.CurrentLeave = 1
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join DataIOFMLEventSTDClaim STD
			On	STD.mapJobId =  Ev.mapJobId
			And	STD.EventId = Ev.EventId
			And STD.CreateDate = (	Select Max (CreateDate)
									From DataIOFmlEventSTDClaim STD2
									Where	STD.mapJobID = STD2.mapJobID  
										And STD.EventID = STD2.EventID)
		Left Join DataIOSTDClaimCoverage STDCov
			On	STDCov.mapJobId = Ev.mapJobId
			And	STDCov.ClaimId=  STD.ClaimId
		Left Join (	Select
						EmployeeId,
						Max (Choice) As Choice
					From DataIOTCSCoverage
					Where mapJobId = @intJobId
					Group By EmployeeId) Cov
			On	Cov.EmployeeId = Emp.EmployeeId
		Left Join ArchiveDataIOGenericFMLAHistory H
			On	H.mapJobId = Ev.mapJobId
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.KeyField1 = Convert (Varchar,Ev.EventId)
			And H.KeyField2 = Convert (Varchar,Ev.EventId)
			And H.KeyField3 = Convert (Varchar,Ev.EventId)
			and mapArchiveBeginLogID <= @iRunLogId
			and mapArchiveEndLogID >= @iRunLogId
		Left Join dwMapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And R8.EmployeeIdentifier = Emp.EmployeeId
		Where	Ev.mapJobId = @intJobID
			And Convert (VarChar(10),Cast (TLS.LeaveBeginDate As DateTime),112) <= @sRunDate
			And Emp.EmployeeId Is Not Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Set Action Code
		*******************************************************************/
		Set @varLogMsg = 'Set Action Code'

		Update D
			Set	mapActionCode = Case When H.mapErrorCode = '91' Then 'C' End,
				Field1 =	Case
								When H.mapErrorCode = '91' Then H.Field1
								When	IsNull (H.Field6,'') <> IsNull (D.Field6,'')
									or	IsNull (H.Field3,'') <> IsNull (D.Field3,'') Then 'S'
								When	IsNull (H.Field4,'') <> IsNull (D.Field4,'')
									or IsNull (H.Field5,'') <> IsNull (D.Field5,'')
									or IsNull (H.Field6,'') <> IsNull (D.Field6,'') Then 'C'
								Else H.Field1
							End
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLAHistory H
			On	H.mapJobId = D.mapJobId
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
			and mapArchiveBeginLogID <= @iRunLogId
			and mapArchiveEndLogID >= @iRunLogId
		Where	H.mapJobId = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0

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
Go

Exec dba.StageToDBO
Go
