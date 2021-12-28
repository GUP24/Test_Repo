Create Procedure stage.sp_CustomTrackChange_Norton_FML_New_Leaves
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

	Authors : Larry Huse 10/9/17 - QC #207667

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
		Set mapErrorCode = 85 for duplicate records where Field5 != 'PROTECTED'
		*******************************************************************/	

		Set @varLogMsg = 'Set mapErrorCode = 85 for duplicate records where Field5 != PROTECTED'

		SELECT Field1, Field2, Field3, Field4, count(*) as RecordCount
		into #Duplicates
		FROM
			DataIOGenericFMLA
		WHERE
			mapJobID = @intJobID
				AND	mapActionCode = 'A'
				AND mapErrorCode IS NULL
		group by Field1, Field2, Field3, Field4
		having count(*) > 1


		update 	DataIOGenericFMLA
		set mapErrorCode = 85
		from #Duplicates
		where DataIOGenericFMLA.Field1 = #Duplicates.Field1
				and DataIOGenericFMLA.Field2 = #Duplicates.Field2
				and DataIOGenericFMLA.Field3 = #Duplicates.Field3
				and DataIOGenericFMLA.Field4 = #Duplicates.Field4
				and DataIOGenericFMLA.Field5 != 'PROTECTED'
				and mapJobID = @intJobID
				AND	mapActionCode = 'A'
				AND mapErrorCode IS NULL

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Set mapErrorCode = 90 for duplicate records where records are identical
		*******************************************************************/	

		Set @varLogMsg = 'Set mapErrorCode = 90 for duplicate records where records are identical'

		SELECT Field1, Field2, Field3, Field4, Field5, count(*) as RecordCount
		into #Duplicates2
		FROM
			DataIOGenericFMLA
		WHERE
			mapJobID = @intJobID
				AND	mapActionCode = 'A'
				AND mapErrorCode IS NULL
		group by Field1, Field2, Field3, Field4, Field5
		having count(*) > 1
		
		update 	DataIOGenericFMLA
		set mapErrorCode = 90
		from DataIOGenericFMLA D
		inner join #Duplicates2 DUP
		 on  D.Field1 = DUP.Field1
		 and D.Field2 = DUP.Field2
		 and D.Field3 = DUP.Field3
		 and D.Field4 = DUP.Field4
		 and D.Field5 = DUP.Field5
		 where mapJobID = @intJobID
		 and D.KeyField3 = 'Norton Parental Leav'

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/******************************************************************
*******************************************************************/	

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
