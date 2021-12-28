create procedure stage.sp_CustomTrackChange_WayneMemorial_FSA (
	@intClientID as int,
	@intJobID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose :
This Proc will update the Employee and Benefit Status Codes/Dates for Wayne Memorial TASC Flex FSA-DCFSA [5434]

Returns : None
Authors : Sean Macklin 10-Nov-2017
History:
Notes:
*******************************************************************/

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

	SET @intClientID = 7037
	SET @intJobID = 2532
	SET @intJobRunLogID = -1
	SET @intTestMode = 0
	SET @intAuditMode = 0
	SET @intTrackChanges = 1
	*/

	Begin Try
		Set @varSPName = OBJECT_NAME(@@PROCID)

		If (@intTrackChanges=1)
		Begin
			/**************************************************
			Update Action Code
			******************************************************/
			Set @varLogMsg = 'Update Action Code'

			Update Gen
				Set Field5 = Gen.mapActionCode
			From DataIOGenericBSWIFT Gen
			Where
					Gen.mapJobID = @intJobID
				And Gen.mapActionCode Is Not Null
				And Gen.Field5 Is Null

			Set @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@@ROWCOUNT AS VARCHAR) + ')'
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
			/**************************************************
			Update Term Action Code
			******************************************************/
			Set @varLogMsg = 'Update Term Action Code'

			Update Gen
				Set mapActionCode = Gen.Field5
			From DataIOGenericBSWIFT Gen
			Left Join ArchiveDataIOGenericBSWIFT Arc
				On	Gen.mapJobID=Arc.mapJobID
				And	Gen.KeyField1=Arc.KeyField1
				And	Gen.KeyField2=Arc.KeyField2
				And	Gen.KeyField3=Arc.KeyField3
			Where
					Gen.mapJobID = @intJobID
				And Gen.mapActionCode Is Null
				And Gen.Field5 = 'T'
				And Arc.Field5 <> 'T'

			Set @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@@ROWCOUNT AS VARCHAR) + ')'
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		End

	End Try

	Begin Catch
		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
		RaisError (@varMessage, 16, 1)
	End Catch

End

go
dba.stagetodbo
go
