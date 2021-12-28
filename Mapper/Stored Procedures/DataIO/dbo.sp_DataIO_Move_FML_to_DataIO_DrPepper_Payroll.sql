create Procedure  stage.[sp_DataIO_Move_FML_to_DataIO_DrPepper_Payroll]( 
	@intClientID int, 
	@intJobID int, 
	@intSystemID int, 
	@intDirectionFlag int) 

As Begin 
 
/****************************************************************** 
Purpose : This Proc will populate the Dr Pepper Snapple Group DataIO table(s) with FML data 
 
Table(s): 	DataIOFMLEvent 
			DataIOFMLEmployee
			DataIOFMLLeave
			DataIOFMLLeaveProtectionStatus
			DataIOFMLRefLeaveClassification
			DataIOFMLRefLeaveProtectionType
			DataIOFMLPolicyHolderReportGroup			
			DataIOFMLRefLeaveProtectionType
			DataIOFMLRefProtectionStatusReason

Inputs :	mapClientID 
			mapJobID 
			mapSystemID 
			mapDirectionFlag 
 
Returns :	None 
 
Authors :	Sean Macklin	22-Aug-2011
 
History: 
 
			Larry Huse 9-9-15 - Optimized query to improve performance.

Notes: 
 
*******************************************************************/ 
 
Declare @intError int 
Declare @varMessage varchar(2000) 
Declare @varSPName varchar(100) 
Declare @varLogMsg varchar(255) 
Declare @varDWGroupID varchar(20) 
Declare @varClientGroupID varchar(20) 

Declare @intJobRunLogID int 
Declare @vcRegValue varchar(255) 
Declare @dteRunDate Char(8) 
Declare @dtRunDate datetime

Set @varSPName = object_name(@@PROCID) 

Set DateFormat MDY 

