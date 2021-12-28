Create Procedure stage.sp_TrackChanges_JBSPilgrims_ATP_Payroll
	(
		@intClientID int,
		@intJobID int,
		@intJobRunLogID int,
		@intTestMode int,
		@intAuditMode int,
		@intTrackChanges int
	)

As Begin

/******************************************************************
Purpose : This Proc will perform post-track change logic for the
7/11 P01

Inputs : ClientID
JobID
LoadLogID
TestMode
AuditMode
Print SQL Only

Returns : None

Authors : Sean Macklin 08-Jan-2014

History: QC# 186494 - Initial

Notes:

Example: EXEC dbo.[sp_TrackChanges_JBSPilgrims_ATP_Payroll] @intClientID=20001,
@intJobID=3213,
@intJobRunLogID =-1,
@intTestMode=0,
@intAuditMode=0,
@intTrackChanges=1

*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(2000)
	Declare @varSPName varchar(100)
	Declare @varLogMsg varchar(255)
	Declare @vcRegValue varchar(255)

	Declare @intLastJobRunLogID int

	Set @varSPName = 'sp_TrackChanges_JBSPilgrims_ATP_Payroll'

	If (@intTrackChanges = 1)
	Begin

		/*************************************************************************
		Clear Action Code for Closed records sent as N
		*************************************************************************/
		Set @varLogMsg = 'Clear Action Code for Closed records sent as N'

		Update D
			Set mapActionCode = Null
		From DataIOGenericBas D
		Where	D.mapJobID = @intJobID
			And mapRecordType = 'D'
			And mapErrorCode IS NULL
			And mapRecordType = 'D'
			And Field7 = 'Closed'
			And mapActionCode = 'N'

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

		/*************************************************************************
		Set New or Change Identifier
		*************************************************************************/
		Set @varLogMsg = 'Set New or Change Identifier'

		Update D
			Set Field21 = mapActionCode
		From DataIOGenericBas D
		Where	D.mapJobID = @intJobID
			And mapRecordType = 'D'
			And mapActionCode In ('N','C')

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

		If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

	End

	Return

	ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



		-- Store the Error Message in the var
		Select @varMessage =
		Case @intError
			When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
			Else 'General Error at ' + Cast(@intError as varchar)
		End

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0


		RaisError(@varMessage, 16, 1)

		Return

End

go
dba.stagetodbo
go
