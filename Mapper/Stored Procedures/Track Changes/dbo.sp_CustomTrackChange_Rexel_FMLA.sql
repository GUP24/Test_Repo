Create Procedure stage.sp_CustomTrackChange_Rexel_FMLA (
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

	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
	Declare @varMessage		varchar(200)
	Declare @key			Varchar (1)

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


	Begin Try

		Set @varSPName = OBJECT_NAME(@@PROCID)
		/*************************************************************************
		Build List of last sent records
		*************************************************************************/	
		Set @varLogMsg = 'Build List of last sent records'

		Select Distinct
			H.KeyField1,
			H.KeyField2,
			H.KeyField3,
			H.mapJobRunLogId,
			Field1,
			Field6,
			Field7,
			Field8,
			Field12,
			Field15,
			Field17,
			Field21,
			Field23,
			Field40
		Into #TmpLastSentRecords
		From ArchiveDataIOGenericFMLAHistory H
		Where H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And H.mapErrorCode Is Null
			And H.mapActionCode In ('N','C')
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From ArchiveDataIOGenericFMLAHistory H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'DT'
												And H2.mapDirectionFlag = 0
												And H2.mapErrorCode Is Null
												And H2.mapActionCode In ('N','C')
												And H2.KeyField1 = H.KeyField1)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Error out records where previous record was same type
		*******************************************************************/
		Set @varLogMsg = 'Error out records where previous record was same type'

		Update D
			Set mapErrorCode = 99,
				Field50 = IsNull (Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords L
			On	L.Keyfield1 = D.Keyfield1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.KeyField3 = L.KeyField3

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Error out RTW records if an LOA Record is to be sent
		*******************************************************************/
		Set @varLogMsg = 'Error out RTW records if an LOA Record is to be sent'

		Update D
			Set mapErrorCode = 99,
				Field40 = Null,
				Field50 = IsNull (D.Field50,'') + '--' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA L
			On	L.mapJobId = D.mapJobId
			And L.mapRecordType = 'DT'
			And L.mapDirectionFlag = 0
			And	L.KeyField1 = D.KeyField1
			And	L.KeyField3 = 'LOA'
			And L.mapErrorCode Is Null
			And L.mapActionCode In ('N','C')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.KeyField3 = 'RFL'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Trailer Record Mapping
		*******************************************************************/
		Set @varLogMsg = 'Trailer Record Mapping'

		Select @key = 'T'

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
			Field2)
		Select Distinct
			@intJobID,													-- mapJobID
			@intJobRunLogID,											-- mapJobRunLogID
			0,															-- mapDirectionFlag
			3,															-- mapSystemID
			@intClientID,												-- mapClientID
			'T',														-- mapRecordType
			NULL,														-- mapActionCode
			NULL,														-- mapErrorCode
			@key,														-- KeyField1
			@key,														-- KeyField2
			@key,														-- KeyField3
			'T',														-- RecordType
			Count (*)													-- REcord Count
		From DataIOGenericFMLA
		Where mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And mapActionCode iN ('N','C')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
	   Select @varSPName = OBJECT_NAME(@@PROCID)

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
