create procedure stage.sp_DataIO_Insert_Deleted_Intermittent_Absences (
	@intClientID int,
	@intJobID int,
	@ZeroMissingRows int)

As Begin

/******************************************************************
Purpose : This Proc will Insert Deleted Intermittent Absences back into the FMLEventLeavePeriodIntermittentAbsence table.

Table(s): 	FMLEventLeavePeriodIntermittentAbsenc

Inputs :	mapClientID
			mapJobID

Returns :	None

Authors :	Sean Macklin	20-Aug-2020

History:

Notes:

*******************************************************************/

Declare @intJobRunLogID int
Declare @intError int
Declare @varSPName varchar(100)
Declare @varLogMsg varchar(255)

Declare @vcRegValue varchar(255)

Declare @PriorDate Date 
Declare @RunDate Date = '2020-08-17'

Set @varSPName = OBJECT_NAME(@@PROCID)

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
		Set @RunDate =GetDate()
	End
	Else
	Begin
		Set @RunDate = Cast (@vcRegValue As Date)
	End

	Set @vcRegValue = NULL
	
	Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @RunDate,106)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************
	Get Prior Run Date
	*******************************************************************/
	Set @varLogMsg = 'Get Prior Run Date'

	Select @PriorDate = Max (mapLoadDate)
	From FMLEventLeavePeriodIntermittentAbsence 
	Where	mapjobid = 7346
		And Cast (mapLoadDate As Date) < @RunDate
	
	Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @PriorDate,106)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/*************************************************************************
	 Get Current Intermittent Absences
	*************************************************************************/
	Set @varLogMsg = 'Get Current Intermittent Absences'

	Select 
		IA.*,
		1 As CurrentRow
	Into #TmpIntermittent
	From FMLEventLeavePeriodIntermittentAbsence IA
	Where IA.mapjobid = 7346
	And Cast (IA.mapLoadDate As Date) = @RunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
	 Get Missing Prior Intermittent Absences
	*************************************************************************/
	Set @varLogMsg = 'Get Missing Prior Intermittent Absences'

	Insert Into #TmpIntermittent (
		mapJobID,
		mapFileLoadLogID,
		mapLoadDate,
		IntermittentAbsenceID,
		FMLEvent_EventID,
		FMLEventLeavePeriod_PeriodID,
		BeginDate,
		EndDate,
		ReportDate,
		HoursAbsentQuantity,
		CreateDate,
		UpdateDate,
		mapJobRunDate,
		EmployerPartyID,
		CurrentRow)
	Select 
		IA.mapJobID,
		IA.mapFileLoadLogID,
		Cast (@RunDate As DateTime),
		IA.IntermittentAbsenceID,
		IA.FMLEvent_EventID,
		IA.FMLEventLeavePeriod_PeriodID,
		IA.BeginDate,
		IA.EndDate,
		IA.ReportDate,
		0,
		IA.CreateDate,
		IA.UpdateDate,
		Cast (@RunDate As DateTime),
		IA.EmployerPartyID,
		0
	From FMLEventLeavePeriodIntermittentAbsence IA
	Left Join FMLEventLeavePeriodIntermittentAbsence IA2
		On	IA2.mapJobId = IA.mapJobID
		And Cast (IA2.mapLoadDate As Date) = @RunDate
		And	IA2.FMLEvent_EventID = IA.FMLEvent_EventID
		And	IA2.FMLEventLeavePeriod_PeriodID = IA.FMLEventLeavePeriod_PeriodID
		And IA2.BeginDate = IA.BeginDate
	Where	IA.mapjobid = 7346
		And Cast (IA.mapLoadDate As Date) = @PriorDate
		And IA2.FMLEVent_EventId Is Null

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
	 Recalculate IntermittentAbsenceID
	*************************************************************************/
	Set @varLogMsg = 'Recalculate IntermittentAbsenceID'

	Select
		mapJobID,
		mapFileLoadLogID,
		mapLoadDate,
		Row_Number() Over (Partition By FMLEvent_EventID, FMLEventLeavePeriod_PeriodID Order By CreateDate, BeginDate, EndDate) As IntermittentAbsenceID,
		FMLEvent_EventID,
		FMLEventLeavePeriod_PeriodID,
		BeginDate,
		EndDate,
		ReportDate,
		HoursAbsentQuantity,
		CreateDate,
		UpdateDate,
		mapJobRunDate,
		EmployerPartyID,
		CurrentRow
	Into #TmpIntermittentHours
	From #TmpIntermittent

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
	 Delete old rows from Current if @ZeroMissingRows = 0
	*************************************************************************/
	If @ZeroMissingRows = 0
	Begin

		Set @varLogMsg = 'Move FML data into the DataIOFMLEvent table'

		Delete #TmpIntermittentHours
		Where CurrentRow = 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	End

	/*************************************************************************
	 Delete Current FMLEventLeavePeriodIntermittentAbsence rows
	*************************************************************************/
	Set @varLogMsg = 'Delete Current FMLEventLeavePeriodIntermittentAbsence rows'

	Delete 
	From FMLEventLeavePeriodIntermittentAbsence
	Where	mapjobid = 7346
		And Cast (mapLoadDate As Date) = @RunDate

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

	/*************************************************************************
	 Write New rows to FMLEventLeavePeriodIntermittentAbsence
	*************************************************************************/
	Set @varLogMsg = 'Move FML data into the DataIOFMLEvent table'

	Insert Into FMLEventLeavePeriodIntermittentAbsence (
		mapJobID,
		mapFileLoadLogID,
		mapLoadDate,
		IntermittentAbsenceID,
		FMLEvent_EventID,
		FMLEventLeavePeriod_PeriodID,
		BeginDate,
		EndDate,
		ReportDate,
		HoursAbsentQuantity,
		CreateDate,
		UpdateDate,
		mapJobRunDate,
		EmployerPartyID)
	Select
		mapJobID,
		mapFileLoadLogID,
		mapLoadDate,
		IntermittentAbsenceID,
		FMLEvent_EventID,
		FMLEventLeavePeriod_PeriodID,
		BeginDate,
		EndDate,
		ReportDate,
		HoursAbsentQuantity,
		CreateDate,
		UpdateDate,
		mapJobRunDate,
		EmployerPartyID
	From #TmpIntermittentHours

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

End Try

Begin Catch
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varLogMsg = @varSPName + ' :: ' + ISNULL(@varLogMsg,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0,0

	RaisError(@varLogMsg, 16, 1)

End Catch

End

go
dba.stagetodbo
go
