Create Procedure stage.sp_CustomTrackChange_Norton_FML_New_Leaves (
	@intClientID as int,
	@intJobID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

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

	Declare @runDate DateTime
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

		Select
			Field1,
			Field2,
			Field3,
			Field4,
			Count(*) as RecordCount
		Into #Duplicates
		From DataIOGenericFMLA
		Where	mapJobID = @intJobID
			And mapRecordType = 'D'
			And mapActionCode = 'A'
			And mapErrorCode IS NULL
		Group By Field1, Field2, Field3, Field4
		Having count(*) > 1

		Update DataIOGenericFMLA
			Set mapErrorCode = 85
		From #Duplicates Dup
		Inner Join DataIOGenericFMLA DIO
			On DIO.mapJobId = @intJobID
		Where	DIO.Field1 = Dup.Field1
			And mapRecordType = 'D'
			And mapActionCode = 'A'
			And mapErrorCode Is Null
			And DIO.Field2 = Dup.Field2
			And DIO.Field3 = Dup.Field3
			And DIO.Field4 = Dup.Field4
			And DIO.Field5 != 'PROTECTED'

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Set mapErrorCode = 90 for duplicate records where records are identical
		*******************************************************************/
		Set @varLogMsg = 'Set mapErrorCode = 90 for duplicate records where records are identical'

		Select
			Field1,
			Field2,
			Field3,
			Field4,
			Field5,
			Count(*) as RecordCount
		Into #Duplicates2
		From DataIOGenericFMLA
		Where	mapJobID = @intJobID
			And mapRecordType = 'D'
			And	mapActionCode = 'A'
			And	mapErrorCode IS NULL
		Group By Field1, Field2, Field3, Field4, Field5
		Having Count(*) > 1

		Update DataIOGenericFMLA
			Set mapErrorCode = 90
		From DataIOGenericFMLA D
		Inner join #Duplicates2 DUP
			On	D.Field1 = DUP.Field1
			And D.Field2 = DUP.Field2
			And D.Field3 = DUP.Field3
			And D.Field4 = DUP.Field4
			And D.Field5 = DUP.Field5
		Where mapJobID = @intJobID
			And D.KeyField3 = 'Norton Parental Leav'
			And mapRecordType = 'D'

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Set mapErrorCode = 91 for STD records with an FMLA row also being sent
		*******************************************************************/
		Set @varLogMsg = 'Set mapErrorCode = 91 for STD records with an FMLA row also being sent'

		Update DR
			Set mapErrorCode = 90
		From DataIOGenericFMLA DR
		Left Join DataIOGenericFMLA DL
			On DL.mapJobId = DR.mapJobId
			And DL.mapRecordTYpe = 'D'
			And DL.KeyField1 = DR.KeyField1
			And DL.KeyField2 = DR.KeyField2
--			And DL.KeyField3 = 'FMLA'
			And DL.Field3 = 'LEAVE'
			And DL.mapActionCode In ('A','C')
		Where	DR.mapJobId = @intJobId
			And	DR.mapRecordType = 'D'
			And DR.KeyField3 = 'STD'
			And DR.mapActionCode In ('A','C')

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Set mapErrorCode = 96 for RTW Rows that have not been sent in LOA feed
		*******************************************************************/
		Set @varLogMsg = 'Set mapErrorCode = 96 for RTW Rows that have not been sent in LOA feed'

		Update DR
			Set mapErrorCode = 96
		From DataIOGenericFMLA DR
		Left Join DataIOGenericFMLA DL
			On DL.mapJobId = DR.mapJobId
			And DL.mapRecordTYpe = 'D'
			And DL.KeyField1 = DR.KeyField1
		Left Join ArchiveDataIOGenericFMLA AL
			On AL.mapJobId = DR.mapJobId
			And AL.mapRecordType = 'D'
			And AL.KeyField1 = DR.KeyField1
		Where	DR.mapJobId = @intJobId
			And	DR.mapRecordTYpe = 'RTW'
			And DR.mapActionCode In ('A','C')
			And DL.KeyField1 Is Null
			And AL.KeyField1 Is Null
				  
		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Set mapErrorCode = 97 for RTW Rows that have been previously sent.
		*******************************************************************/
		Set @varLogMsg = 'Set mapErrorCode = 97 for RTW Rows that have been previously sent.'

		Update DR
			Set mapErrorCode = 97
		From DataIOGenericFMLA DR
		Inner Join ArchiveDataIOGenericFMLA DL
			On DL.mapJobId = DR.mapJobId
			And DL.mapRecordTYpe = 'RTW'
			And DL.Field1 = DR.Field1
			And DL.Field2 = DR.Field2
			And DL.Field3 = DR.Field3
			And DL.KeyField1 <> DR.KeyField1
		Left Join ArchiveDataIOGenericFMLA ALOA
			On	ALOA.mapJobId = DR.mapJobId
			And ALOA.mapRecordType = 'D'
			And ALOA.KeyField1 = DR.KeyField1
			And ALOA.mapArchiveBeginDate >= DL.mapArchiveBeginDate
		Left Join DataIOGenericFMLA DLOA
			On	DLOA.mapJobId = DR.mapJobId
			And DLOA.mapRecordType = 'D'
			And DLOA.KeyField1 = DR.KeyField1
			And DLOA.mapActionCode In ('A','C')
			And DLOA.mapErrorCode Is Null 
		Where	DR.mapJobId = @intJobId
			And	DR.mapRecordTYpe = 'RTW'
			And DR.mapActionCode In ('A','C')
			And DR.mapErrorCode Is Null 
			And ALOA.KeyField1 Is Null
			And DLOA.KeyField1 Is Null
				  
		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Set mapErrorCode = 96 for RTW Rows that have been multiple records on same file
		*******************************************************************/
		Set @varLogMsg = 'Set mapErrorCode = 96 for RTW Rows that have been multiple records on same file.'

		Update DR
			Set mapErrorCode = 96
		From DataIOGenericFMLA DR
		Inner Join DataIOGenericFMLA DL
			On DL.mapJobId = DR.mapJobId
			And DL.mapRecordTYpe = 'RTW'
			And DL.mapActionCode In ('A','C')
			And DL.mapErrorCode Is Null
			And DL.Field1 = DR.Field1
			And DL.Field2 = DR.Field2
			And DL.Field3 = DR.Field3
			And DL.KeyField1 <> DR.KeyField1
		Where	DR.mapJobId = @intJobId
			And	DR.mapRecordTYpe = 'RTW'
			And DR.mapActionCode In ('A','C')
			And DR.mapErrorCode Is Null
			And DR.KeyField1 = (Select Min (KeyField1)
								From DataIOGenericFMLA DL2
								Where	DL2.mapJobId = DR.mapJobId
									And DL2.mapRecordTYpe = 'RTW'
									And DL2.mapActionCode In ('A','C')
									And DL2.mapErrorCode Is Null
									And DL2.Field1 = DR.Field1
									And DL2.Field2 = DR.Field2
									And DL2.Field3 = DR.Field3)

		Set @varLogMsg = @varLogMsg + '(Rows Affected:' + Cast(@@RowCount As VarChar) + ')'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch

		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)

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
Go

Exec dba.StageToDBO
Go
