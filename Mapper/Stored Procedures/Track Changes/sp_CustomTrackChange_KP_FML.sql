Create Procedure [dbo].[sp_CustomTrackChange_KP_FML] (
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

Authors : Ray Shannon	29th January 2018 

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
	Declare @varMessage		varchar(200)
	Declare @varCount		Int
	Declare @RunDate DateTime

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
			Set @RunDate = GetDate()
		End
		Else
		Begin
			Set @RunDate = Convert (DateTime, @vcRegValue)
		End

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@RunDate,106) 
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Update the Deleted Reason if Deleted On Field is not Null
		*************************************************************************/	
		Set  @varLogMsg = 'Update the Deleted Reason'

		Update D
			Set	Field21 = 'Cancelled'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And ISNULL(D.Field20,'') != ''

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Strore Closed Date on Detail Records
		*************************************************************************/	
		Set  @varLogMsg = 'Store Closed Date on Detail Records'

		Update D
			--Set	Field61 = IsNull (A.Field61, Convert (VarChar, @RunDate,112))
			Set	Field61 =  D.Field17
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = D.KeyField2
			And A.KeyField3 = D.KeyField3
			And A.mapRecordType = D.mapRecordType
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And D.Field60 = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Error out Detail Records prior to Period Start Date
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Detail Records prior to Period Start Date'

		Update D
			Set	mapErrorCode = '99'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And CAST(D.Field61 as Date) < DATEADD(year,-2,CAST(@RunDate as Date))

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		/*************************************************************************
		*************************************************************************/	
	End Try

	Begin Catch
	   --Get the SP Name from OBJECT_NAME(@@PROCID)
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

go
dba.stagetodbo
go
