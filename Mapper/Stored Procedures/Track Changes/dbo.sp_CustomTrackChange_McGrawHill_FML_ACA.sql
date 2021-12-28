create procedure stage.sp_CustomTrackChange_McGrawHill_FML_ACA
	(
		@intClientID as int,
		@intJobID as int,
		@intJobRunLogID as int,
		@intTestMode as int,
		@intAuditMode as int,
		@intTrackChanges as int
	)

As Begin

	/******************************************************************
	Purpose : Custom Track Changing Logic

	Returns : None

	Authors : Larry Huse 9/11/17 QC#207635

	Notes:

	*******************************************************************/


	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)

	Declare @runDate DATETIME
	Declare @varSPName varchar(200)
	Declare @varMessage varchar(200)
	Declare @iRowCount INT
	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intClientID = 20038
	Set @intJobID = 5120
	Set @intJobRunLogID = -1
	Set @intTestMode = 0
	Set @intAuditMode = 0
	Set @intTrackChanges = 1
	*/


	Begin Try

		Set @varStoredProc = object_name(@@procid)

		/******************************************************************
		Set Run Date
		*******************************************************************/	
		Set @varLogMsg = 'Set Run Date'

		Exec sp_mapGetDBRegValue	@intClientID,
									@intJobID,
									'JobRunDate',
									@vcRegValue Output

		If (@vcRegValue is Null or IsDate(@vcRegValue) = 0)
		Begin
				Set @runDate = GetDate()
		End
		Else
		Begin
			Set @runDate = Convert (datetime, @vcRegValue)
		End

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @runDate, 120)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		Set @varLogMsg = 'Set Field6 = D where a terminated record is added back.'


		update DataIOGenericFMLA
			set Field6 = 'D'
		Where	mapJobID = @intJobID
			and mapErrorCode is Null
			and mapActionCode = 'T'

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


		/******************************************************************
		Set mapErrorCode = 99 for future leave period start dates
		*******************************************************************/	
		If (@intTrackChanges=1)
		Begin
			Set @varLogMsg = 'Set mapErrorCode = 99 for future leave period start dates'

			Update DataIOGenericFMLA
				Set mapErrorCode = '99'
			Where	mapJobID = @intJobID
				and Convert(DateTime,Field13) > @runDate
				and mapErrorCode is Null

			Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		End

	End Try

	Begin Catch

		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + IsNull (@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor *************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0


		RaisError(@varMessage, 16, 1)

	End Catch
End

go
dba.stagetodbo
go
