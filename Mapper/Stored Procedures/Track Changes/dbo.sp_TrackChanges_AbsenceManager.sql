Create Procedure stage.sp_TrackChanges_AbsenceManager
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


Inputs : ClientID
JobID
LoadLogID
TestMode
AuditMode
Print SQL Only

Returns : None

Authors : Larry Huse 10/2/19

History: 

Notes:


*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(2000)
	Declare @varSPName varchar(100)
	Declare @varLogMsg varchar(255)
	Declare @vcRegValue varchar(255)

	Set @varSPName = object_name(@@procid) 



	If (@intTrackChanges = 1)
	Begin

		/*************************************************************************
		Set mapActionCode = N where archive has a mapActionCode of T and current mapActionCode is null.
		*************************************************************************/
		Set @varLogMsg = 'Set mapActionCode = N where archive has a mapActionCode of T and current mapActionCode is null.'

		Update D
			Set mapActionCode = 'N'
		From DataIOGeneric D
		Where	D.mapJobID = @intJobID
			And d.mapErrorCode IS NULL
			And d.mapActionCode IS NULL
			and exists (select *
							from archivedataiogeneric a
							where d.mapjobid = a.mapjobid
								and d.keyfield1 = a.keyfield1
								and d.keyfield2 = a.keyfield2
								and d.keyfield3 = a.keyfield3
								and d.maprecordtype = a.maprecordtype
								and a.mapActionCode = 'T')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         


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
