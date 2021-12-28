Create Procedure stage.sp_TCS_JobLogic_Costco_LeaveType_Load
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
	Purpose : This Proc will update the BillingPropertyIdentifier field in the mapRecord8 archve data.

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Sean Macklin	26-Nov-2018

	History :

	Notes : 

	*******************************************************************/
	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dw8LoadJob Int

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	Set @intClientID = 20035
	Set @intJobID = 6111
	Set @intJobRunLogID = -1
	Set @intTestMode = 1
	Set @intAuditMode = 0
	Set @intTrackChanges = 0
	*/

	Begin Try

		Set @varStoredProc = OBJECT_NAME(@@PROCID)

		/****************************************************************** 
		 Get dw8LoadJob
		*******************************************************************/ 
		Set @varLogMsg = 'Get dw8LoadJob'

		Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'dw8LoadJob', @vcRegValue Output 

		Set @dw8LoadJob = IsNull (@vcRegValue,5644)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@dw8LoadJob As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

		/****************************************************************** 
		 Update Archive Billing Property Identifier
		*******************************************************************/ 
		Set @varLogMsg = 'Get dw8LoadJob'

		Update R8
			Set R8.BillingPropertyIdentifier = D.Field18
		From dwMapRecord8ArchiveHistory R8
		Inner Join DataInGeneric D
			On	D.mapJobsId = @intJobID
			And D.Field2 = R8.EmployeeIdentifier
		Where	R8.mapJobId = @dw8LoadJob
			And R8.mapArchiveIsCurrent = 1
			And IsNull (D.Field18,'') <> IsNull (R8.BillingPropertyIdentifier,'')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		*******************************************************************/
	End Try

	Begin Catch
		Select @varStoredProc = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() As varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() As varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varStoredProc + ' :: ' + IsNull(@varMessage,'')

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
