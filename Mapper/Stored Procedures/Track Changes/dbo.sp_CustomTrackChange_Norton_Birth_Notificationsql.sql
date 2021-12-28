Create Procedure stage.sp_CustomTrackChange_Norton_Birth_Notification (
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

Authors : Sean Macklin 20-Sep-2021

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
	Declare @RowCount		Int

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

	Set @varSPName	= OBJECT_NAME(@@PROCID)

	Begin Try

			/*************************************************************************
			Hold Duplicate Delivery Dates
			*************************************************************************/	
			Set  @varLogMsg = 'Hold Duplicate Delivery Dates'

			Update D
				Set mapErrorCode = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner  Join DataIOGenericFMLA D2
				On	D2.mapJobId = D.mapJobId
				And D2.mapRecordType = 'DT'
				And D2.mapDirectionFlag = 0
				And D2.KeyField1 = D.KeyField1
				And D2.KeyField2 < D.KeyField2
				And D2.Field5 = D.Field5
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

			/*************************************************************************
			Hold Previously Sent Delivery Dates
			*************************************************************************/	
			Set  @varLogMsg = 'Hold Previously Sent Delivery Dates'

			Update D
				Set mapErrorCode = 99,
					Field50 = @varLogMsg
			From DataIOGenericFMLA D
			Inner Join ArchiveDataIOGenericFMLA A
				On	A.mapJobId = D.mapJobId
				And A.mapRecordType = 'DT'
				And A.mapDirectionFlag = 0
				And A.KeyField1 = D.KeyField1
				And A.Field5 = D.Field5
			Where	D.mapJobID = @intJobID
				And D.mapRecordType = 'DT'
				And D.mapDirectionFlag = 0
				And D.mapErrorCode Is Null
				And D.mapActionCode In ('N','C')

			Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
	   --Get the SP Name from the SysObjects Table
	   SELECT @varSPName = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   SELECT @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RAISERROR(@varMessage, 16, 1)
	End Catch
End

GO

EXEC DBA.STAGETODBO

GO