Begin Try 

	/****************************************************************** 
	 Get JobRunLogID 
	*******************************************************************/ 
	Set @varLogMsg = 'Get JobRunLogID'

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue Output 

	Set @intJobRunLogID = @vcRegValue 

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

	/****************************************************************** 
	 Set Run Date 
	*******************************************************************/ 
	Set @varLogMsg = 'Set Run Date' 

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue Output 

	If (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
	Begin
		Set @dteRunDate = Convert(VarChar,GetDate(),112)
	End
	Else
	Begin
		Set @dteRunDate = Convert(VarChar,CONVERT(datetime, @vcRegValue),112)
	End

	Set @vcRegValue = NULL 
	
	Set @dtRunDate = convert(datetime,@dteRunDate)
	--Set @dtRunDate = Substring(@dteRunDate, 5, 2) + '/' + Right(@dteRunDate, 2) + '/' + Left(@dteRunDate, 4)

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

	/************************************************************************* 
	 Move FML data into the DataIOFMLEvent table 
	*************************************************************************/ 

	Set @varLogMsg = 'Move FML data into the DataIOFMLEvent table' 

	Insert Into DataIOFMLEvent ( 
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		mapDataChangeDate,
		EmployeePartyID,
		EventID,
		BeginDate,
		EndDate,
		ProjectedEndDate,
		RequestDate,
		LastWorkDate,
		RTWDate,
		RTWDateTypeCode,
		HoursLast12MonthsQuantity,
		OpenLeaveIndicatorCode,
		ClosedReasonCode,
		EmployerApprovedLeaveIndicatorCode,
		ChronicConditionIndicatorCode,
		SicknessAccidentIndicatorCode,
		STDNotificationDate,
		ReasonForLeaveID,
		ReasonForLeaveDetailedID,
		ServiceAgreementID,
		LeaveApproverName,
		LeaveInitiatorName,
		IntakeCompleteTimestamp,
		CreateUserID,
		UpdateUserID,
		CreateDate,
		UpdateDate)
	Select
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		EV.mapJobRunDate,
		EV.FMLEmployee_PartyID,
		EV.EventID,
		EV.BeginDate,
		EV.EndDate,
		EV.ProjectedEndDate,
		EV.RequestDate,
		EV.LastWorkDate,
		EV.RTWDate,
		IsNull (EV.RTWDateTypeCode,''),
		EV.HoursLast12MonthsQuantity,
		EV.OpenLeaveIndicatorCode,
		EV.ClosedReasonCode,
		EV.EmployerApprovedLeaveIndicatorCode,
		EV.ChronicConditionIndicatorCode,
		EV.SicknessAccidentIndicatorCode,
		EV.STDNotificationDate,
		EV.FMLRefReasonForLeave_ID,
		EV.FMLRefReasonForLeaveDescription_ID,
		EV.ServiceAgreementID,
		EV.LeaveApproverName,
		EV.LeaveInitiatorName,
		EV.IntakeCompleteTimestamp,
		EV.CreateUserID,
		EV.UpdateUserID,
		EV.CreateDate,
		EV.UpdateDate
	From FMLEvent EV 
	Where	EV.mapJobID = @intJobID 
		And Convert(VarChar,EV.mapJobRunDate,112) = @dteRunDate 
		And ISNULL(HistoricIndicatorCode,'N') <> 'Y'
		And (   @dteRunDate >= Convert (Char(8),Cast (Ev.BeginDate As DateTime),112)
		     or (    RTWDate <= @dteRunDate
			     And RTWDateTypeCode = 'C'))
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/************************************************************************* 
	 Move FML data into the DataIOFMLLeave table 
	*************************************************************************/ 
	 
	Set @varLogMsg = 'Move FML data into the DataIOFMLLeave table' 


	;with cte as
	(
		select FMLEvent_EventID,
			PeriodID,
			BeginDate
		from FMLEventLeavePeriod EP2
	Where	EP2.mapJobID = @intJobID
		And EP2.mapJobRunDate = @dtRunDate 
		And EP2.BeginDate <= @dtRunDate	
		And EP2.PeriodTypeCode In ('FULL','RED')

	),
	cte2 as
	(
		select FMLEvent_EventID,
			max(BeginDate) as MaxBeginDate
		from cte
		group by FMLEvent_EventID
	),
	cte3 as
	(
		select cte.FMLEvent_EventID,
			cte.PeriodID
		from cte
			inner join cte2
				on cte.FMLEvent_EventID = cte2.FMLEvent_EventID
					and cte.BeginDate = cte2.MaxBeginDate
	),
	cte4 as
	(
		select FMLEvent_EventID,
			min(PeriodID) as PeriodID
		from cte3
		group by FMLEvent_EventID
	)

	Insert Into DataIOFMLLeave ( 
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		mapDataChangeDate,
		PeriodID,
		PhaseID,
		ClassificationID,
		WorkScheduleID,
		EventID,
		BeginDate,
		EndDate,
		RequestDate,
		PeriodTypeCode,
		CancelledIndicatorCode,
		HoursPerWeekScheduledOffQuantity,
		CreateDate,
		UpdateDate,
		CurrentStatus) 
	Select
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		EP.mapJobRunDate,
		EP.PeriodID,
		EP.PhaseID,
		EP.FMLRefLeavePeriodClassification_ClassificationID,
		EP.WorkScheduleID,
		EP.FMLEvent_EventID,
		EP.BeginDate,
		EP.EndDate,
		EP.RequestDate,
		EP.PeriodTypeCode,
		EP.CancelledIndicatorCode,
		EP.HoursPerWeekScheduledOffQuantity,
		EP.CreateDate,
		EP.UpdateDate,
Null--		PS.LeaveStatus
From FMLEventLeavePeriod EP
	Inner Join FMLEvent EV 
			On	EV.mapJobID = @intJobID 
			And Convert(VarChar,EV.mapJobRunDate,112) = @dteRunDate 
			And ISNULL(HistoricIndicatorCode,'N') <> 'Y'
			And (   (    @dteRunDate >= Convert (Char(8),Cast (Ev.BeginDate As DateTime),112) 
				     And @dteRunDate <= Convert (Char(8),Cast (Ev.EndDate As DateTime),112)) 
				 Or DateDiff(dd, Ev.UpdateDate, @dteRunDate) <= 7) 
			And Ev.EventId = EP.FMLEvent_EventId
	inner join cte4
		on EP.FMLEvent_EventID = cte4.FMLEvent_EventID
			and EP.PeriodID = cte4.PeriodID
	Where	EP.mapJobID = @intJobID 
		And EP.PeriodTypeCode In ('FULL','RED')
		And Convert(VarChar,EP.mapJobRunDate,112) = @dteRunDate 
		And EP.BeginDate <= @dtRunDate	
		And Ev.RTWDateTypeCode <> 'C'
		And	Ev.OpenLeaveIndicatorCode = 'C'

/*
	From FMLEventLeavePeriod EP
	Inner Join FMLEvent EV 
			On	EV.mapJobID = @intJobID 
			And Convert(VarChar,EV.mapJobRunDate,112) = @dteRunDate 
			And ISNULL(HistoricIndicatorCode,'N') <> 'Y'
			And (   (    @dteRunDate >= Convert (Char(8),Cast (Ev.BeginDate As DateTime),112)  
				     And @dteRunDate <= Convert (Char(8),Cast (Ev.EndDate As DateTime),112))  
				 Or DateDiff(dd, Ev.UpdateDate, @dteRunDate) <= 7) 
			And Ev.EventId = EP.FMLEvent_EventId
	Where	EP.mapJobID = @intJobID 
		And EP.PeriodTypeCode In ('FULL','RED')
		And Convert(VarChar,EP.mapJobRunDate,112) = @dteRunDate 
		And EP.BeginDate <= @dtRunDate	
		And EP.PeriodID = (Select Top 1  EP2.PeriodID
							From FMLEventLeavePeriod EP2
							Where	EP.mapJobID = EP2.mapJobID
								And Convert(VarChar,EP.mapJobRunDate,112) = EP2.mapJobRunDate
								And EP.FMLEvent_EventID = EP2.FMLEvent_EventID
								And EP2.BeginDate <= @dtRunDate	
								And EP2.PeriodTypeCode In ('FULL','RED')
							Order By
									EP2.BeginDate Desc)									
		And Ev.RTWDateTypeCode <> 'C'
		And	Ev.OpenLeaveIndicatorCode = 'C'
*/

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/************************************************************************* 
	 Move Oldest FML data into the DataIOFMLLeave table 
	*************************************************************************/ 
	 
	Set @varLogMsg = 'Move Oldest FML data into the DataIOFMLLeave table' 

	/* LSH 9/9/15 - Begin changes */

		create table #EP2
	(
		IdentityID int identity(1,1),
		PeriodID int ,
		FMLEvent_EventID int

	)


	create table #EP2Single
	(
		MinIdentityID int,
		PeriodID int ,
		FMLEvent_EventID int

	)

	create table #PS2Table
	(
		FMLEvent_EventID int ,
		FMLEventLeavePeriod_PeriodID int ,
		LeaveStatus varchar(max)
	)

	create table #MinimumEventPeriodIDs
	(
		PeriodID	int ,
		FMLEvent_EventID int
	)




	insert into #PS2Table
	Select FMLEvent_EventID,
				FMLEventLeavePeriod_PeriodID,
				SubString (Max (Right ('0000' + Cast (FMLEvent_EventID As VarChar(3)),4) + Case ProtectionStatusDescription
					When 'Approved' Then '6'+ProtectionStatusDescription
					When 'APPROVED-NON COUNT' Then '5Approved'
					When 'Pending' Then '4'+ProtectionStatusDescription
					When 'Cancelled' Then '3'+ProtectionStatusDescription
					When 'Denied' Then '2'+ProtectionStatusDescription
					When 'Cancelled-Error' Then '1Cancelled'
					Else '4Pending'
				End),6,25) As LeaveStatus	
	From FMLEventLeavePeriodProtectionStatus LPPS2
	Where mapJobID = @intJobID
		And mapJobRunDate = @dtRunDate
	Group By FMLEvent_EventID, FMLEventLeavePeriod_PeriodID


	insert into #MinimumEventPeriodIDs
	select Min (EP4.PeriodID) ,
		EP4.FMLEvent_EventID
	From FMLEventLeavePeriod EP4
		-- Ray Shannon QC205277 Begin
		INNER JOIN #PS2Table  P2
			On EP4.FMLEvent_EventID = P2.FMLEvent_EventID 
			And EP4.PeriodID =  P2.FMLEventLeavePeriod_PeriodID 
			And P2.LeaveStatus != 'Cancelled'
		-- Ray Shannon QC205277 End
	Where	EP4.mapJobID = @intJobID
		And Convert(VarChar,EP4.mapJobRunDate,112) = @dtRunDate
		And EP4.BeginDate <= @dtRunDate	
		And EP4.PeriodTypeCode In ('FULL','RED')
	group by EP4.FMLEvent_EventID



	insert into #EP2
	select EP2.PeriodID ,
		EP2.FMLEvent_EventID
	From FMLEventLeavePeriod EP2
	Left Outer Join FMLRefLeavePeriodClassification CL
						On	CL.mapJobId = EP2.mapJobId
							And CL.ClassificationID = EP2.FMLRefLeavePeriodClassification_ClassificationID
							And CL.mapFileLoadLogID = EP2.mapFileLoadLogID
	Left Outer Join #PS2Table PS2
		on  EP2.FMLEvent_EventID = PS2.FMLEvent_EventID
			And EP2.PeriodID = PS2.FMLEventLeavePeriod_PeriodID
	join #MinimumEventPeriodIDs
		on EP2.FMLEvent_EventID = #MinimumEventPeriodIDs.FMLEvent_EventID
			and EP2.PeriodID >= #MinimumEventPeriodIDs.PeriodID

	Where	@intJobID = EP2.mapJobID
	And @dtRunDate =EP2.mapJobRunDate
--	And @dteRunDate = Convert(VarChar,EP2.mapJobRunDate,112)
	--LSH  And EP.FMLEvent_EventID = EP2.FMLEvent_EventID
	And EP2.BeginDate <= @dtRunDate	
	And EP2.PeriodTypeCode In ('FULL','RED')
	And IsNull (PS2.LeaveStatus,'') <> 'Cancelled'
	And Not Exists (Select *
					From FMLEventLeavePeriod EP3 
					Left Outer Join FMLRefLeavePeriodClassification CL2
							On	CL2.mapJobId = EP3.mapJobId
								And CL2.ClassificationID = EP3.FMLRefLeavePeriodClassification_ClassificationID
								And CL2.mapFileLoadLogID = EP3.mapFileLoadLogID
					left join #MinimumEventPeriodIDs
						on EP3.FMLEvent_EventID = #MinimumEventPeriodIDs.FMLEvent_EventID
							and EP3.PeriodID >= #MinimumEventPeriodIDs.PeriodID
					Where	EP3.mapJobID = EP2.mapJobID
						And EP3.mapJobRunDate = EP2.mapJobRunDate
--						And Convert(VarChar,EP3.mapJobRunDate,112) = Convert(VarChar,EP2.mapJobRunDate,112)
						And EP3.FMLEvent_EventID = EP2.FMLEvent_EventID
						And (CharIndex ('STD',CL2.LongDescription) = CharIndex ('STD',CL.LongDescription) or CharIndex ('STD',CL.LongDescription) = 0)
						And EP3.BeginDate <= @dtRunDate	
						And EP3.PeriodTypeCode In ('FULL','RED')
						And EP2.BeginDate> EP3.EndDate
						And datediff(dd,Cast (IsNull(EP3.EndDate,EP3.BeginDate)As DateTime),Cast (EP2.BeginDate As DateTime)) <= 2
												)
	Order By Case When charindex ('STD',CL.LongDescription) > 0 Then 0 Else 1 End,
		EP2.BeginDate Desc


	insert into #EP2Single (FMLEvent_EventID, MinIdentityID)
	select FMLEvent_EventID , min(IdentityID)
	from #EP2
	group by FMLEvent_EventID

	update #EP2Single
	set PeriodID = #EP2.PeriodID
	from #EP2
	where IdentityID = #EP2Single.MinIdentityID

	Insert Into DataIOFMLLeave ( 
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		mapDataChangeDate,
		PeriodID,
		PhaseID,
		ClassificationID,
		WorkScheduleID,
		EventID,
		BeginDate,
		EndDate,
		RequestDate,
		PeriodTypeCode,
		CancelledIndicatorCode,
		HoursPerWeekScheduledOffQuantity,
		CreateDate,
		UpdateDate,
		CurrentStatus) 

	Select
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		EP.mapJobRunDate,
		EP.PeriodID,
		EP.PhaseID,
		EP.FMLRefLeavePeriodClassification_ClassificationID,
		EP.WorkScheduleID,
		EP.FMLEvent_EventID,
		EP.BeginDate,
		EP.EndDate,
		EP.RequestDate,
		EP.PeriodTypeCode,
		EP.CancelledIndicatorCode,
		EP.HoursPerWeekScheduledOffQuantity,
		EP.CreateDate,
		EP.UpdateDate,
		PS.LeaveStatus
	From FMLEventLeavePeriod EP
		Left Outer Join #PS2Table PS
			on  EP.FMLEvent_EventID = PS.FMLEvent_EventID
				And EP.PeriodID = PS.FMLEventLeavePeriod_PeriodID
			join #EP2Single EP2
				on EP.PeriodID = EP2.PeriodID
					and EP.FMLEvent_EventID = EP2.FMLEvent_EventID
	Where	EP.mapJobID = @intJobID 
		And EP.PeriodTypeCode In ('FULL','RED')
		And Convert(VarChar,EP.mapJobRunDate,112) = @dteRunDate 
		And IsNull (PS.LeaveStatus,'') <> 'Cancelled'
		And EP.BeginDate <= @dtRunDate	



	--Insert Into DataIOFMLLeave ( 
	--	mapJobID,
	--	mapJobRunLogID,
	--	mapDirectionFlag,
	--	mapSystemID,
	--	mapClientID,
	--	mapRecordType,
	--	mapActionCode,
	--	mapErrorCode,
	--	mapDataChangeDate,
	--	PeriodID,
	--	PhaseID,
	--	ClassificationID,
	--	WorkScheduleID,
	--	EventID,
	--	BeginDate,
	--	EndDate,
	--	RequestDate,
	--	PeriodTypeCode,
	--	CancelledIndicatorCode,
	--	HoursPerWeekScheduledOffQuantity,
	--	CreateDate,
	--	UpdateDate,
	--	CurrentStatus) 
	--Select
	--	@intJobID,
	--	@intJobRunLogID,
	--	@intDirectionFlag,
	--	@intSystemID,
	--	@intClientID,
	--	NULL,
	--	NULL,
	--	NULL,
	--	EP.mapJobRunDate,
	--	EP.PeriodID,
	--	EP.PhaseID,
	--	EP.FMLRefLeavePeriodClassification_ClassificationID,
	--	EP.WorkScheduleID,
	--	EP.FMLEvent_EventID,
	--	EP.BeginDate,
	--	EP.EndDate,
	--	EP.RequestDate,
	--	EP.PeriodTypeCode,
	--	EP.CancelledIndicatorCode,
	--	EP.HoursPerWeekScheduledOffQuantity,
	--	EP.CreateDate,
	--	EP.UpdateDate,
	--	PS.LeaveStatus
	--From FMLEventLeavePeriod EP
	--	Left Outer Join (Select FMLEvent_EventID,
	--					FMLEventLeavePeriod_PeriodID,
	--					SubString (Max (Right ('0000' + Cast (FMLEvent_EventID As VarChar(3)),4) + Case ProtectionStatusDescription
	--						When 'Approved' Then '6'+ProtectionStatusDescription
	--						When 'APPROVED-NON COUNT' Then '5Approved'
	--						When 'Pending' Then '4'+ProtectionStatusDescription
	--						When 'Cancelled' Then '3'+ProtectionStatusDescription
	--						When 'Denied' Then '2'+ProtectionStatusDescription
	--						When 'Cancelled-Error' Then '1Cancelled'
	--						Else '4Pending'
	--					End),6,25) As LeaveStatus	
	--				From FMLEventLeavePeriodProtectionStatus LPPS
	--				Where mapJobID = @intJobID
	--					And mapJobRunDate = @dtRunDate
	--				Group By FMLEvent_EventID, FMLEventLeavePeriod_PeriodID) PS
	--		On EP.FMLEvent_EventID = PS.FMLEvent_EventID
	--		And EP.PeriodID = PS.FMLEventLeavePeriod_PeriodID
	--Where	EP.mapJobID = @intJobID 
	--	And EP.PeriodTypeCode In ('FULL','RED')
	--	And Convert(VarChar,EP.mapJobRunDate,112) = @dteRunDate 
	--	And IsNull (PS.LeaveStatus,'') <> 'Cancelled'
	--	And EP.BeginDate <= @dtRunDate	
	--	And EP.PeriodID = (Select Top 1 EP2.PeriodID
	--						From FMLEventLeavePeriod EP2
	--						Left Outer Join FMLRefLeavePeriodClassification CL
	--							On	CL.mapJobId = EP2.mapJobId
	--							And CL.ClassificationID = EP2.FMLRefLeavePeriodClassification_ClassificationID
	--							And CL.mapFileLoadLogID = EP2.mapFileLoadLogID
	--						Left Outer Join (Select FMLEvent_EventID,
	--										FMLEventLeavePeriod_PeriodID,
	--										SubString (Max (Right ('0000' + Cast (FMLEvent_EventID As VarChar(3)),4) + Case ProtectionStatusDescription
	--											When 'Approved' Then '6'+ProtectionStatusDescription
	--											When 'APPROVED-NON COUNT' Then '5Approved'
	--											When 'Pending' Then '4'+ProtectionStatusDescription
	--											When 'Cancelled' Then '3'+ProtectionStatusDescription
	--											When 'Denied' Then '2'+ProtectionStatusDescription
	--											When 'Cancelled-Error' Then '1Cancelled'
	--											Else '4Pending'
	--										End),6,25) As LeaveStatus	
	--									From FMLEventLeavePeriodProtectionStatus LPPS2
	--									Where mapJobID = @intJobID
	--										And mapJobRunDate = @dtRunDate
	--									Group By FMLEvent_EventID, FMLEventLeavePeriod_PeriodID) PS2
	--									On EP2.FMLEvent_EventID = PS2.FMLEvent_EventID
	--									And EP2.PeriodID = PS2.FMLEventLeavePeriod_PeriodID
	--						Where	EP.mapJobID = EP2.mapJobID
	--							And Convert(VarChar,EP.mapJobRunDate,112) = Convert(VarChar,EP2.mapJobRunDate,112)
	--							And EP.FMLEvent_EventID = EP2.FMLEvent_EventID
	--							And EP2.BeginDate <= @dtRunDate	
	--							And EP2.PeriodTypeCode In ('FULL','RED')
	--							And IsNull (PS2.LeaveStatus,'') <> 'Cancelled'
	--							And Not Exists (Select *
	--											From FMLEventLeavePeriod EP3 
	--											Left Outer Join FMLRefLeavePeriodClassification CL2
	--											On	CL2.mapJobId = EP3.mapJobId
	--											And CL2.ClassificationID = EP3.FMLRefLeavePeriodClassification_ClassificationID
	--											And CL2.mapFileLoadLogID = EP3.mapFileLoadLogID
	--											Where	EP3.mapJobID = EP2.mapJobID
	--												And Convert(VarChar,EP3.mapJobRunDate,112) = Convert(VarChar,EP2.mapJobRunDate,112)
	--												And EP3.FMLEvent_EventID = EP2.FMLEvent_EventID
	--												And (CharIndex ('STD',CL2.LongDescription) = CharIndex ('STD',CL.LongDescription) or CharIndex ('STD',CL.LongDescription) = 0)
	--												And EP3.BeginDate <= @dtRunDate	
	--												And EP3.PeriodTypeCode In ('FULL','RED')
	--												And EP2.BeginDate> EP3.EndDate
	--												And datediff(dd,Cast (IsNull(EP3.EndDate,EP3.BeginDate)As DateTime),Cast (EP2.BeginDate As DateTime)) <= 2
	--												And EP3.PeriodID >= (Select Min (EP4.PeriodID)
	--																	 From FMLEventLeavePeriod EP4
	--																	 Where	EP4.mapJobID = EP3.mapJobID
	--																		And Convert(VarChar,EP4.mapJobRunDate,112) = Convert(VarChar,EP3.mapJobRunDate,112)
	--																		And EP4.FMLEvent_EventID = EP3.FMLEvent_EventID
	--																		And EP4.BeginDate <= @dtRunDate	
	--																		And EP4.PeriodTypeCode In ('FULL','RED')))
	--							And EP2.PeriodID >= (Select Min (EP4.PeriodID)
	--												From FMLEventLeavePeriod EP4
	--												Where	EP4.mapJobID = EP2.mapJobID
	--													And Convert(VarChar,EP4.mapJobRunDate,112) = Convert(VarChar,EP2.mapJobRunDate,112)
	--													And EP4.FMLEvent_EventID = EP2.FMLEvent_EventID
	--													And EP4.BeginDate <= @dtRunDate	
	--													And EP4.PeriodTypeCode In ('FULL','RED'))
	--						Order By
	--								Case When charindex ('STD',CL.LongDescription) > 0 Then 0 Else 1 End,
	--								EP2.BeginDate Desc)

	/* LSH 9/9/15 - End changes */


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 
	
	/************************************************************************* 
	 Move FML data into the DataIOFMLLeaveProtectionStatus table 
	*************************************************************************/ 

	Set @varLogMsg = 'Move FML data into the DataIOFMLLeaveProtectionStatus table' 

	Insert Into DataIOFMLLeaveProtectionStatus ( 
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		mapDataChangeDate,
		EventID,
		PeriodID,
		ProtectionTypeID,
		ProtectionStatusID,
		ProtectionStatusDescription,
		ProtectionStatusReasonID,
		DaysProtectionAvailable,
		HoursProtectionAvailable,
		MinutesProtectionAvailable,
		WeeksProtectionAvailable,
		DaysProtectionTaken,
		HoursProtectionTaken,
		MinutesProtectionTaken,
		WeeksProtectionTaken,
		CreateDate,
		UpdateDate) 
	Select 
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		EPPS.mapJobRunDate,
		EPPS.FMLEvent_EventID,
		EPPS.FMLEventLeavePeriod_PeriodID,
		EPPS.ProtectionTypeID,
		EPPS.ProtectionStatusID,
		EPPS.ProtectionStatusDescription,
		EPPS.FLMRefProtectionStatusReason_ID,
		EPPS.DaysProtectionAvailable,
		EPPS.HoursProtectionAvailable,
		EPPS.MinutesProtectionAvailable,
		EPPS.WeeksProtectionAvailable,
		EPPS.DaysProtectionTaken,
		EPPS.HoursProtectionTaken,
		EPPS.MinutesProtectionTaken,
		EPPS.WeeksProtectionTaken,
		EPPS.CreateDate,
		EPPS.UpdateDate
	From	FMLEventLeavePeriodProtectionStatus EPPS 
	Where	EPPS.mapJobID = @intJobID 
		And	Convert(VarChar,EPPS.mapJobRunDate,112) = @dteRunDate 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/*************************************************************************                                    
	Move FML data into the DataIOFMLRefLeaveClassification table                                    
	*************************************************************************/                                     
             
	Set @varLogMsg = 'Move FML data into the DataIOFMLRefLeaveClassification table'                           
                                    
	Insert Into DataIOFMLRefLeaveClassification (        
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClassificationID,
		ShortDescription,
		LongDescription,
		FMLACoverageIndicatorCode,
		OtherCoverageIndicatorCode,
		STDCoverageIndicatorCode,
		StatusProtectionsIndicatorCode,
		WorkersCompensationIndicatorCode,
		MaintainedByMethodCode,
		ActiveIndicatorCode,
		CreateRecordUserId,
		UpdateRecordUserId,
		CreateDate,
		UpdateDate)        
	Select
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		REFCLS.ClassificationID,
		REFCLS.ShortDescription,
		REFCLS.LongDescription,
		REFCLS.FMLACoverageIndicatorCode,
		REFCLS.OtherCoverageIndicatorCode,
		REFCLS.STDCoverageIndicatorCode,
		REFCLS.StatusProtectionsIndicatorCode,
		REFCLS.WorkersCompensationIndicatorCode,
		REFCLS.MaintainedByMethodCode,
		REFCLS.ActiveIndicatorCode,
		REFCLS.CreateRecordUserId,
		REFCLS.UpdateRecordUserId,
		REFCLS.CreateDate,
		REFCLS.UpdateDate
	From FMLRefLeavePeriodClassification REFCLS
	Where	REFCLS.mapJobID = @intJobID                                    
		And	Convert(VarChar,REFCLS.mapJobRunDate,112) = @dteRunDate 


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/************************************************************************* 
	 Move FML data into the DataIOFMLEmployee table 
	*************************************************************************/ 

	Set @varLogMsg = 'Move FML data into the DataIOFMLEmployee table' 

	Insert Into DataIOFMLEmployee ( 
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		mapDataChangeDate,
		PartyID,
		EmployerPartyId,
		Prefix,
		Suffix,
		LastName,
		FirstName,
		MiddleName,
		Gender,
		DateOfBirth,
		MaritalStatus,
		TaxPayerID,
		TaxPayerIDType,
		PartyIDLocationCode,
		EmployeeID,
		JobTitle,
		OriginalHireDate,
		HireDate,
		STDCoverageBeginDate,
		EconomicHardshipIndicatorCode,
		SpouseEmployedBySameEmployerIndicator,
		KeyEmployeeIndicator,
		ReportGroupId,
		EarningsTypeCode,
		WeekEarningsAmount,
		CreateDate,
		UpdateDate)
	Select Distinct
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		IND.mapJobRunDate,
		IND.PartyID,
		IND.EmployerPartyId,
		IND.Prefix,
		IND.Suffix,
		IND.LastName,
		IND.FirstName,
		IND.MiddleName,
		IND.Gender,
		IND.DateOfBirth,
		IND.MaritalStatus,
		TX.TaxPayerID,
		TX.TaxPayerIDType,
		EMP.PartyIDLocationCode,
		EMP.EmployeeID,
		EMP.JobTitle,
		EMP.OriginalHireDate,
		EMP.HireDate,
		EMP.STDCoverageBeginDate,
		EMP.EconomicHardshipIndicatorCode,
		EMP.SpouseEmployedBySameEmployerIndicator,
		EMP.KeyEmployeeIndicator,
		EMP.ReportGroupId,
		EMP.EarningsTypeCode,
		EMP.WeekEarningsAmount,
		IND.CreateDate,
		IND.UpdateDate
	From FMLEmployeeIndividual IND 
	Left Join FMLEmployeeTaxPayer TX
		On	IND.PartyID = TX.PartyId
		And	IND.mapJobID=TX.mapJobID
		And	Convert(VarChar,TX.mapJobRunDate,112) = @dteRunDate 
	Left Join FMLEmployeeEmploymentInfo EMP
		On	IND.PartyID = EMP.PartyId
		And	IND.mapJobID=EMP.mapJobID
		And	Convert(VarChar,EMP.mapJobRunDate,112) = @dteRunDate 
		and IND.EmployerPartyId = EMP.EmployerPartyId
	Where	IND.mapJobID = @intJobID 
		And	Convert(VarChar,IND.mapJobRunDate,112) = @dteRunDate 

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/*************************************************************************   
	Move FML data into the DataIOFMLPolicyHolderReportGroup table   
	*************************************************************************/   

	Set @varLogMsg = 'Move FML data into the DataIOFMLPolicyHolderReportGroup table'   

	Insert Into DataIOFMLPolicyHolderReportGroup (   
		mapJobID,  
		mapJobRunLogID,  
		mapDirectionFlag,  
		mapSystemID,  
		mapClientID,  
		mapRecordType,  
		mapActionCode,  
		mapErrorCode,  
		mapDataChangeDate,  
		EmployeePartyID,   
		ReportGroupId,   
		BeginDate,   
		EndDate,   
		LongName,   
		ShortName,   
		CreateDate,   
		UpdateDate,   
		EmployerPartyID)  
	Select Distinct  
		@intJobID,  
		@intJobRunLogID,  
		@intDirectionFlag,  
		@intSystemID,  
		@intClientID,  
		NULL,  
		NULL,  
		NULL,  
		RG.mapJobRunDate,  
		RG.PartyID,   
		RG.ReportGroupId,   
		RG.BeginDate,   
		RG.EndDate,   
		RG.LongName,   
		RG.ShortName,   
		RG.CreateDate,   
		RG.UpdateDate,   
		RG.EmployerPartyID  
		From FMLPolicyHolderReportGroup RG    
	Where RG.mapJobID = @intJobID   
	And Convert(VarChar,RG.mapJobRunDate,112) = @dteRunDate   

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   

	/*************************************************************************   
	Move FML data into the DataIOFMLRefLeaveProtectionType table   
	*************************************************************************/   

	Set @varLogMsg = 'Move FML data into the DataIOFMLRefLeaveProtectionType table'   

	Insert Into DataIOFMLRefLeaveProtectionType (   
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
		mapActionCode, 
		mapErrorCode, 
		mapDataChangeDate, 
		ProtectionTypeID, 
		PartyId, 
		SituationId, 
		FMLAConcurrentIndicatorCode, 
		SecondaryJurisdictionCode, 
		EntitlementModeCode, 
		FrequencyModeCode, 
		ProtectionJurisdictionTypeCode, 
		EntitlementDaysQuantity, 
		ProtectionEntitlementFrequencyQuantity, 
		ShortDescription, 
		LongDescription, 
		Comment, 
		ActiveIndicatorCode, 
		CreateRecordUserId, 
		UpdateRecordUserId, 
		CreateDate, 
		UpdateDate)  
	Select Distinct  
		@intJobID,  
		@intJobRunLogID,  
		@intDirectionFlag,  
		@intSystemID,  
		@intClientID,  
		NULL,  
		NULL,  
		NULL,  
		PT.mapJobRunDate,
		PT.ProtectionTypeID, 
		PT.PartyId, 
		PT.SituationId, 
		PT.FMLAConcurrentIndicatorCode, 
		PT.SecondaryJurisdictionCode, 
		PT.EntitlementModeCode, 
		PT.FrequencyModeCode, 
		PT.ProtectionJurisdictionTypeCode, 
		PT.EntitlementDaysQuantity, 
		PT.ProtectionEntitlementFrequencyQuantity, 
		PT.ShortDescription, 
		PT.LongDescription, 
		PT.Comment, 
		PT.ActiveIndicatorCode, 
		PT.CreateRecordUserId, 
		PT.UpdateRecordUserId, 
		PT.CreateDate, 
		PT.UpdateDate		  
	From FMLRefLeavePeriodProtectionType PT    
	Where PT.mapJobID = @intJobID   
	And Convert(VarChar,PT.mapJobRunDate,112) = @dteRunDate   

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   

	/*************************************************************************   
	Move FML data into the DataIOFMLRefProtectionStatusReason table   
	*************************************************************************/   

	Set @varLogMsg = 'Move FML data into the DataIOFMLRefProtectionStatusReason table'   

	Insert Into DataIOFMLRefProtectionStatusReason (   
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
		mapActionCode, 
		mapErrorCode, 
		mapDataChangeDate, 
		ID, 
		StatusID, 
		ShortDescription, 
		LongDescription, 
		CreateDate, 
		UpdateDate)  
	Select Distinct  
		@intJobID, 
		@intJobRunLogID, 
		@intDirectionFlag, 
		@intSystemID, 
		@intClientID, 
		NULL, 
		NULL, 
		NULL, 
		PSR.mapJobRunDate, 
		PSR.ID, 
		PSR.StatusID, 
		PSR.ShortDescription, 
		PSR.LongDescription, 
		PSR.CreateDate, 
		PSR.UpdateDate	  
	From FMLRefProtectionStatusReason PSR
	Where PSR.mapJobID = @intJobID   
	And Convert(VarChar,PSR.mapJobRunDate,112) = @dteRunDate   

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************                                    
 Move FML data into the DataIOFMLEventSTDClaim table                                    
*************************************************************************/                                     
             
	Set @varLogMsg = 'Move FML data into the DataIOFMLEventSTDClaim table'                      
	                                    
	Insert Into DataIOFMLEventSTDClaim (        
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		EventID,
		ClaimID,
		ClaimSystemCode,
		CreateDate,
		UpdateDate)                                 
	Select
		@intJobID,
		@intJobRunLogID,
		@intDirectionFlag,
		@intSystemID,
		@intClientID,
		NULL,
		NULL,
		NULL,
		EVSTD.FMLEvent_EventID,
		EVSTD.ClaimID,
		EVSTD.ClaimSystemCode,
		EVSTD.CreateDate,
		EVSTD.UpdateDate
	From FMLEventSTDClaim EVSTD
	Where	EVSTD.mapJobID = @intJobID                                    
		And Convert(VarChar,EVSTD.mapJobRunDate,112) = @dteRunDate   

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************************************************************************************************
Bas Tables
*****************************************************************************************************************************************************************/ 

/*************************************************************************
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
*************************************************************************/ 

	Set	@varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

	Select Distinct
		IA.ClaimantCustomerID,
		IA.ClaimID,
		CP.ClaimPaymentID
	Into #t
	From basIndividualAgreement IA
	Inner Join basClaim C
		On	IA.ClaimID = C.ClaimID
		And IA.mapJobID = C.mapJobID
	Inner Join basClaimStatus CS
		On	IA.ClaimID = CS.ClaimID
		And IA.mapJobID = CS.mapJobID
	Inner Join carOCIBASClaimStatusMapping M
		On	M.BASEventCode = CS.ClaimStatusEventCode
		And M.BASTypeCode = CS.ClaimStatusTypeCode
		And M.BASReasonCode = CS.ClaimStatusReasonCode	
	Inner Join mapJobBASPolicy P
		On	IA.PolicyID = P.basPolicyID
		And IA.mapJobID = P.mapJobID
	Left Join basClaimPayment CP
		On	IA.ClaimID = CP.ClaimID
		And IA.mapJobID = CP.mapJobID		
		And CP.ClaimPaymentRecordCreateTimestamp >= IsNull(P.cpHistoricalDate, '1900-01-01')
	Where	IA.mapJobID = @intJobID
		And C.RowCreateDate >= IsNull(P.cpHistoricalDate, '1900-01-01')
		And M.OCIStatusReasOn NOT IN ('Marked Up In Error')
		And C.AdminAreaCode NOT IN ('LIF')
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Create NonClustered Index IDX_t On #t (ClaimantCustomerID, ClaimID, ClaimPaymentID)
				
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

/*************************************************************************
 Move BAS data Into the DataIOMember table
*************************************************************************/ 
 
	Set @varLogMsg = 'Move BAS data Into the DataIOMember table' 
	 
	Insert Into	DataIOMember (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		MemberGUID,
		TestFlag,
		RelationCode,
		SSN,
		DependentOrder,
		BeneficiaryCode,
		VerificationFlag,
		VerificationEffectiveDate,
		EmploymentStatusCode,
		EmploymentStatusEffectiveDate,
		MemberStatusCode,
		MemberStatusEffectiveDate,
		ClassCode,
		ClassEffectiveDate,
		LocationCode,
		LocationEffectiveDate,
		DepartmentCode,
		DepartmentEffectiveDate,
		JobTitleCode,
		JobTitleEffectiveDate,
		OccupationCode,
		HoursWorkedPerWeek,
		PayCycleCode,
		PayStatusCode,
		PayCheckFreq,
		BirthDate,
		BirthState,
		HireDate,
		RehireDate,
		AdjustedHireDate,
		TerminationDate,
		RetirementDate,
		LOABeginDate,
		LOAEndDate,
		LOAStatusCode,
		LOAPayStatusCode,
		LTDBeginDate,
		LTDEndDate,
		DeathDate,
		DisabledFlag,
		LoginUserName,
		LoginPassword,
		GenderCode,
		MaritalStatusCode,
		NamePrefix,
		NameFirst,
		NameMiddle,
		NameLast,
		NameSuffix,
		Address1,
		Address2,
		City,
		State,
		Zip,
		County,
		Country,
		AddressEffectiveDate,
		OverrideEligibilityFlag,
		OverrideZip,
		OverrideState,
		HomePhone,
		CellPhone,
		WorkPhone,
		WorkPhoneExt,
		Fax,
		Email)
	Select Distinct
		@intJobID,								-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		'ME',									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		Tmp.ClaimantCustomerID,					-- SubscriberID
		Tmp.ClaimantCustomerID,					-- MemberID
		Null,									-- MemberGUID
		0,										-- TestFlag
		'E',									-- RelationCode
		TaxPayer.TaxPayerID,					-- SSN
		Null,									-- DependentOrder
		Null,									-- BeneficiaryCode
		Null,									-- VerificationFlag
		Null,									-- VerificationEffectiveDate
		Null,									-- EmploymentStatusCode
		Null,									-- EmploymentStatusEffectiveDate
		Null,									-- MemberStatusCode
		Null,									-- MemberStatusEffectiveDate
		Null,									-- ClassCode
		Null,									-- ClassEffectiveDate
		Null,									-- LocationCode
		Null,									-- LocationEffectiveDate
		Null,									-- DepartmentCode
		Null,									-- DepartmentEffectiveDate
		Null,									-- JobTitleCode
		Null,									-- JobTitleEffectiveDate
		Null,									-- OccupationCode
		Null,									-- HoursWorkedPerWeek
		Null,									-- PayCycleCode
		Null,									-- PayStatusCode
		Null,									-- PayCheckFreq
		Individual.BirthDate,					-- BirthDate
		Null,									-- BirthState
		Null,									-- HireDate
		Null,									-- RehireDate
		Null,									-- AdjustedHireDate
		Null,									-- TerminationDate			
		Null,									-- RetirementDate			
		Null,									-- LOABeginDate
		Null,									-- LOAEndDate
		Null,									-- LOAStatusCode
		Null,									-- LOAPayStatusCode
		Null,									-- LTDBeginDate
		Null,									-- LTDEndDate
		Individual.DeathDate,					-- DeathDate			
		Null,									-- DisabledFlag
		Null,									-- LoginUserName
		Null,									-- LoginPassword
		Individual.GenderCode,					-- GenderCode
		Null,									-- MaritalStatusCode
		IName.PrefixCode,						-- NamePrefix
		IName.FirstName,						-- NameFirst
		IName.MiddleName,						-- NameMiddle
		IName.LastName,							-- NameLast
		IName.SuffixText,						-- NameSuffix
		IAddress.FirstLineAddress,				-- Address1
		IAddress.SecondLineAddress,				-- Address2
		IAddress.CityName,						-- City
		IAddress.SecondaryJurisdictionCode,		-- State
		IAddress.PostalCode,					-- Zip
		IAddress.CountyCode,					-- County
		Null,									-- Country
		Null,									-- AddressEffectiveDate
		Null,									-- OverrideEligibilityFlag
		Null,									-- OverrideZip
		Null,									-- OverrideState
		Null,									-- HomePhone
		Null,									-- CellPhone
		Null,									-- WorkPhone
		Null,									-- WorkPhoneExt
		Null,									-- Fax
		Null									-- Email
	From #t Tmp
	Inner Join basIndividual Individual
		On Tmp.ClaimantCustomerID = Individual.CustomerID
	Inner Join basTaxPayerID TaxPayer
		On Tmp.ClaimantCustomerID = TaxPayer.CustomerID		
	Inner Join basIndividualName IName
		On Tmp.ClaimantCustomerID = IName.CustomerID
	Left Join basIndividualAddress IAddress
		On Tmp.ClaimantCustomerID = IAddress.CustomerID		
	Where	IAddress.LocationStatusCode = 'PMN'
		And Individual.mapJobID = @intJobID
		And IName.mapJobID = @intJobID
		And IAddress.mapJobID = @intJobID
		And TaxPayer.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data Into the DataIOClaim table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOClaim table' 

	Insert Into	DataIOClaim (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		ClaimID,
		BeginRowDate,
		EndRowDate,
		RowCreateDate,
		UserCreateID,
		UserUpdateID,
		ClaimantCustomerID,
		UserID,
		AdminAreaCode,
		UserGroupID,
		ClaimReceiveDate,
		EmployeeFormReceiveCode,
		EmployerFormReceiveCode,
		MedicalInformationReceiveCode,
		ClaimSourceSystemCode,
		SourceSystemClaimID,
		UPCEmployeePolicyCode,
		ClaimLitigation,
		ClaimEditCode,
		LastPaymentEndDate,
		ClaimFileLocationCode,
		ClaimConversionDate,
		LeadDayQuantity,
		RecurrentClaimFICAComponentCode,
		ClaimPhaseCode,
		CashFlowPlusIndicatorCode,
		BuyoutIndicatorCode,
		TakeoverClaimIndicatorCode,
		ClaimInformationCompleteDate,
		ClaimTypeCode,
		ClaimPaymentFrequencyCode,
		LifeClaimedAmount,
		ADDClaimantAmount,
		GroupUniversalLifeIndicatorCode,
		ReinsuranceIndicatorCode,
		ExtractDate,
		NavilinkIndicatorCode,
		InsuringEntityCode,
		CCPPlatformIndicatorCode)
	Select Distinct
		@intJobID,								-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		Tmp.ClaimantCustomerID,					-- SubscriberID
		Tmp.ClaimantCustomerID,					-- MemberID
		C.ClaimID,							 	-- ClaimID
		C.BeginRowDate,						 	-- BeginRowDate
		C.EndRowDate,						 	-- EndRowDate
		C.RowCreateDate,					 	-- RowCreateDate
		C.UserCreateID,						 	-- UserCreateID
		C.UserUpdateID,						 	-- UserUpdateID
		C.ClaimantCustomerID,				 	-- ClaimantCustomerID
		C.UserID,							 	-- UserID
		C.AdminAreaCode,					 	-- AdminAreaCode
		C.UserGroupID,						 	-- UserGroupID
		C.ClaimReceiveDate,					 	-- ClaimReceiveDate
		C.EmployeeFormReceiveCode,			 	-- EmployeeFormReceiveCode
		C.EmployerFormReceiveCode,			 	-- EmployerFormReceiveCode
		C.MedicalInformationReceiveCode,	 	-- MedicalInformationReceiveCode
		C.ClaimSourceSystemCode,			 	-- ClaimSourceSystemCode
		C.SourceSystemClaimID,				 	-- SourceSystemClaimID
		C.UPCEmployeePolicyCode,			 	-- UPCEmployeePolicyCode
		C.ClaimLitigatiOn,					 	-- ClaimLitigation
		C.ClaimEditCode,					 	-- ClaimEditCode
		C.LastPaymentEndDate,				 	-- LastPaymentEndDate
		C.ClaimFileLocationCode,			 	-- ClaimFileLocationCode
		C.ClaimConversionDate,				 	-- ClaimConversionDate
		C.LeadDayQuantity,					 	-- LeadDayQuantity
		C.RecurrentClaimFICAComponentCode,	 	-- RecurrentClaimFICAComponentCode
		C.ClaimPhaseCode,					 	-- ClaimPhaseCode
		C.CashFlowPlusIndicatorCode,		 	-- CashFlowPlusIndicatorCode
		C.BuyoutIndicatorCode,				 	-- BuyoutIndicatorCode
		C.TakeoverClaimIndicatorCode,		 	-- TakeoverClaimIndicatorCode
		C.ClaimInformationCompleteDate,		 	-- ClaimInformationCompleteDate
		C.ClaimTypeCode,					 	-- ClaimTypeCode
		C.ClaimPaymentFrequencyCode,		 	-- ClaimPaymentFrequencyCode
		C.LifeClaimedAmount,				 	-- LifeClaimedAmount
		C.ADDClaimantAmount,				 	-- ADDClaimantAmount
		C.GroupUniversalLifeIndicatorCode,	 	-- GroupUniversalLifeIndicatorCode
		C.ReinsuranceIndicatorCode,			 	-- ReinsuranceIndicatorCode
		C.ExtractDate,						 	-- ExtractDate
		C.NavilinkIndicatorCode,			 	-- NavilinkIndicatorCode
		C.InsuringEntityCode,				 	-- InsuringEntityCode
		C.CCPPlatformIndicatorCode				-- CCPPlatformIndicatorCode
	From basClaim C
	Inner Join #t Tmp
		On Tmp.ClaimID = C.ClaimID
	Where	C.mapJobId = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

/*************************************************************************
 Move BAS data Into the DataIOClaimPayment table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOClaimPayment table' 

	Insert Into	DataIOClaimPayment (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		ClaimID,
		ClaimPaymentID,
		BeginRowDate,
		EndRowDate,
		ClaimPaymentRecordCreateTimestamp,
		ServiceTypeCode,
		PaymentTypeCode,
		PaymentScheduleUserID,
		ApproverUserID,
		CompanyFundCode,
		CompanyFundBankID,
		CompanyFundBankSequenceID,
		ClaimPaymentTransmissionMethodCode,
		DirectDepositCode,
		ClaimPaymentAmount,
		PayeeCustomerID,
		PayeeInternalSequenceID,
		RoutingMethodCode,
		ReissueCode,
		PaymentPeriodBeginDate,
		PaymentPeriodEndDate,
		ClaimPaymentDisplayID,
		PolicyFICAMatchIndicatorCode,
		AlternateFundingTypeCode,
		CheckDate,
		ExtractDate)
	Select Distinct
		@intJobID,								-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		Tmp.ClaimantCustomerID,					-- SubscriberID
		Tmp.ClaimantCustomerID,					-- MemberID	
		C.ClaimID,								-- ClaimID
		C.ClaimPaymentID,					 	-- ClaimPaymentID
		C.BeginRowDate, 						-- BeginRowDate
		C.EndRowDate,						 	-- EndRowDate
		C.ClaimPaymentRecordCreateTimestamp,	-- ClaimPaymentRecordCreateTimestamp
		C.ServiceTypeCode, 						-- ServiceTypeCode
		C.PaymentTypeCode,						-- PaymentTypeCode
		C.PaymentScheduleUserID,			 	-- PaymentScheduleUserID
		C.ApproverUserID,					 	-- ApproverUserID
		C.CompanyFundCode,					 	-- CompanyFundCode
		C.CompanyFundBankID,				 	-- CompanyFundBankID
		C.CompanyFundBankSequenceID,		 	-- CompanyFundBankSequenceID
		C.ClaimPaymentTransmissionMethodCode,	-- ClaimPaymentTransmissionMethodCode
		C.DirectDepositCode,				 	-- DirectDepositCode
		C.ClaimPaymentAmount,				 	-- ClaimPaymentAmount
		C.PayeeCustomerID,					 	-- PayeeCustomerID
		C.PayeeInternalSequenceID,			 	-- PayeeInternalSequenceID
		C.RoutingMethodCode,				 	-- RoutingMethodCode
		C.ReissueCode,						 	-- ReissueCode
		C.PaymentPeriodBeginDate,			 	-- PaymentPeriodBeginDate
		C.PaymentPeriodEndDate,				 	-- PaymentPeriodEndDate
		C.ClaimPaymentDisplayID,			 	-- ClaimPaymentDisplayID
		C.PolicyFICAMatchIndicatorCode,		 	-- PolicyFICAMatchIndicatorCode
		C.AlternateFundingTypeCode,			 	-- AlternateFundingTypeCode
		C.CheckDate, 							-- CheckDate
		C.ExtractDate 							-- ExtractDate
	From basClaimPayment C
	Inner Join #t Tmp
		On	C.ClaimID = Tmp.ClaimID
		And C.ClaimPaymentID = Tmp.ClaimPaymentID
	Where C.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

/*************************************************************************
 Move BAS data Into the DataIOClaimantInfo table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOClaimantInfo table' 

	Insert Into	DataIOClaimantInfo (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		ClaimID,
		BeginRowDate,
		EndRowDate,
		UserCreateID,
		ClaimantCustomerID,
		ClaimantInsuredRelationshipTypeCode,
		DisabilityEventCode,
		OccupationRelatedCode,
		PrimaryDiagnosisCode,
		SecondaryDiagnosisCode,
		DisabilityBeginDate,
		ClaimResolutionExpectedDate,
		FirstTreatmentDate,
		FirstHospitalizationBeginDate,
		ActualMaternityDeliveryDate,
		DisabilityCertifyEndDate,
		BASOccupationCode,
		JobTitleText,
		WorkLevelCode,
		ParttimeRTWDate,
		LastWorkDate,
		FulltimeRTWDate,
		LossDate,
		EventCauseCode,
		CatastrophicEventCode,
		StudentIndicatorCode,
		HandicappedIndicatorCode,
		ExtractDate)
	Select Distinct
		@intJobID,								-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		Tmp.ClaimantCustomerID,					-- SubscriberID
		Tmp.ClaimantCustomerID,					-- MemberID
		C.ClaimID,							 	-- ClaimID
		C.BeginRowDate, 						-- BeginRowDate
		C.EndRowDate,							-- EndRowDate
		C.UserCreateID, 						-- UserCreateID
		C.ClaimantCustomerID,				 	-- ClaimantCustomerID
		C.ClaimantInsuredRelationshipTypeCode,	-- ClaimantInsuredRelationshipTypeCode
		C.DisabilityEventCode,				 	-- DisabilityEventCode
		C.OccupationRelatedCode,			 	-- OccupationRelatedCode
		C.PrimaryDiagnosisCode,				 	-- PrimaryDiagnosisCode
		C.SecondaryDiagnosisCode,			 	-- SecondaryDiagnosisCode
		C.DisabilityBeginDate,				 	-- DisabilityBeginDate
		C.ClaimResolutionExpectedDate,		 	-- ClaimResolutionExpectedDate
		C.FirstTreatmentDate,				 	-- FirstTreatmentDate
		C.FirstHospitalizationBeginDate,	 	-- FirstHospitalizationBeginDate
		C.ActualMaternityDeliveryDate,		 	-- ActualMaternityDeliveryDate
		C.DisabilityCertifyEndDate,			 	-- DisabilityCertifyEndDate
		C.BASOccupationCode,				 	-- BASOccupationCode
		C.JobTitleText,						 	-- JobTitleText
		C.WorkLevelCode,					 	-- WorkLevelCode
		C.ParttimeRTWDate,					 	-- ParttimeRTWDate
		C.LastWorkDate,						 	-- LastWorkDate
		C.FulltimeRTWDate,					 	-- FulltimeRTWDate
		C.LossDate,							 	-- LossDate
		C.EventCauseCode,					 	-- EventCauseCode
		C.CatastrophicEventCode,			 	-- CatastrophicEventCode
		C.StudentIndicatorCode,				 	-- StudentIndicatorCode
		C.HandicappedIndicatorCode,			 	-- HandicappedIndicatorCode
		C.ExtractDate 							-- ExtractDate
	From basClaimantInfo C
		Inner Join #t Tmp
			On C.ClaimID = Tmp.ClaimID
	Where C.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data Into the DataIOClaimPaymentDetail table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOClaimPaymentDetail table' 

	Insert Into	DataIOClaimPaymentDetail (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		ClaimID,
		ClaimPaymentID,
		BeginRowDate,
		EndRowDate,
		ComponentCode,
		BeginDate,
		SecondaryJurisdictionCode,
		SecondaryJurisdictionTypeCode,
		EndDate,
		ComponentAmount,
		AdviSetoPayServiceBenefitPercent,
		EOBTextID,
		ExtractDate)
	Select Distinct
		@intJobID,								-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		Tmp.ClaimantCustomerID,					-- SubscriberID
		Tmp.ClaimantCustomerID,					-- MemberID	
		C.ClaimID,							 	-- ClaimID
		C.ClaimPaymentID,					 	-- ClaimPaymentID
		C.BeginRowDate,						 	-- BeginRowDate
		C.EndRowDate,						 	-- EndRowDate
		C.ComponentCode,					 	-- ComponentCode
		C.BeginDate,						 	-- BeginDate
		C.SecondaryJurisdictionCode,		 	-- SecondaryJurisdictionCode
		C.SecondaryJurisdictionTypeCode,	 	-- SecondaryJurisdictionTypeCode
		C.EndDate,							 	-- EndDate
		C.ComponentAmount,					 	-- ComponentAmount
		C.AdviSetoPayServiceBenefitPercent, 	-- AdviSetoPayServiceBenefitPercent
		C.EOBTextID,						 	-- EOBTextID
		C.ExtractDate						 	-- ExtractDate
	From basClaimPaymentDetail C
	Inner Join #t Tmp
		On	C.ClaimID = Tmp.ClaimID
		And C.ClaimPaymentID = Tmp.ClaimPaymentID
	Where C.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data Into the DataIOClaimPaymentStatus table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOClaimPaymentStatus table'

	Insert Into	DataIOClaimPaymentStatus (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		ClaimID,
		ClaimPaymentID,
		PaymentStatusRecordCreateTimestamp,
		BeginRowDate,
		EndRowDate,
		UserCreateID,
		ClaimPaymentStatusCode,
		SourceModuleID,
		BatchCycleDate,
		ExtractDate)
	Select Distinct
		@intJobID,								-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		Tmp.ClaimantCustomerID,					-- SubscriberID
		Tmp.ClaimantCustomerID,					-- MemberID	
		C.ClaimID,							 	-- ClaimID
		C.ClaimPaymentID,					 	-- ClaimPaymentID
		C.PaymentStatusRecordCreateTimestamp,	-- PaymentStatusRecordCreateTimestamp
		C.BeginRowDate,						 	-- BeginRowDate
		C.EndRowDate,						 	-- EndRowDate
		C.UserCreateID,						 	-- UserCreateID
		C.ClaimPaymentStatusCode,			 	-- ClaimPaymentStatusCode
		C.SourceModuleID,					 	-- SourceModuleID
		C.BatchCycleDate,					 	-- BatchCycleDate
		C.ExtractDate						 	-- ExtractDate
	From basClaimPaymentStatus C
	Inner Join #t Tmp
		On	C.ClaimID = Tmp.ClaimID
		And C.ClaimPaymentID = Tmp.ClaimPaymentID
	Where C.mapJobID = @intJobID
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data Into the DataIOIndividualAgreement table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOIndividualAgreement table' 

	Insert Into	DataIOIndividualAgreement (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		ClaimID,
		BeginRowDate,
		EndRowDate,
		RowCreateDate,
		AdministrationAreaCode,
		UserCreateID,
		UserUpdateID,
		InvalidReasonCode,
		ClaimantCustomerID,
		IndividualCoverageSelectionDate,
		PolicyAutomatedSystemCode,
		CoverageAutomatedSystemCode,
		IndividualCoverageEffectiveDate,
		PolicyID,
		DivisionID,
		TemporaryInsuranceIndicatorCode,
		AntiSelectionIndicatorCode,
		IndividualCoverageTerminationDate,
		ReportLocationCustomerID,
		ReportLocationInternalSequenceID,
		ReportGroupID,
		PayGroupID,
		CCPBillControlIdentifier,
		CCPSectionNumberIdentifier,
		CCPIndividualAgreementIdentifier,
		CCPPortabilityIndicator,
		D_RNS,
		ExtractDate)
	Select Distinct
		@intJobID,								-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		I.ClaimantCustomerID,					-- SubscriberID
		I.ClaimantCustomerID,					-- MemberID	
		I.ClaimID, 								-- ClaimID
		I.BeginRowDate, 						-- BeginRowDate
		I.EndRowDate, 							-- EndRowDate
		I.RowCreateDate, 						-- RowCreateDate
		I.AdministrationAreaCode,			 	-- AdministrationAreaCode
		I.UserCreateID, 						-- UserCreateID
		I.UserUpdateID,							-- UserUpdateID
		I.InvalidReasonCode, 					-- InvalidReasonCode
		I.ClaimantCustomerID, 					-- ClaimantCustomerID
		I.IndividualCoverageSelectionDate,	 	-- IndividualCoverageSelectionDate
		I.PolicyAutomatedSystemCode, 			-- PolicyAutomatedSystemCode
		I.CoverageAutomatedSystemCode, 			-- CoverageAutomatedSystemCode
		I.IndividualCoverageEffectiveDate, 		-- IndividualCoverageEffectiveDate
		I.PolicyID,								-- PolicyID
		I.DivisionID, 							-- DivisionID
		I.TemporaryInsuranceIndicatorCode, 		-- TemporaryInsuranceIndicatorCode
		I.AntiSelectionIndicatorCode, 			-- AntiSelectionIndicatorCode
		I.IndividualCoverageTerminationDate,	-- IndividualCoverageTerminationDate
		I.ReportLocationCustomerID, 			-- ReportLocationCustomerID
		I.ReportLocationInternalSequenceID, 	-- ReportLocationInternalSequenceID
		I.ReportGroupID, 						-- ReportGroupID
		I.PayGroupID, 							-- PayGroupID
		I.CCPBillControlIdentifier, 			-- CCPBillControlIdentifier
		I.CCPSectionNumberIdentifier, 			-- CCPSectionNumberIdentifier
		I.CCPIndividualAgreementIdentifier, 	-- CCPIndividualAgreementIdentifier
		I.CCPPortabilityIndicator, 				-- CCPPortabilityIndicator
		I.D_RNS, 								-- D_RNS
		I.ExtractDate 							-- ExtractDate
	From basIndividualAgreement I
	Inner Join #t Tmp
		On	I.ClaimID = Tmp.ClaimID
		And I.ClaimantCustomerID = Tmp.ClaimantCustomerID
	Where I.mapJobId = @intJobID
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data Into the DataIOInsuredClaimInfo table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOInsuredClaimInfo table'

	Insert Into	DataIOInsuredClaimInfo (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		ClaimID,
		BeginRowDate,
		EndRowDate,
		EmployeeCustomerID,
		EmployeeHireDate,
		RetireeIndicatorCode,
		EmployeeID,
		RowCreateDate,
		UserCreateID,
		UserUpdateID,
		ExtractDate)
	Select Distinct
		@intJobID,								-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		Tmp.ClaimantCustomerID,					-- SubscriberID
		Tmp.ClaimantCustomerID,					-- MemberID	
		I.ClaimID, 								-- ClaimID
		I.BeginRowDate, 						-- BeginRowDate
		I.EndRowDate, 							-- EndRowDate
		I.EmployeeCustomerID, 					-- EmployeeCustomerID
		I.EmployeeHireDate, 					-- EmployeeHireDate
		I.RetireeIndicatorCode, 				-- RetireeIndicatorCode
		I.EmployeeID, 							-- EmployeeID
		I.RowCreateDate, 						-- RowCreateDate
		I.UserCreateID,							-- UserCreateID
		I.UserUpdateID, 						-- UserUpdateID
		I.ExtractDate						 	-- ExtractDate
	From basInsuredClaimInfo I
	Inner Join #t Tmp
		On I.ClaimID = Tmp.ClaimID		
	Where I.mapJobId = @intJobID	

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data Into the DataIOSTDClaimCoverage table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOSTDClaimCoverage table'

	Insert Into	DataIOSTDClaimCoverage (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID ,
		ClaimID,
		BeginRowDate,
		EndRowDate,
		RowCreateDate,
		UserCreateID,
		UserUpdateID,
		InvalidReasonCode,
		ClaimantCustomerID,
		PlanEarningsAmount,
		EarningsFrequencyModeCode,
		EmployeeAlterTaxContributionPercent,
		EmployeeAlterTaxOverrideCode,
		PlanEliminationQuantity,
		PlanEliminationModeCode,
		PlanEliminationPeriodEndDate,
		DurationBasisCode,
		PlanMaximumDurationQuantity,
		PlanMaximumDurationModeCode,
		PlanMaximumDurationDate,
		PlanBasicBenefitAmount,
		PlanMinimumBenefitAmount,
		UserEliminationDayQuantity,
		UserEliminationPeriodEndDate,
		UserMaximumDurationQuantity,
		UserMaximumDurationModeCode,
		UserMaximumDurationDayQuantity,
		UserMaximumDurationDate,
		CGFSBenefitPercent,
		WorkWeekQuantity,
		MonthlyBasisCode,
		ClaimPayFrequencyCode,
		ExtractDate)
	Select Distinct
		@intJobID,								-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		Tmp.ClaimantCustomerID,					-- SubscriberID
		Tmp.ClaimantCustomerID,					-- MemberID	
		C.ClaimID, 	-- ClaimID
		C.BeginRowDate, 	-- BeginRowDate
		C.EndRowDate, 	-- EndRowDate
		C.RowCreateDate, 	-- RowCreateDate
		C.UserCreateID, 	-- UserCreateID
		C.UserUpdateID,		-- UserUpdateID
		C.InvalidReasonCode, 	-- InvalidReasonCode
		C.ClaimantCustomerID, 	-- ClaimantCustomerID
		C.PlanEarningsAmount, 	-- PlanEarningsAmount
		C.EarningsFrequencyModeCode, 	-- EarningsFrequencyModeCode
		C.EmployeeAlterTaxContributionPercent,	-- EmployeeAlterTaxContributionPercent
		C.EmployeeAlterTaxOverrideCode, 	-- EmployeeAlterTaxOverrideCode
		C.PlanEliminationQuantity, 	-- PlanEliminationQuantity
		C.PlanEliminationModeCode, 	-- PlanEliminationModeCode
		C.PlanEliminationPeriodEndDate, 	-- PlanEliminationPeriodEndDate
		C.DurationBasisCode, 	-- DurationBasisCode
		C.PlanMaximumDurationQuantity, 	-- PlanMaximumDurationQuantity
		C.PlanMaximumDurationModeCode, 	-- PlanMaximumDurationModeCode
		C.PlanMaximumDurationDate, 	-- PlanMaximumDurationDate
		C.PlanBasicBenefitAmount, 	-- PlanBasicBenefitAmount
		C.PlanMinimumBenefitAmount, 	-- PlanMinimumBenefitAmount
		C.UserEliminationDayQuantity,	-- UserEliminationDayQuantity
		C.UserEliminationPeriodEndDate, 	-- UserEliminationPeriodEndDate
		C.UserMaximumDurationQuantity, 	-- UserMaximumDurationQuantity
		C.UserMaximumDurationModeCode, 	-- UserMaximumDurationModeCode
		C.UserMaximumDurationDayQuantity, 	-- UserMaximumDurationDayQuantity
		C.UserMaximumDurationDate,	-- UserMaximumDurationDate
		C.CGFSBenefitPercent, 	-- CGFSBenefitPercent
		C.WorkWeekQuantity, 	-- WorkWeekQuantity
		C.MonthlyBasisCode, 	-- MonthlyBasisCode
		C.ClaimPayFrequencyCode, 	-- ClaimPayFrequencyCode
		C.ExtractDate 	-- ExtractDate
	From basSTDClaimCoverage C
	Inner Join #t Tmp
		On	C.ClaimID = Tmp.ClaimID
		And C.ClaimantCustomerID = Tmp.ClaimantCustomerID
	Where C.mapJobId = @intJobID		

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data Into the DataIOLTDClaimCoverage table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOLTDClaimCoverage table'

	Insert Into	DataIOLTDClaimCoverage (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		ClaimID,
		BeginRowDate,
		EndRowDate,
		RowCreateDate,
		UserCreateID,
		UserUpdateID,
		InvalidReasonCode,
		ClaimantCustomerID,
		PlanEarningsAmount,
		EarningsFrequencyModeCode,
		RetirementPriorYearContributionAmount,
		EmployeeAlterTaxContributionPercent,
		EmployeeAlterTaxOverrideCode,
		PlanEliminationQuantity,
		PlanEliminationModeCode,
		PlanEliminationPeriodEndDate,
		PlanDefinitionDisabilityTransitionDate,
		PlanMaximumDurationQuantity,
		PlanMaximumDurationModeCode,
		PlanMaximumDurationDate,
		DurationBasisCode,
		MonthEndAdjustmentCode,
		InterimPlanDurationDate,
		PlanBasicBenefitAmount,
		PlanMinimumBenefitAmount,
		PlanPensionBenefitAmount,
		RiderTypeCode,
		UserMaximumDurationModeCode,
		UserEliminationDayQuantity,
		UserEliminationPeriodEndDate,
		UserDefinitionDisabilityTransitionDate,
		UserMaximumDurationQuantity,
		UserMaximumDurationDayQuantity,
		UserMaximumDurationDate,
		CGFSBenefitPercent,
		WorkWeekQuantity,
		MonthlyBasisCode,
		ClaimPayFrequencyCode,
		PlanDurationRemainderQuantity,
		PlanDurationRemainderModeCode,
		ExtractDate)
	Select Distinct
		@intJobID,								-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		C.ClaimantCustomerID,					-- SubscriberID
		C.ClaimantCustomerID,					-- MemberID	
		C.ClaimID, 	-- ClaimID
		C.BeginRowDate, 	-- BeginRowDate
		C.EndRowDate, 	-- EndRowDate
		C.RowCreateDate, 	-- RowCreateDate
		C.UserCreateID, 	-- UserCreateID
		C.UserUpdateID, 	-- UserUpdateID
		C.InvalidReasonCode, 	-- InvalidReasonCode
		C.ClaimantCustomerID, 	-- ClaimantCustomerID
		C.PlanEarningsAmount, 	-- PlanEarningsAmount
		C.EarningsFrequencyModeCode, 	-- EarningsFrequencyModeCode
		C.RetirementPriorYearContributionAmount,-- RetirementPriorYearContributionAmount
		C.EmployeeAlterTaxContributionPercent,	-- EmployeeAlterTaxContributionPercent
		C.EmployeeAlterTaxOverrideCode, 	-- EmployeeAlterTaxOverrideCode
		C.PlanEliminationQuantity, 	-- PlanEliminationQuantity
		C.PlanEliminationModeCode, 	-- PlanEliminationModeCode
		C.PlanEliminationPeriodEndDate, 	-- PlanEliminationPeriodEndDate
		C.PlanDefinitionDisabilityTransitionDate,-- PlanDefinitionDisabilityTransitionDate
		C.PlanMaximumDurationQuantity, 	-- PlanMaximumDurationQuantity
		C.PlanMaximumDurationModeCode, 	-- PlanMaximumDurationModeCode
		C.PlanMaximumDurationDate, 	-- PlanMaximumDurationDate
		C.DurationBasisCode, 	-- DurationBasisCode
		C.MonthEndAdjustmentCode, 	-- MonthEndAdjustmentCode
		C.InterimPlanDurationDate, 	-- InterimPlanDurationDate
		C.PlanBasicBenefitAmount, 	-- PlanBasicBenefitAmount
		C.PlanMinimumBenefitAmount, 	-- PlanMinimumBenefitAmount
		C.PlanPensionBenefitAmount, 	-- PlanPensionBenefitAmount
		C.RiderTypeCode, 	-- RiderTypeCode
		C.UserMaximumDurationModeCode, 	-- UserMaximumDurationModeCode
		C.UserEliminationDayQuantity, 	-- UserEliminationDayQuantity
		C.UserEliminationPeriodEndDate, 	-- UserEliminationPeriodEndDate
		C.UserDefinitionDisabilityTransitionDate,-- UserDefinitionDisabilityTransitionDate
		C.UserMaximumDurationQuantity, 	-- UserMaximumDurationQuantity
		C.UserMaximumDurationDayQuantity, 	-- UserMaximumDurationDayQuantity
		C.UserMaximumDurationDate, 	-- UserMaximumDurationDate
		C.CGFSBenefitPercent, 	-- CGFSBenefitPercent
		C.WorkWeekQuantity, 	-- WorkWeekQuantity
		C.MonthlyBasisCode, 	-- MonthlyBasisCode
		C.ClaimPayFrequencyCode, 	-- ClaimPayFrequencyCode
		C.PlanDurationRemainderQuantity, 	-- PlanDurationRemainderQuantity
		C.PlanDurationRemainderModeCode, 	-- PlanDurationRemainderModeCode
		C.ExtractDate 	-- ExtractDate
	From basLTDClaimCoverage C
		Inner Join #t Tmp
			On C.ClaimID = Tmp.ClaimID
			And C.ClaimantCustomerID = Tmp.ClaimantCustomerID
	Where C.mapJobId = @intJobID		

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data Into the DataIOClaimStatus table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOClaimStatus table'

	Insert Into	DataIOClaimStatus (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		ClaimID,
		BeginRowDate,
		EndRowDate,
		RowCreateDate,
		UserCreateID,
		UserUpdateID,
		UserGroupID,
		ClaimStatusEventCode,
		ClaimStatusTypeCode,
		ClaimStatusReasonCode,
		ClaimStatusEffectiveDate,
		ExtractDate)
	Select Distinct
		@intJobID,						-- mapJobID
		@intJobRunLogID,						-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		Tmp.ClaimantCustomerID,					-- SubscriberID
		Tmp.ClaimantCustomerID,					-- MemberID	
		C.ClaimID, 	-- ClaimID
		C.BeginRowDate, 	-- BeginRowDate
		C.EndRowDate, 	-- EndRowDate
		C.RowCreateDate, 	-- RowCreateDate
		C.UserCreateID, 	-- UserCreateID
		C.UserUpdateID, 	-- UserUpdateID
		C.UserGroupID, 	-- UserGroupID
		C.ClaimStatusEventCode, 	-- ClaimStatusEventCode
		C.ClaimStatusTypeCode, 	-- ClaimStatusTypeCode
		C.ClaimStatusReasonCode, 	-- ClaimStatusReasonCode
		C.ClaimStatusEffectiveDate, 	-- ClaimStatusEffectiveDate
		C.ExtractDate 	-- ExtractDate
	From basClaimStatus C
	Inner Join #t Tmp
		On C.ClaimID = Tmp.ClaimID
	Where C.mapJobId = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Drop Table #t

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data Into the DataIOPolicyDivisiOn table
*************************************************************************/ 

	Set @varLogMsg = 'Move BAS data Into the DataIOPolicyDivisiOn table'

	Insert Into DataIOPolicyDivision (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		PolicyDivisionKey,
		PolicyID,
		DivisionID,
		BeginRowDate,
		EndRowDate,
		DivisionEffectiveDate,
		DivisionTerminationDate,
		DivisionTerminationReportedDate,
		DivisionTerminationReasonCode,
		CompanyBlockCode,
		ServiceOfficeCode,
		SICCode,
		StatisticalLocationJurisdictionCode,
		UnumCompanyCode,
		FirstDivisionName,
		SecondDivisionName,
		DivisionName,
		DivisionBillingCityName,
		DivisionBillingJurisdictionCode,
		DivisionBillingCountryName,
		DivisionBillingPostalCode,
		DivisionTypeCode,
		DivisionBillingAdministrationCode,
		InternetBillingIdentifier,
		CollectionsCode,
		SentToCollectionsDate,
		BillsPerYear,
		PayrollBasisCode,
		DividendOptionCode,
		UnumBuyoutCode,
		IndividualDisabilityLTDPackageCode,
		IndividualDisabilityLTDSalesCode,
		ServiceUnitCode,
		CustomerServiceRequestorCode,
		ClaimOfficeCode,
		FirstInsuranceSubtypeCode,
		SecondInsuranceSubtypeCode,
		CountrySegmentCode,
		BlueCollarPercent,
		GracePeriodQuantity,
		DivisionRowSourceName,
		AuditKey)
	Select Distinct
		@intJobID,						-- mapJobID
		@intJobRunLogID,					-- mapJobRunLogID
		@intDirectionFlag,						-- mapDirectionFlag
		@intSystemID,							-- mapSystemID
		@intClientID,							-- mapClientID
		Null,									-- mapRecordType
		Null,									-- mapActionCode
		Null,									-- mapErrorCode
		Null,									-- ClientGroupID
		Null,									-- ClientKey
		P.PolicyDivisionKey,					-- PolicyDivisionKey
		P.PolicyID,								-- PolicyID
		P.DivisionID,							-- DivisionID
		P.BeginRowDate,							-- BeginRowDate
		P.EndRowDate,							-- EndRowDate
		P.DivisionEffectiveDate,				-- DivisionEffectiveDate
		P.DivisionTerminationDate,				-- DivisionTerminationDate
		P.DivisionTerminationReportedDate,		-- DivisionTerminationReportedDate
		P.DivisionTerminationReasonCode,		-- DivisionTerminationReasonCode
		P.CompanyBlockCode,						-- CompanyBlockCode
		P.ServiceOfficeCode,					-- ServiceOfficeCode
		P.SICCode,								-- SICCode
		P.StatisticalLocationJurisdictionCode,	-- StatisticalLocationJurisdictionCode
		P.UnumCompanyCode,						-- UnumCompanyCode
		P.FirstDivisionName,					-- FirstDivisionName
		P.SecondDivisionName,					-- SecondDivisionName
		P.DivisionName,							-- DivisionName
		P.DivisionBillingCityName,				-- DivisionBillingCityName
		P.DivisionBillingJurisdictionCode,		-- DivisionBillingJurisdictionCode
		P.DivisionBillingCountryName,			-- DivisionBillingCountryName
		P.DivisionBillingPostalCode,			-- DivisionBillingPostalCode
		P.DivisionTypeCode,						-- DivisionTypeCode
		P.DivisionBillingAdministrationCode,	-- DivisionBillingAdministrationCode
		P.InternetBillingIdentifier,			-- InternetBillingIdentifier
		P.CollectionsCode,						-- CollectionsCode
		P.SentToCollectionsDate,				-- SentToCollectionsDate
		P.BillsPerYear,							-- BillsPerYear
		P.PayrollBasisCode,						-- PayrollBasisCode
		P.DividendOptionCode,					-- DividendOptionCode
		P.UnumBuyoutCode,						-- UnumBuyoutCode
		P.IndividualDisabilityLTDPackageCode,	-- IndividualDisabilityLTDPackageCode
		P.IndividualDisabilityLTDSalesCode,		-- IndividualDisabilityLTDSalesCode
		P.ServiceUnitCode,						-- ServiceUnitCode
		P.CustomerServiceRequestorCode,			-- CustomerServiceRequestorCode
		P.ClaimOfficeCode,						-- ClaimOfficeCode
		P.FirstInsuranceSubtypeCode,			-- FirstInsuranceSubtypeCode
		P.SecondInsuranceSubtypeCode,			-- SecondInsuranceSubtypeCode
		P.CountrySegmentCode,					-- CountrySegmentCode
		P.BlueCollarPercent,					-- BlueCollarPercent
		P.GracePeriodQuantity,					-- GracePeriodQuantity
		P.DivisionRowSourceName,				-- DivisionRowSourceName
		P.AuditKey								-- AuditKey
	From edmPolicyDivisiOn P
	Inner Join DataIOIndividualAgreement IA
		On	P.PolicyID = IA.PolicyID
		And P.DivisionID = IA.DivisionID
		And P.mapJobID = IA.mapJobID
	Where P.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

End Try

Begin Catch
	 --Get the SP Name
	 Select @varSPName = object_name(@@PROCID)
	 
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
 
Exec DBA.StageToDbo 
Go
