CREATE PROCEDURE stage.sp_CustomTrackChange_S01_iMax_to_ESO (
	@intClientID as int,
	@intJobID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This proc will map extracted data for iMax ESO Files

	Inputs : ClientID
	JobID
	LoadLogID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Sean Macklin 16-Jan-2018

	History :

	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(200)
	Declare @varLogMsg varchar(200)

	Set NoCount On

	Begin Try
		Set @varSPName = OBJECT_NAME(@@PROCID)

		/*******************************************************************************************
		Mark Changed LTD or STD UWT records
		*******************************************************************************************/
		Set @varLogMsg = 'Mark Changed LTD or STD UWT records'

		Update D
			Set mapActionCode = 'C',
				mapErrorCode = Null
		From DataIOGenericESO D
		Inner Join ArchiveDataIOGenericESO A
			On	A.mapJobId = D.mapJobId
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
			And (   (A.Field44 <> D.Field44 And A.Field44 <> 'N/A')
				 or (A.Field45 <> D.Field45 And A.Field45 <> 'N/A'))
		Where	D.mapJobID = @intJobID
			And	D.mapActionCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		Select @varSPName = OBJECT_NAME(@@PROCID)
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error And Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0,0
		RaisError(@varMessage, 16, 1)
	End Catch
End
GO


Exec dba.StageToDBO
Go