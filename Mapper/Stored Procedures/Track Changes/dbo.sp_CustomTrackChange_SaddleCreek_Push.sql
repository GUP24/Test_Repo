Create Procedure stage.sp_CustomTrackChange_SaddleCreek_Push (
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

Authors : Sean Macklin	14 July 2014 QC# 193910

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
	Declare @PeriodBeginDate DateTime
	Declare @PeriodEndDate DateTime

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
		Set Run Date, Period Begin Date & Period End Dates
		*******************************************************************/
		Set @varLogMsg = 'Set Run Date, Period Begin Date & Period End Dates'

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

		Set @PeriodBeginDate = DateAdd (dd,(-1 * Day(@RunDate) + 1),dateadd (mm,-2,@RunDate))
		Set @PeriodEndDate = @RunDate

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@RunDate,106) + ' Period ' + Convert (Varchar,@PeriodBeginDate,106) + ' To '+ Convert (Varchar,@PeriodEndDate,106)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Strore Closed Date on Detail Records
		*************************************************************************/	
		Set  @varLogMsg = 'Strore Closed Date on Detail Records'

		Update D
			Set	Field61 = IsNull (A.Field61, Convert (VarChar, @RunDate,112))
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = D.KeyField2
			And A.KeyField3 = D.KeyField3
			And A.mapRecordType = D.mapRecordType
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'Detail'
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
			And D.mapRecordType = 'Detail'
			And D.mapDirectionFlag = 0
			And D.Field61 < Convert (VarChar,@PeriodBeginDate,112)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Mark Detail Highlight Line
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Detail Highlight Line'

		Update D
			Set Field50 = 'New'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'Detail'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'N'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark Detail Highlight Fields
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Detail Highlight Fields'

		Update D
			Set Field50 = Case When IsNull (D.Field1,'') <> IsNull (A.Field1,'') Then 'Field01' Else '' End
						+ Case When IsNull (D.Field2,'') <> IsNull (A.Field2,'') Then 'Field02' Else '' End
						+ Case When IsNull (D.Field3,'') <> IsNull (A.Field3,'') Then 'Field03' Else '' End
						+ Case When IsNull (D.Field4,'') <> IsNull (A.Field4,'') Then 'Field04' Else '' End
						+ Case When IsNull (D.Field5,'') <> IsNull (A.Field5,'') Then 'Field05' Else '' End
						+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') Then 'Field06' Else '' End
						+ Case When IsNull (D.Field7,'') <> IsNull (A.Field7,'') Then 'Field07' Else '' End
						+ Case When IsNull (D.Field8,'') <> IsNull (A.Field8,'') Then 'Field08' Else '' End
						+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') Then 'Field09' Else '' End
						+ Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') Then 'Field10' Else '' End
						+ Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') Then 'Field11' Else '' End
						+ Case When IsNull (D.Field12,'') <> IsNull (A.Field12,'') Then 'Field12' Else '' End
						+ Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') Then 'Field13' Else '' End
						+ Case When IsNull (D.Field14,'') <> IsNull (A.Field14,'') Then 'Field14' Else '' End
						+ Case When IsNull (D.Field15,'') <> IsNull (A.Field15,'') Then 'Field15' Else '' End
						+ Case When IsNull (D.Field16,'') <> IsNull (A.Field16,'') Then 'Field16' Else '' End
						+ Case When IsNull (D.Field17,'') <> IsNull (A.Field17,'') Then 'Field17' Else '' End
						+ Case When IsNull (D.Field18,'') <> IsNull (A.Field18,'') Then 'Field18' Else '' End
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'Detail'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark Intermittent Highlight Line
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Intermittent Highlight Line'

		Update D
			Set Field50 = 'New'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'Int'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'N'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		 Mark Intermittent Highlight Fields
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Intermittent Highlight Fields'

		Update D
			Set Field50 = Case When IsNull (D.Field1,'') <> IsNull (A.Field1,'') Then 'Field01' Else '' End
						+ Case When IsNull (D.Field2,'') <> IsNull (A.Field2,'') Then 'Field02' Else '' End
						+ Case When IsNull (D.Field3,'') <> IsNull (A.Field3,'') Then 'Field03' Else '' End
						+ Case When IsNull (D.Field4,'') <> IsNull (A.Field4,'') Then 'Field04' Else '' End
						+ Case When IsNull (D.Field5,'') <> IsNull (A.Field5,'') Then 'Field05' Else '' End
						+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') Then 'Field06' Else '' End
						+ Case When IsNull (D.Field7,'') <> IsNull (A.Field7,'') Then 'Field07' Else '' End
						+ Case When IsNull (D.Field8,'') <> IsNull (A.Field8,'') Then 'Field08' Else '' End
						+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') Then 'Field09' Else '' End
						+ Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') Then 'Field10' Else '' End
						+ Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') Then 'Field11' Else '' End
						+ Case When IsNull (D.Field12,'') <> IsNull (A.Field12,'') Then 'Field12' Else '' End
						+ Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') Then 'Field13' Else '' End
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'Int'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark LTD Highlight Line
		*************************************************************************/	
		Set  @varLogMsg = 'Mark LTD Highlight Line'

		Update D
			Set Field50 = 'New'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'LTD'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'N'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark LTD Highlight Fields
		*************************************************************************/	
		Set  @varLogMsg = 'Mark LTD Highlight Fields'

		Update D
			Set Field50 = Case When IsNull (D.Field1,'') <> IsNull (A.Field1,'') Then 'Field01' Else '' End
						+ Case When IsNull (D.Field2,'') <> IsNull (A.Field2,'') Then 'Field02' Else '' End
						+ Case When IsNull (D.Field3,'') <> IsNull (A.Field3,'') Then 'Field03' Else '' End
						+ Case When IsNull (D.Field4,'') <> IsNull (A.Field4,'') Then 'Field04' Else '' End
						+ Case When IsNull (D.Field5,'') <> IsNull (A.Field5,'') Then 'Field05' Else '' End
						+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') Then 'Field06' Else '' End
						+ Case When IsNull (D.Field7,'') <> IsNull (A.Field7,'') Then 'Field07' Else '' End
						+ Case When IsNull (D.Field8,'') <> IsNull (A.Field8,'') Then 'Field08' Else '' End
						+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') Then 'Field09' Else '' End
						+ Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') Then 'Field10' Else '' End
						+ Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') Then 'Field11' Else '' End
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'LTD'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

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

GO

EXEC DBA.STAGETODBO

GO