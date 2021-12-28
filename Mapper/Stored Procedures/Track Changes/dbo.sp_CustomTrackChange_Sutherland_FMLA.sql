Create Procedure Stage.sp_CustomTrackChange_Sutherland_FMLA (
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

Authors : Sean Macklin 07-Apr-2021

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
	Declare	@iRunLogId		Int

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

		/******************************************************************
		Get RestoreArchiveFromLoadLogID
		*******************************************************************/
		Set @varLogMsg = 'Get RestoreArchiveFromLoadLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'RestoreArchiveFromLoadLogID',
								@vcRegValue OUTPUT

		If (@vcRegValue Is Null)
		Begin
			Set @iRunLogId = -1
		End
		Else
		Begin
			Set @iRunLogId = Convert (Int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@iRunLogId)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varLogMsg, @varLogMsg

		/*************************************************************************
		Strore Closed Date on Detail Records
		*************************************************************************/	
		Set  @varLogMsg = 'Store Closed Date on Detail Records'

		Update D
			Set	Field39 =	Case
								When @iRunLogId = -1 Then Convert (VarChar, DateAdd (dd,-11,@RunDate),112)
								Else IsNull (A.Field39, Convert (VarChar, @RunDate,112))
							End
--			Set	Field39 =	IsNull (A.Field39, Convert (VarChar, @RunDate,112))
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobID = @intJobID
			And A.mapRecordType = D.mapRecordType
			And A.mapDirectionFlag = 0
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = D.KeyField2
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field38 = 'CL'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
		/*************************************************************************
		Error out Closed Records older than 10 days
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Closed Records older than 10 days'

		Update D
			Set	mapErrorCode = '99'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And  D.Field39 < Convert (VarChar, DateAdd (dd,-10,@RunDate),112)
			And @iRunLogId <> -1

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		/*************************************************************************
		Set New/Change identifier
		*************************************************************************/	
		Set  @varLogMsg = 'Set New/Change identifier'

		Update D
			Set	Field33 =	Case
								When D.Field38 = 'OP' And A.Field38 = 'CL' Then 'N'
								When A.KeyField1 Is Null Then 'N'
								When A.KeyField1 Is Not Null Then 'C'
							End
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobID = @intJobID
			And A.mapRecordType = D.mapRecordType
			And A.mapDirectionFlag = 0
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = D.KeyField2
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		/*************************************************************************
		Mark Highlight Fields
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Highlight Fields'

		Update D
			Set Field40 = Case When IsNull (D.Field1,'') <> IsNull (A.Field1,'') Then 'Field01' Else '' End
						+ Case When IsNull (D.Field2,'') <> IsNull (A.Field2,'') Then 'Field02' Else '' End
						+ Case When IsNull (D.Field3,'') <> IsNull (A.Field3,'') Then 'Field03' Else '' End
						+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') Then 'Field06' Else '' End
						+ Case When IsNull (D.Field7,'') <> IsNull (A.Field7,'') Then 'Field07' Else '' End
						+ Case When IsNull (D.Field8,'') <> IsNull (A.Field8,'') Then 'Field08' Else '' End
						+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') Then 'Field09' Else '' End
						+ Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') Then 'Field10' Else '' End
						+ Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') Then 'Field11' Else '' End
						+ Case When IsNull (D.Field12,'') <> IsNull (A.Field12,'') Then 'Field12' Else '' End
						+ Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') Then 'Field13' Else '' End
						+ Case When IsNull (D.Field16,'') <> IsNull (A.Field16,'') Then 'Field16' Else '' End
						+ Case When IsNull (D.Field17,'') <> IsNull (A.Field17,'') Then 'Field17' Else '' End
						+ Case When IsNull (D.Field18,'') <> IsNull (A.Field18,'') Then 'Field18' Else '' End
						+ Case When IsNull (D.Field19,'') <> IsNull (A.Field19,'') Then 'Field19' Else '' End
						+ Case When IsNull (D.Field20,'') <> IsNull (A.Field20,'') Then 'Field20' Else '' End
						+ Case When IsNull (D.Field21,'') <> IsNull (A.Field21,'') Then 'Field21' Else '' End
						+ Case When IsNull (D.Field22,'') <> IsNull (A.Field22,'') Then 'Field22' Else '' End
						+ Case When IsNull (D.Field23,'') <> IsNull (A.Field23,'') Then 'Field23' Else '' End
						+ Case When IsNull (D.Field24,'') <> IsNull (A.Field24,'') Then 'Field24' Else '' End
						+ Case When IsNull (D.Field25,'') <> IsNull (A.Field25,'') Then 'Field25' Else '' End
						+ Case When IsNull (D.Field26,'') <> IsNull (A.Field26,'') Then 'Field26' Else '' End
						+ Case When IsNull (D.Field27,'') <> IsNull (A.Field27,'') Then 'Field27' Else '' End
						+ Case When IsNull (D.Field28,'') <> IsNull (A.Field28,'') Then 'Field28' Else '' End
						+ Case When IsNull (D.Field29,'') <> IsNull (A.Field29,'') Then 'Field29' Else '' End
						+ Case When IsNull (D.Field30,'') <> IsNull (A.Field30,'') Then 'Field30' Else '' End
						+ Case When IsNull (D.Field31,'') <> IsNull (A.Field31,'') Then 'Field31' Else '' End
						+ Case When IsNull (D.Field32,'') <> IsNull (A.Field32,'') Then 'Field32' Else '' End
						+ Case When IsNull (D.Field34,'') <> IsNull (A.Field34,'') Then 'Field34' Else '' End
						+ Case When IsNull (D.Field35,'') <> IsNull (A.Field35,'') Then 'Field35' Else '' End
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field33 = 'C'
			And D.Field40 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark Highlight Fields - Changed Treatment
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Highlight Fields - Changed Treatment'

		Update D
			Set Field40 = Case When IsNull (D.Field1,'') <> IsNull (A.Field1,'') Then 'Field01' Else '' End
						+ Case When IsNull (D.Field2,'') <> IsNull (A.Field2,'') Then 'Field02' Else '' End
						+ Case When IsNull (D.Field3,'') <> IsNull (A.Field3,'') Then 'Field03' Else '' End
						+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') Then 'Field06' Else '' End
						+ Case When IsNull (D.Field7,'') <> IsNull (A.Field7,'') Then 'Field07' Else '' End
						+ Case When IsNull (D.Field8,'') <> IsNull (A.Field8,'') Then 'Field08' Else '' End
						+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') Then 'Field09' Else '' End
						+ Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') Then 'Field10' Else '' End
						+ Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') Then 'Field11' Else '' End
						+ Case When IsNull (D.Field12,'') <> IsNull (A.Field12,'') Then 'Field12' Else '' End
						+ Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') Then 'Field13' Else '' End
						+ Case When IsNull (D.Field16,'') <> IsNull (A.Field16,'') Then 'Field16' Else '' End
						+ Case When IsNull (D.Field17,'') <> IsNull (A.Field17,'') Then 'Field17' Else '' End
						+ Case When IsNull (D.Field18,'') <> IsNull (A.Field18,'') Then 'Field18' Else '' End
						+ Case When IsNull (D.Field19,'') <> IsNull (A.Field19,'') Then 'Field19' Else '' End
						+ Case When IsNull (D.Field20,'') <> IsNull (A.Field20,'') Then 'Field20' Else '' End
						+ Case When IsNull (D.Field21,'') <> IsNull (A.Field21,'') Then 'Field21' Else '' End
						+ Case When IsNull (D.Field22,'') <> IsNull (A.Field22,'') Then 'Field22' Else '' End
						+ Case When IsNull (D.Field23,'') <> IsNull (A.Field23,'') Then 'Field23' Else '' End
						+ Case When IsNull (D.Field24,'') <> IsNull (A.Field24,'') Then 'Field24' Else '' End
						+ Case When IsNull (D.Field25,'') <> IsNull (A.Field25,'') Then 'Field25' Else '' End
						+ Case When IsNull (D.Field26,'') <> IsNull (A.Field26,'') Then 'Field26' Else '' End
						+ Case When IsNull (D.Field27,'') <> IsNull (A.Field27,'') Then 'Field27' Else '' End
						+ Case When IsNull (D.Field28,'') <> IsNull (A.Field28,'') Then 'Field28' Else '' End
						+ Case When IsNull (D.Field29,'') <> IsNull (A.Field29,'') Then 'Field29' Else '' End
						+ Case When IsNull (D.Field30,'') <> IsNull (A.Field30,'') Then 'Field30' Else '' End
						+ Case When IsNull (D.Field31,'') <> IsNull (A.Field31,'') Then 'Field31' Else '' End
						+ Case When IsNull (D.Field32,'') <> IsNull (A.Field32,'') Then 'Field32' Else '' End
						+ Case When IsNull (D.Field34,'') <> IsNull (A.Field34,'') Then 'Field34' Else '' End
						+ Case When IsNull (D.Field35,'') <> IsNull (A.Field35,'') Then 'Field35' Else '' End
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	Left (A.KeyField3,23) = Left (D.KeyField3,23)
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field33 = 'C'
			And D.Field40 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark Highlight Fields - Added Treatment
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Highlight Fields - Added Treatment'

		Update D
			Set Field40 = Case When IsNull (D.Field1,'') <> IsNull (A.Field1,'') Then 'Field01' Else '' End
						+ Case When IsNull (D.Field2,'') <> IsNull (A.Field2,'') Then 'Field02' Else '' End
						+ Case When IsNull (D.Field3,'') <> IsNull (A.Field3,'') Then 'Field03' Else '' End
						+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') Then 'Field06' Else '' End
						+ Case When IsNull (D.Field7,'') <> IsNull (A.Field7,'') Then 'Field07' Else '' End
						+ Case When IsNull (D.Field8,'') <> IsNull (A.Field8,'') Then 'Field08' Else '' End
						+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') Then 'Field09' Else '' End
						+ Case When IsNull (D.Field10,'') <> IsNull (A.Field10,'') Then 'Field10' Else '' End
						+ Case When IsNull (D.Field11,'') <> IsNull (A.Field11,'') Then 'Field11' Else '' End
						+ Case When IsNull (D.Field12,'') <> IsNull (A.Field12,'') Then 'Field12' Else '' End
						+ Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') Then 'Field13' Else '' End
						+ Case When IsNull (D.Field16,'') <> IsNull (A.Field16,'') Then 'Field16' Else '' End
						+ Case When IsNull (D.Field17,'') <> IsNull (A.Field17,'') Then 'Field17' Else '' End
						+ Case When IsNull (D.Field18,'') <> IsNull (A.Field18,'') Then 'Field18' Else '' End
						+ Case When IsNull (D.Field19,'') <> IsNull (A.Field19,'') Then 'Field19' Else '' End
						+ Case When IsNull (D.Field20,'') <> IsNull (A.Field20,'') Then 'Field20' Else '' End
						+ Case When IsNull (D.Field21,'') <> IsNull (A.Field21,'') Then 'Field21' Else '' End
						+ Case When IsNull (D.Field22,'') <> IsNull (A.Field22,'') Then 'Field22' Else '' End
						+ Case When IsNull (D.Field23,'') <> IsNull (A.Field23,'') Then 'Field23' Else '' End
						+ Case When IsNull (D.Field24,'') <> IsNull (A.Field24,'') Then 'Field24' Else '' End
						+ Case When IsNull (D.Field25,'') <> IsNull (A.Field25,'') Then 'Field25' Else '' End
						+ Case When IsNull (D.Field26,'') <> IsNull (A.Field26,'') Then 'Field26' Else '' End
						+ Case When IsNull (D.Field27,'') <> IsNull (A.Field27,'') Then 'Field27' Else '' End
						+ Case When IsNull (D.Field28,'') <> IsNull (A.Field28,'') Then 'Field28' Else '' End
						+ Case When IsNull (D.Field29,'') <> IsNull (A.Field29,'') Then 'Field29' Else '' End
						+ Case When IsNull (D.Field30,'') <> IsNull (A.Field30,'') Then 'Field30' Else '' End
						+ Case When IsNull (D.Field31,'') <> IsNull (A.Field31,'') Then 'Field31' Else '' End
						+ Case When IsNull (D.Field32,'') <> IsNull (A.Field32,'') Then 'Field32' Else '' End
						+ Case When IsNull (D.Field34,'') <> IsNull (A.Field34,'') Then 'Field34' Else '' End
						+ Case When IsNull (D.Field35,'') <> IsNull (A.Field35,'') Then 'Field35' Else '' End
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField2
		Left Join ArchiveDataIOGenericFMLA A2
			On	A2.mapJobId = D.mapJobId
			And	A2.mapRecordType = D.mapRecordType
			And	A2.KeyField1 = D.KeyField1
			And	A2.KeyField2 = D.KeyField2
			And	A2.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And A2.KeyField1 Is Null
			And D.Field33 = 'C'
			And D.Field40 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Removed unchanged C rows
		*************************************************************************/	
		Set  @varLogMsg = 'Removed unchanged C rows'

		Update D
			Set D.Field33 = Null
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field40 Is Null
			And D.Field33 = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
	   --Get the SP Name from OBJECT_NAME(@@PROCID)
	   Select @varSPName = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   Select @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RaisError (@varMessage, 16, 1)
	
	End Catch
End
Go

Exec dba.StageToDBO
Go