Create Procedure stage.sp_CustomTrackChange_NewYorkPresbyterian_Leave_Data (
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

Authors : Sean Macklin	24-Jan-2018 TASK0215772

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @varStep		varchar(255)
	Declare @vcRegValue		varchar(255)
	Declare @varMessage		varchar(200)
	Declare @varCount		Int
	Declare @dRunDate		DateTime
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

	Set @varStoredProc = OBJECT_NAME(@@PROCID)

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
			Set @drunDate = GetDate()
		End
		Else
		Begin
			Set @drunDate = Convert (DateTime, @vcRegValue)
		End

		Set @sRunDate = Convert (VarChar(8),@dRunDate,112) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error Out Reported Closed Rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error Out Reported Closed Rows'

		Update D
			Set mapErrorCode = 99
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField1 = D.KeyField1
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field13 = 'C'
			And IsNull (D2.Field13,'C') = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		Error Out Reported Cancelled Rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error Out Reported Cancelled Rows'

		Update D
			Set mapErrorCode = 99
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField1 = D.KeyField1
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field10 = 'Cancelled'
			And IsNull (D2.Field10,'Cancelled') = 'Cancelled'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
	   Select @varStoredProc = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   SELECT @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   SET @varMessage = @varStoredProc + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RAISERROR(@varMessage, 16, 1)
	End Catch
End
Go

Exec dba.StageTodbo
Go