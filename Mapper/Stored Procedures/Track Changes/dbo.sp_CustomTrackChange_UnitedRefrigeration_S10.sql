create procedure stage.sp_CustomTrackChange_UnitedRefrigeration_S10 (
	@intClientID		int,
	@intJobID			int,
	@intJobRunLogID		int,
	@intTestMode		int,
	@intAuditMode		int,
	@intTrackChanges	int)


As

--EXEC DBA.STAGETODBO

/******************************************************************
Purpose :

Returns : None

Authors : Sean Macklin		18-Dec-2013

Notes:

*******************************************************************/
Begin

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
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

	SET @intClientID = 7041
	SET @intJobID = 3247
	SET @intJobRunLogID = -1
	SET @intTestMode = 0
	SET @intAuditMode = 0
	SET @intTrackChanges = 1
	*/

	Begin Try
		Set @varStoredProc = 'sp_CustomTrackChange_UnitedRefrigeration_S10'

		If (@intTrackChanges=1)
		Begin
			/*************************************************************************
			Error Out members with no event
			*************************************************************************/

			Update DataIOESO
				Set mapErrorCode= 99
			Where	mapJobID=@intJobID
				And	[Event] Is Null

		End

	End Try

	Begin Catch

		--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor *************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0


		RaisError (@varMessage, 16, 1)

	End Catch
End

go
dba.stagetodbo
go
