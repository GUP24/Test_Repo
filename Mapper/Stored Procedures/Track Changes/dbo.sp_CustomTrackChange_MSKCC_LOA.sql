Create Procedure stage.sp_CustomTrackChange_MSKCC_LOA (
	@intClientID		as int,
	@intJobID			as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int)

As Begin

/******************************************************************
Purpose :

Returns : None

Authors : Sean Macklin	08-Jan-2018

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
	Declare @varMessage		varchar(200)
	Declare @varCount		Int
	Declare @RunDate		DateTime
	Declare	@sRunDate		VarChar(8)

	/*
	 DECLARE @intClientID		int
	 DECLARE @intJobID			int
	 DECLARE @intJobRunLogID	int
	 DECLARE @intTestMode		int
	 DECLARE @intAuditMode		int
	 DECLARE @intTrackChanges	int

	 SET  @intClientID		= 22054
	 SET  @intJobID			= 3060
	 SET  @intJobRunLogID	= -1
	 SET  @intTestMode		= 0
	 SET  @intAuditMode		= 0
	 SET  @intTrackChanges	= 1
	*/

	Set @varStoredProc = 'sp_CustomTrackChange_MSKCC_LOA'

	Begin Try
		/******************************************************************
		  Set Run Date
		*******************************************************************/	
		Set @varLogMsg = 'Set Run Date'	

		Exec sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'JobRunDate',
								@vcRegValue OUTPUT
									
		If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
		Begin
			Set @runDate = GetDate()
		End
		Else
		Begin
			Set @runDate = Convert (DateTime, @vcRegValue)
		End

		Set @sRunDate = Convert (VarChar(8),@RunDate,112) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Set Spreadsheet Key
		*******************************************************************/
		Set @varLogMsg = 'Set Spreadsheet Key'

		Update D
			Set Field1 = D3.SpreadsheetKey
		From DataIOGenericFMLA D
		Inner Join (Select 
						KeyField1,
						KeyField2,
						KeyField3,
						Row_Number () Over (Order By KeyField1,KeyField2,KeyField3) As SpreadsheetKey
					From DataIOGenericFMLA D2
					Where D2.mapJobId = @intJobId
						And D2.mapRecordType = 'DT'
						And D2.mapDirectionFlag = 0
						And D2.mapErrorCode Is Null
						And D2.mapActionCode In ('N')) D3
			On	D3.KeyField1 = D.KeyField1
			And	D3.KeyField2 = D.KeyField2
			And	D3.KeyField3 = D.KeyField3
			Where	D.mapJobId = @intJobId
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N')


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
/*
		/******************************************************************
		 Set Estimate Last Day of Leave to previously sent value
		*******************************************************************/
		Set @varLogMsg = 'Set Estimate Last Day of Leave to previously sent value'

		Update D
			Set Field10 = A.Field10
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
			And A.mapRecordType = 'DT'
			And A.mapDirectionFlag = 0
			And A.mapErrorCode Is Null
		Where	D.mapJobId = @intJobId
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field10 <> A.Field10

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/
	End Try

	Begin Catch
		Select @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = ERROR_MESSAGE()

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

		RaisError(@varMessage, 16, 1)
	End Catch
End

GO

EXEC DBA.STAGETODBO

GO