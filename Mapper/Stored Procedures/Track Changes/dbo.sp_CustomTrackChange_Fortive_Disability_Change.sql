Create Procedure stage.sp_CustomTrackChange_Fortive_Disability_Change (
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

Authors : Sean Macklin	10-Nov-2021

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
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

		/*************************************************************************
		Error Out old INT Rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error Out old INT Rows'

		Update D
			Set mapErrorCode = 97
		From DataIOGenericFMLA_230 D
		Left Join ArchiveDataIOGenericFMLA_230 A
			On	A.mapJobId = D.mapJobId
			And	a.mapRecordType = D.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
			And A.mapActionCode In ('N','C')
			And DateName (WeekDay,@sRunDate) = 'Friday'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType Like 'DT-INT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And (   IsNull (D.mapActionCode,'') Not In ('C','N')
				 or IsNull (A.mapActionCode,'N') Not In ('C','N'))

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set New or Change Column
		*************************************************************************/	
		Set  @varLogMsg = 'Set New or Change Column'
		
		Update D
			Set Field1 = Case 
							When D.mapRecordType = 'DT-STD' And D.Field15 = 'Open' And IsNull (A.Field15,'Closed') = 'Closed'  Then 'N'
							When D.mapRecordType = 'DT-INT' And D.Field15 = 'OP' And IsNull (A.Field15,'CL') = 'CL'  Then 'N'
							When D.mapRecordType = 'DT' And D.Field23 = 'OP' And IsNull (A.Field23,'CL') = 'CL'  Then 'N'
							Else D.mapActionCode
						End
		From DataIOGenericFMLA_230 D
		Left Join ArchiveDataIOGenericFMLA_230 A
			On	A.mapJobId = D.mapJobId
			And	a.mapRecordType = D.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType Like 'DT%'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Save Status Date
		*************************************************************************/	
		Set  @varLogMsg = 'Save Status Date'
		
		Update D
			Set Field35 = IsNull (A.Field35, Convert (VarChar,@RunDate,106))
		From DataIOGenericFMLA_230 D
		Left Join ArchiveDataIOGenericFMLA_230 A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType Like 'DT%'
			And D.mapDirectionFlag = 0
			And	(	(D.mapRecordType = 'DT-STD' And D.Field15 = 'Closed')
				 or (D.mapRecordType = 'DT-INT' And D.Field15 = 'CL')
				 or (D.mapRecordType = 'DT' And D.Field23 = 'CL'))
			And D.Field35 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		Drop Closed records from report after 14 days
		*************************************************************************/	
		Set  @varLogMsg = 'Drop Closed records from report after 14 days'
		
		Update D
			Set mapErrorCode = '99',
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA_230 D
		Left Join ArchiveDataIOGenericFMLA_230 A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType Like 'DT%'
			And D.mapDirectionFlag = 0
			And	(	(D.mapRecordType = 'DT-STD' And D.Field15 = 'Closed')
				 or (D.mapRecordType = 'DT-INT' And D.Field15 = 'CL')
				 or (D.mapRecordType = 'DT' And D.Field23 = 'CL'))
			And DateDiff (dd,IsNull (Cast (A.Field35 As Date), @RunDate),@RunDate) > 14

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark Highlight Fields - FMLA
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Highlight Fields - FMLA'

		Update D
			Set Field40 = Case When IsNull (D.Field1,'') <> IsNull (A.Field1,'') Then 'Field01' Else '' End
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
						+ Case When IsNull (D.Field19,'') <> IsNull (A.Field19,'') Then 'Field19' Else '' End
						+ Case When IsNull (D.Field20,'') <> IsNull (A.Field20,'') Then 'Field20' Else '' End
						+ Case When IsNull (D.Field21,'') <> IsNull (A.Field21,'') Then 'Field21' Else '' End
						+ Case When IsNull (D.Field22,'') <> IsNull (A.Field22,'') Then 'Field22' Else '' End
						+ Case When IsNull (D.Field23,'') <> IsNull (A.Field23,'') Then 'Field23' Else '' End
		From DataIOGenericFMLA_230 D
		Inner Join ArchiveDataIOGenericFMLA_230 A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
--			And IsNull (A.mapActionCode,'') != 'T'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
		/*************************************************************************
		Mark Highlight Fields - STD
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Highlight Fields - STD'

		Update D
			Set Field40 = Case When IsNull (D.Field1,'') <> IsNull (A.Field1,'') Then 'Field01' Else '' End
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
		From DataIOGenericFMLA_230 D
		Inner Join ArchiveDataIOGenericFMLA_230 A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT-STD'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
		/*************************************************************************
		Mark Highlight Fields - FMLA
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Highlight Fields'

		Update D
			Set Field40 = Case When IsNull (D.Field1,'') <> IsNull (A.Field1,'') Then 'Field01' Else '' End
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
		From DataIOGenericFMLA_230 D
		Inner Join ArchiveDataIOGenericFMLA_230 A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT-INT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
	   --Get the SP Name from the SysObjects Table
		Set @varStoredProc = OBJECT_NAME(@@PROCID)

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

Exec  DBA.STAGETODBO
Go