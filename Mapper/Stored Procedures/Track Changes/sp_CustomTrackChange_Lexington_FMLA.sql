Create Procedure stage.sp_CustomTrackChange_Lexington_FMLA (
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
		Set Change Date for Changed LS Records
		*************************************************************************/	
		Set  @varLogMsg = 'Set Change Date for New or Changed LS Records'

		Update D
			Set Field4 = @sRunDate
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'LS'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')


		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Pending LS rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Pending LS rows'

		Update D
			Set mapErrorCode =	99
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'LS'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')
			And D.Field8 In ('Pending')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Cancelled LS rows that have nver been sent
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Cancelled LS rows that have nver been sent'

		Update D
			Set mapErrorCode =	Case 
									When IsNull (D2.Field8,'') <> 'Approved' Then 99
								End,
				Field5	=	Case 
								When IsNull (D2.Field8,'') = 'Approved' And IsNull (D.Field5,'') = '' Then D2.Field5
								Else D.Field5
							End,
				Field10 =	Case 
								When IsNull (D2.Field8,'') = 'Approved' Then D2.Field10 --IsNull (D.Field10,D2.Field10)
								Else D.Field10
							End
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'LS'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField1 = D.KeyField1
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'LS'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')
			And D.Field8 In ('Cancelled')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Denied LS rows that have nver been sent
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Denied LS rows that have nver been sent'

		Update D
			Set mapErrorCode =	Case 
									When IsNull (D2.Field8,'') Not In ('Approved','Pending') Then 99
									When D.Field7 ='Open' Then 99
									When D3.KeyField1 Is Not Null Then 99
								End,
				Field5	=	Case 
								When IsNull (D2.Field8,'') In ('Approved','Pending') And IsNull (D.Field5,'') = '' Then D2.Field5
								Else D.Field5
							End,
				Field10 =	Case 
								When IsNull (D2.Field8,'') In ('Approved','Pending') Then D2.Field10 --IsNull (D.Field10,D2.Field10)
								Else D.Field10
							End
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'LS'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField1 = D.KeyField1
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
		Left Join DataIOGenericFMLA D3
			On	D3.mapJobId = D.mapJobId
			And D3.mapRecordType = 'LS'
			And D3.mapDirectionFlag = 0
			And	D3.KeyField1 = D.KeyField1
			And	D3.KeyField2 = D.KeyField2
			And	D3.KeyField3 <> D.KeyField3
			And	D3.Field8 = 'Approved'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'LS'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')
			And D.Field8 In ('Denied')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		Set Change Fields for Changed LS Records
		*************************************************************************/	
		Set  @varLogMsg = 'Set Change Fields for Changed LS Records'

		Update D
			Set Field5 =  D2.Field5,
				mapActionCode = Case
									When	IsNull (D.Field6,'') = IsNull (D2.Field6,'')
										And	IsNull (D.Field7,'') = IsNull (D2.Field7,'')
										And	IsNull (D.Field8,'') = IsNull (D2.Field8,'')
										And	IsNull (D.Field9,'') = IsNull (D2.Field9,'')
										And	IsNull (D.Field10,'') = IsNull (D2.Field10,'')
										And	IsNull (D.Field11,'') = IsNull (D2.Field11,'')
										And	IsNull (D.Field12,'') = IsNull (D2.Field12,'')
										And	IsNull (D.Field13,'') = IsNull (D2.Field13,'') Then Null
									Else D.mapActionCode
								End

		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'LS'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField1 = D.KeyField1
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'LS'
			And D.mapDirectionFlag = 0
			And D.mapActionCode = 'C'
			And D.Field5 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out New LU Records with 0 hours
		*************************************************************************/	
		Set  @varLogMsg = 'Error out New LU Records with 0 hours'

		Update D
			Set mapErrorCode = 99
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'LU'
			And D.mapDirectionFlag = 0
			And D.mapActionCode = 'N'
			And D.Field8 = '0.00'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set Change Fields for Changed LU Records
		*************************************************************************/	
		Set  @varLogMsg = 'Set Change Fields for Changed LU Records'

		Update D
			Set mapActionCode = Case When IsNull (D.Field8,'') <> IsNull (D2.Field7,D2.Field8) Then 'C' Else D.mapActionCode End,
				Field6 = Case When IsNull (D.Field8,'') <> IsNull (D2.Field8,'') Then @sRunDate End,
--				Field7 = Case When IsNull (D.Field8,'') <> IsNull (D2.Field8,'') Then D2.Field8 End
				Field7 = Case When IsNull (D.Field8,'') <> IsNull (D2.Field8,'') Then D.Field8 End,
				Field8 = Case When IsNull (D.Field8,'') <> IsNull (D2.Field8,'') Then D2.Field8 Else D.Field8 End
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'LU'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField1 = D.KeyField1
			And	D2.KeyField2 = D.KeyField2
			And	D2.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'LU'
			And D.mapDirectionFlag = 0
			And (	D.mapActionCode = 'C'
				 or IsNull (D.Field8,'') <> IsNull (D2.Field7,D2.Field8))

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Write Trailer Records
		*******************************************************************/
		Set @varLogMsg = 'Write Trailer Records'

		Insert Into DataIOGenericFMLA (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2,
			Field3,
			Field4)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			3,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'TR',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			'TR',																													-- KeyField1
			'TR',																													-- KeyField2
			'TR',																													-- KeyField3
			'T',																													-- RecordType
			Convert (VarChar,@dRunDate, 112),																						-- ProcessDate
			(Select Count (*)
			From DataIOGenericFMLA
			Where mapJobID = @intJobID
				And mapRecordType = 'LS'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And mapActionCode iN ('N','C')),																					-- CountofLeaveSummaryRecords
			(Select Count (*)
			From DataIOGenericFMLA
			Where mapJobID = @intJobID
				And mapRecordType = 'LU'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And mapActionCode iN ('N','C'))																						-- CountofLeaveUsageRecords


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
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



go
dba.stagetodbo
go
