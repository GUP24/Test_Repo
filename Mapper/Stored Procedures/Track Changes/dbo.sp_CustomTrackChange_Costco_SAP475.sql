Create Procedure stage.sp_CustomTrackChange_Costco_SAP475 (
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

	Set @varStoredProc = 'sp_CustomTrackChange_Costco_SAP475'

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
		Build Sent Leaves List
		*************************************************************************/	
		Set  @varLogMsg = 'Build Sent Leaves List'

		Select Distinct KeyField1, Field9
		Into #SentLeaves
		From ArchiveDataIOGenericFMLAHistory H
		Where mapJobID = @intJobID 
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
--			And mapErrorCode Is Null
			And IsNull (mapErrorCode,'10') = 10
			And mapActionCode In ('N','C')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Build Sent RTW Dates
		*************************************************************************/	
		Set  @varLogMsg = 'Build Sent RTW Dates'

		Select Distinct
--			KeyField1 As EventId,
			Field2,
			Cast (Stuff (stuff(Field27,3,0,'/'),6,0,'/') As Date) As 'RTWDate',
			Max (mapArchiveBeginDate) As WriteDate
		Into #TmpRTW
		From ArchiveDataIOGenericFMLAHistory
		Where	mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And Field27 Is Not Null
			And IsNull(mapErrorCode,10) = '10'
			And mapActionCode In ('N','C')
		Group By
			Field2,
			Cast (Stuff (stuff(Field27,3,0,'/'),6,0,'/') As Date)
			
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Build List of last sent records
		*************************************************************************/	
		Set  @varLogMsg = 'Build List of last sent records'

		Select Distinct
			H.KeyField1,
			H.KeyField2,
			H.KeyField3,
			H.mapErrorCode,
			H.mapJobRunLogId,
			Field1,
			Field2,
			Field3,
			Field4,
			Field5,
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field13,
			Field27,
			Field28,
			Field30,
			Field32,
			Field49
		Into #TmpLastSentRecords
		From ArchiveDataIOGenericFMLAHistory H
		Where H.mapJobID = @intJobID
			And H.mapRecordType = 'DT'
			And H.mapDirectionFlag = 0
			And IsNull (H.mapErrorCode,'10') = 10
			And H.mapActionCode In ('N','C')
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From ArchiveDataIOGenericFMLAHistory H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'DT'
												And H2.mapDirectionFlag = 0
												And IsNull (H2.mapErrorCode,'10') = 10
												And H2.mapActionCode In ('N','C')
												And H2.KeyField1 = H.KeyField1)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)

		Create Index Idx1 On #TmpLastSentRecords (Keyfield1)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Build List of last sent Changes records
		*************************************************************************/	
		Set  @varLogMsg = 'Build List of last sent Changes records'

		Select Distinct
			H.KeyField1,
			H.KeyField2,
			H.KeyField3,
			H.mapErrorCode,
			H.mapJobRunLogId,
			Field1,
			Field2,
			Field3,
			Field4,
			Field5,
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field11,
			Field13,
			Field27,
			Field28,
			Field30,
			Field32
		Into #TmpLastSentRecordsChanges
		From ArchiveDataIOGenericFMLAHistory H
		Where H.mapJobID = @intJobID
			And H.mapRecordType = 'DC'
			And H.mapDirectionFlag = 0
			And IsNull (H.mapErrorCode,'10') = 10
			And H.mapActionCode In ('N','C')
			And H.mapJobRunLogId = (Select Max (H2.mapJobRunLogId)
											From ArchiveDataIOGenericFMLAHistory H2
											Where H2.mapJobID = H.mapJobId
												And H2.mapRecordType = 'DC'
												And H2.mapDirectionFlag = 0
												And IsNull (H2.mapErrorCode,'10') = 10
												And H2.mapActionCode In ('N','C')
												And H2.KeyField1 = H.KeyField1
												And H2.Field3 = H.Field3)

		Create Index Idx1 On #TmpLastSentRecordsChanges (Keyfield1)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Save Fields prior to Track Changes Update
		*************************************************************************/	
		Set  @varLogMsg = 'Save Fields prior to Track Changes Update'

		Update D
			Set Field51 = Field1,
				Field52 = Field2,
				Field53 = Field3,
				Field54 = Field4,
				Field55 = Field5,
				Field56 = Field6,
				Field57 = Field7,
				Field58 = Field8,
				Field59 = Field9
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And IsNull (mapActionCode,'') <> 'T'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Clear Field50 on T records
		*************************************************************************/	
		Set  @varLogMsg = 'Clear Field50 on T records'

		Update D
			Set mapErrorCode = Case When mapErrorCode = 98 Then Null Else mapErrorCode End,
				Field49 = Null,
				Field50 = Null
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType In ('DC','DT')
			And D.mapDirectionFlag = 0
			And mapActionCode = 'T'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Update Action Code on Change Records
		*************************************************************************/	
		Set  @varLogMsg = 'Update Action Code on Change Records'

		Update D
			Set mapActionCode = 'C'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field49 Like 'Change File - %'
			And mapActionCode Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Report C rows for Locations that are now active
		*************************************************************************/	
		Set  @varLogMsg = 'Report C rows for Locations that are now active'
		Set  @varStep = 'Report C rows for Locations that are now active'

		Update D
			Set mapActionCode = 'C',
				Field9 = 'C',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField1 = D.KeyField1
			And D2.Field32 Is Null
			And D2.Field13 = D2.Field3
			And D2.Field9 = 'C'
		Inner Join #TmpLastSentRecords TLS
			On	TLS.KeyField1 = D.KeyField1
			And	TLS.Field49 = 'Invalid Location'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And IsNull (D.mapActionCode,'') <> 'T'
			And D.Field13 = D.Field3
			And D.Field32 Is Not Null
			And D.Field11 = 'O'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Report Leaves the were shorter than 5 days but are now longer
		*************************************************************************/	
		Set  @varLogMsg = 'Report Leaves the were shorter than 5 days but are now longer'
		Set  @varStep = 'Leaves shorter than 5 days but now longer'

		Update D
			Set mapActionCode = 'C',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField1 = D.KeyField1
			And D2.Field5 = D.Field5
			And D2.Field28 = 1
		Left Join #TmpLastSentRecords L
			On	L.KeyField1 = D.KeyField1
			And	L.Field9 = 'C'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode Is Null
			And	D.Field28 Is Null
			And L.KeyField1 Is Null
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark C rows following a D row as change if the begin date is the same
		*************************************************************************/	
		Set  @varLogMsg = 'Mark C rows following a D row as change if the begin date is the same'
		Set  @varStep = 'C rows after a D row if same begin date'

		Update D
			Set mapActionCode = 'C',
				Field9 = 'C',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords D2
			On	D2.KeyField1 = D.KeyField1
			And	D2.Field10 <> 'CANCELLED'
			And D2.Field9 = 'D'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And IsNull (D.mapActionCode,'') <> 'T'
			And D.Field5 = D2.Field5
			And	D.Field10 <> 'CANCELLED'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Cancelled Leaves that have never been sent
		*************************************************************************/	

		Set  @varLogMsg = 'Error out Cancelled Leaves that have never been sent'
		Set  @varStep = 'Error out Cancelled Unsent Leaves'

		Update D
			Set mapErrorCode = '95',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'N'
			And	D.Field10 = 'CANCELLED'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark records that change to Cancelled as Change
		*************************************************************************/	
		Set  @varLogMsg = 'Mark records that change to Cancelled as Change'
		Set  @varStep = 'Changed to Cancelled as Change'

		Update D
			Set mapActionCode = 'C',
--				Field5 = D2.Field5,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
--		Inner Join #TmpLastSentRecords D2
--			On	D2.KeyField1 = D.KeyField1
--			And	D2.mapErrorCode Is Null
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode Is Null
			And	D.Field10 = 'CANCELLED'
			And D2.Field10 <> 'CANCELLED'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark records that change from Cancelled as Change
		*************************************************************************/	
		Set  @varLogMsg = 'Mark records that change From Cancelled as Change'
		Set  @varStep = 'Changed From Cancelled as Change'

		Update D
			Set mapActionCode = 'C',
				Field9 = 'C',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And	D2.KeyField1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode Is Null
			And	D2.Field10 = 'CANCELLED'
			And D.Field10 <> 'CANCELLED'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set Reason Code for Maternity that rolls to Bonding
		*************************************************************************/	
		Set  @varLogMsg = 'Set Reason Code for Maternity that rolls to Bonding'
		Set  @varStep = 'Maternity that rolls to Bonding'

		Update D
			Set Field4 = D2.Field4,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField1 = D.KeyField1
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.Field4 = '02'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field4 = '01'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set Indicator Field
		*************************************************************************/	
		Set  @varLogMsg = 'Set Indicator Field'

		Update D
			Set Field50 =	IsNull (D.Field50,'') + ';Set Indicator Field ' 
						+	Case
								When D.Field49 = 'EE Terminated' Then 'Term'
								When D.mapActionCode = 'C' And D.Field10 = 'Cancelled' Then '1'
								When D.mapActionCode = 'N' Then '2'
								When D.mapActionCode = 'C' And S.KeyField1 Is Null And D.Field10 <> 'Cancelled' Then '3'
								When D.mapActionCode = 'C' And D.Field5 <> D2.Field5  And D.Field10 <> 'Cancelled' Then '4'
								When D.mapActionCode = 'C' And D2.Field10 = 'Cancelled' And D.Field10 <> 'Cancelled' Then '6'
								When D.mapActionCode = 'C' And D.Field7 <> IsNull (D2.Field7,'') Then '5'
								When D.mapActionCode = 'C' And D.Field3 <> D2.Field3 And D.Field3 = D.Field13  And Left (D2.Field3,10) = Left (D2.Field13,10) Then '7'
								When D.mapActionCode = 'C' And S.KeyField1 Is Null Then '8'
								When D.mapActionCode = 'C' And D2.Field30 Is Not Null  Then '9'
								When D.mapActionCode = 'C' And D2.KeyField1 Is Null Then '10'
								When D.mapActionCode = 'C' And D2.Field28 = 1 And D.Field28 Is Null Then '11'
								When D.mapActionCode = 'C' Then '12'
							End,
				Field9 = Case
							When D.Field49 = 'EE Terminated' Then 'U'
							When D.mapActionCode = 'C' And D.Field10 = 'Cancelled' Then 'D'
							When D.mapActionCode = 'N' Then 'C'
							When D.mapActionCode = 'C' And S.KeyField1 Is Null  And D.Field10 <> 'Cancelled' Then 'C'
							When D.mapActionCode = 'C' And D.Field5 <> D2.Field5 And D.Field10 <> 'Cancelled'  Then 'C'
							When D.mapActionCode = 'C' And D2.Field10 = 'Cancelled' And D.Field10 <> 'Cancelled' Then 'C'
							When D.mapActionCode = 'C' And D.Field7 <> IsNull (D2.Field7,'') Then 'U'
							When D.mapActionCode = 'C' And D.Field3 <> D2.Field3 And D.Field3 = D.Field13  And Left (D2.Field3,10) = Left (D2.Field13,10) Then 'C'
							When D.mapActionCode = 'C' And D2.Field30 Is Not Null  Then 'C'
							When D.mapActionCode = 'C' And D2.KeyField1 Is Null Then 'C'
							When D.mapActionCode = 'C' And D2.Field28 = 1 And D.Field28 Is Null Then 'C'
							When D.mapActionCode = 'C' Then 'U'
						 End
		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords D2
			On D2.KeyField1 = D.KeyField1
		Left Join #SentLeaves S
			On	S.KeyField1 = D.KeyField1
			And S.Field9 = 'C'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field9 Is Null
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Save Indicator Field prior to Track Changes Update
		*************************************************************************/	
		Set  @varLogMsg = 'Save Indicator Field prior to Track Changes Update'

		Update D
			Set Field59 = Field9
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And IsNull (mapActionCode,'') <> 'T'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Send D row for rows that change to Future Dated
		*************************************************************************/	
		Set  @varLogMsg = 'Send D row for rows that change to Future Dated'
		Set  @varStep = 'D for rows changed to Future Dated'

		Update D
			Set mapActionCode = 'C',
				mapErrorCode = Null,
				Field9 = 'D',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Left Join DataIOFMLLEave L
			On	L.mapJobId = D.mapJobId
			And	L.EventId = D.KeyField1
			And L.PeriodId = IsNull (D.Field31, L.PeriodId)
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode = 'T'
			And D.Field9 <> 'D'
			And L.EventId Is Null
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Send D row for records with no current period
		*************************************************************************/	

		Set  @varLogMsg = 'Send D row for records with no current period'
		Set  @varStep = 'Send D row for records with no current period'

		Update D
			Set	mapActionCode = 'C',
				Field9 = 'D',
				mapErrorCode = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataioGenericfmla D
		Left Join (Select
					mapJobId,
					EventId,
					max (Cast (BEginDate As date)) As BeginDate,
					max (Cast (EndDate As date)) As EndDate
				From DataIOFMLLeave
				Group By
					mapJobId,
					EventId) Lv
			On	Lv.mapJobId = D.mapJobId
			And	Lv.EventId = D.KeyField1
		Inner Join #TmpLastSentRecords LS
			On LS.Keyfield1 = D.Keyfield1
			And	LS.Field9 = 'C'
		Where	D.mapjobid = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date) > IsNull (Lv.EndDate,'1900-01-01')
			And D.Field9 = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Send D row for rows that change to INT
		*************************************************************************/	
		Set  @varLogMsg = 'Send D row for rows that change to INT'
		Set  @varStep = 'D for rows changed to INT'

		Update D
			Set mapActionCode = 'C',
				mapErrorCode = Null,
				Field9 = 'D',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join DataIOFMLLEave L
			On	L.mapJobId = D.mapJobId
			And	L.EventId = D.KeyField1
			And L.PeriodId = D.Field31
			And L.PeriodTypeCode In ('INT','RED')
		Inner Join #TmpLastSentRecords D2
			On	D2.KeyField1 = D.KeyField1
			And	D2.Field9 <> 'D'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode = 'T'
			And D.Field9 <> 'D'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Future Dated End Date Rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Future Dated End Date Rows'
		Set  @varStep = 'Error out Future Dated End Date Rows'

		Update D
			Set mapErrorCode = 99,
				Field7 = Null,
				Field27 = A.Field27,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	A.KeyField1 = D.KeyField1
			And A.mapRecordType = 'DT'
			And A.mapDirectionFlag = 0
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field9 = 'U'
			And D.mapActionCode In ('N','C')
			And D.mapErrorCode Is Null
			And Cast (Stuff (stuff(D.Field7,3,0,'/'),6,0,'/') As Date) > @dRunDate

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Save Last sent RTW Date on C & D rows
		*************************************************************************/	
		Set  @varLogMsg = 'Save Last sent RTW Date on C & D rows'
		Set  @varStep = 'Save Last sent RTW Date'

		Update D
			Set Field27 = D2.Field27,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField1 = D.KeyField1
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field9 In ('C','D')
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		If a leave is less than 4 days and a prior C row has been sent then send a D row vs a U row
		*************************************************************************/	
		Set  @varLogMsg = 'If a leave is less than 4 days and a prior C row has been sent then send a D row vs a U row'
		Set  @varStep = 'D row for leave less than 4 days'

		Update D
			Set Field9 = 'D',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Left Join #TmpRTW RTW
			On RTW.Field2 = D.Field2
			And RTW.RTWDate = (Select Max (RTWDate)
								From #TmpRTW RTW2
								Where RTW2.Field2 = D.Field2
									And RTW2.RTWDate < Cast (Stuff (stuff(D.Field7,3,0,'/'),6,0,'/') As DateTime))
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field9 = 'U'
			And (	RTW.RTWDate Is Null
				 or Abs (DateDiff (dd,RTW.RTWDate,Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date))) > 1)
			And DateDiff (dd,Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As DateTime),	Cast (Stuff (stuff(D.Field7,3,0,'/'),6,0,'/') As DateTime)) < 4
			And IsNull (D.Field49,'') Not Like 'Change File - %'
			And IsNull (D.Field49,'') <> 'EE Terminated'
and d.keyfield1 <> '19202951'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Add Close record for changed Begin Date / Leave Number
		*************************************************************************/	
		Set  @varLogMsg = 'Add Close record for changed Begin Date / Leave Number'
		Set  @varStep = 'Close record for changed Begin Date or Leave Number'

		Update D
			Set Field3 = D2.Field3,
				Field4 = D2.Field4,
				Field5 = D2.Field5,
				Field6 = D2.Field6,
				Field7 = D2.Field7,
				Field8 = D2.Field8,
				Field27 = D2.Field27,
				Field9 = 'D',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords D2
			On	D2.KeyField1 = D.KeyField1
			And D2.Field9 = 'C'
		Inner Join #SentLeaves S
			On	S.KeyField1 = D.KeyField1
			And S.Field9 In ('C')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And (   D.Field5 <> D2.Field5
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
				 or (D.Field3 <> D2.Field3 And D.Field3 = D.Field13 And D.Field9 <> 'U'))
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
			And D.Field10 <> 'CANCELLED'
			And IsNull (D.Field49,'') Not Like 'Change File - %'
			And IsNull (D.Field49,'') Not Like 'EE Terminated'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Closed Leaves where no previous record has been sent
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Closed Leaves where no previous record has been sent'
		Set  @varStep = 'Error out initial Closed Leaves'

		Update D
			Set mapErrorCode = '99',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Left Join #SentLeaves D2
			On	D2.KeyField1 = D.KeyField1
			And D2.Field9 In ('C','U')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode iN ('N','C')
			And (   D.Field7 Is Not Null
				 or D.Field9 = 'D')
			And D2.KeyField1 Is Null
			And IsNull (D.Field9,'') <> 'C'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Leaves shorter than 5 days
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Leaves shorter than 5 days'
		Set  @varStep = 'Error out Leaves shorter than 5 days'
/*
		Update D
			Set mapErrorCode = '95',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords L
			On L.KeyField1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field28 = 1
			And D.Field9 = 'C'
			And Not (    IsNull (L.Field9,'') = 'U'
					 And (DateDiff (dd,Stuff (stuff(L.Field7,3,0,'/'),6,0,'/'),Stuff (stuff(D.Field5,3,0,'/'),6,0,'/'))) < 3)
			And IsNull (D.Field49,'') Not Like 'Change File - %'
*/

		Update D
			Set mapErrorCode = '95',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords L
			On L.Field2 = D.Field2
			And L.Field9 = 'U'
			And (DateDiff (dd,Stuff (stuff(L.Field7,3,0,'/'),6,0,'/'),Stuff (stuff(D.Field5,3,0,'/'),6,0,'/'))) < 3
			And (DateAdd (dd,1,Stuff (stuff(L.Field7,3,0,'/'),6,0,'/')) = Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') or l.Keyfield1 = D.KeyField1)
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field28 = 1
			And D.Field9 = 'C'
			And IsNull (D.Field49,'') Not Like 'Change File - %'
			And l.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set CIMS number to Unum Leave for reopened Takeover Leaves
		*************************************************************************/	
		Set  @varLogMsg = 'Set CIMS number to Unum Leave for reopened Takeover Leaves'
		Set  @varStep = 'Set CIMS number to Unum Leave'

		Update D
			Set Field3 = Field13,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field9 = 'C'
			And Field3 <> Field13
			And Exists (Select *
						From ArchiveDataIOGenericFMLAHistory H
						Where	H.mapJobID = D.mapJobID
							And H.mapRecordType = 'DT'
							And H.mapDirectionFlag = 0
							And H.mapErrorCode Is Null
							And H.mapActionCode In ('C','N')
							And H.KeyField1 = D.KeyField1)
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Clear new RTW Date on C rows
		*************************************************************************/	
		Set  @varLogMsg = 'Clear new RTW Date on C & D rows'
		Set  @varStep = 'Clear new RTW Date on C/D rows'

		Update D
			Set Field7 = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field9 In ('C','D')
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Save Sent RTW Date
		*************************************************************************/	
		Set  @varLogMsg = 'Save Sent RTW Date'
		Set  @varStep = 'Save Sent RTW Date'

		Update D
			Set Field27 = D2.Field27,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField1 = D.KeyField1
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D2.Field27 Is Not Null
			And D.Field27 Is Null
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Restore Prior Sent Date to Cancel Rows
		*************************************************************************/	
		Set  @varLogMsg = 'Restore Prior Sent Date to Cancel Rows'
		Set  @varStep = 'Restore Prior Sent Date to Cancel Rows'

		Update D
			Set Field27 = Replace (Convert (VarChar(10),Cast (RTW.RTWDate As Date),101),'/',''),
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Left Join #TmpRTW RTW
			On	RTW.Field2 = D.Field2
			And	RTW.WriteDate = (Select Max (RTW2.WriteDate)
								From #TmpRTW RTW2
								Where RTW2.Field2 = D.Field2
									And RTW2.RTWDaTe < Cast (Stuff (stuff(D.Field27,3,0,'/'),6,0,'/') As Date))
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field9 = 'D'
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field49 = 'Change File - Cancel Out Leave'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Set CIMS number to Unum Leave when Unum Leave Number has been sent
		*************************************************************************/	
		Set  @varLogMsg = 'Set CIMS number to Unum Leave when Unum Leave Number has been sent'
		Set  @varStep = 'Set CIMS number to Unum Leave'

		Update D
			Set Field3 = D2.Field3,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField1 = D.KeyField1
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.Field3 = D2.Field13
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field3 <> D.Field13
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out PFL rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error out PFL rows'
		Set  @varStep = 'Error out PFL rows'

		Update DT
			Set mapErrorCode = 99
		From DataIOGenericFMLA DT
		Where DT.mapJobID = @intJobID
			And DT.mapRecordType = 'DT'
			And DT.mapDirectionFlag = 0
			And DT.mapErrorCode Is Null
			And DT.mapActionCode iN ('N','C')
			And Field49 Like 'PFL Request of%'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out duplicate Cancelled records
		*************************************************************************/	
		Set  @varLogMsg = 'Error out duplicate Cancelled records'
		Set  @varStep = 'Error out duplicate Cancelled records'

		Update D
			Set mapErrorCode = '90',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords D2
			On	D2.KeyField1 = D.KeyField1
			And D2.Field9 In ('D','U')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field9 In ('D','U')
			And Not (D.Field9 = 'U' And D2.Field9 = 'U')
			And IsNull (D.Field49,'') Not Like 'Change File - %'
			and IsNull (D.Field50,'') Not like '%D for rows changed to INT%'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out New Cancelled records
		*************************************************************************/	
		Set  @varLogMsg = 'Error out New Cancelled records'
		Set  @varStep = 'Error out New Cancelled records'

		Update D
			Set mapErrorCode = '90',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field9 = 'C'
			And D.Field10 = 'CANCELLED'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out records where multiple records are for one employee
		*************************************************************************/	
		Set  @varLogMsg = 'Error out records where multiple records are for one employee'
		Set  @varStep = 'Error out multiple records for one employee'

		Select *
		Into #TmpDataIOGenericFMLADup
		From DataIOGenericFMLA D3
		Where	D3.mapJobId = @intJobID
			And D3.mapRecordType = 'DT'
			And D3.mapDirectionFlag = 0
			And D3.mapErrorCode Is Null
			And D3.mapActionCode iN ('N','C')
			And IsNull (D3.Field49,'') Not Like 'Change File - %'

		Update D
			Set mapErrorCode = '90',
				Field5 = LS.Field5,
				Field30 = '90',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Field2 = D.Field2
			And D2.KeyField1 <> D.KeyField1
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.mapActionCode In ('N','C')
			And IsNull (D2.Field49,'') Not Like 'Change File - %'
		Left Join #TmpLastSentRecords LS
			On Ls.KeyField1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.mapRecordId <> (Select Top 1 D3.mapRecordId
									From #TmpDataIOGenericFMLADup D3
									Where	D3.mapJobId = D.mapJobId
										And D3.Field2 = D.Field2
										And D3.mapRecordType = 'DT'
										And D3.mapDirectionFlag = 0
										And D3.mapErrorCode Is Null
										And D3.mapActionCode iN ('N','C')
									Order By 
									Case Field9 
										When 'U' Then 1
										When 'D' Then 2
										When 'C' Then 3
									End,
									Cast (Stuff (stuff(D3.Field5,3,0,'/'),6,0,'/') As DateTime),
									D3.Field4 Desc)
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set D row fields to last sent row
		*************************************************************************/	
		Set  @varLogMsg = 'Set D row fields to last sent row'
		Set  @varStep = 'Set D row fields to last sent row'

		Update D
			Set Field3 = D2.Field3,
				Field4 = D2.Field4,
				Field5 = D2.Field5,
				Field6 = D2.Field6,
				--Field7 = D2.Field7,
				Field8 = D2.Field8,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords D2
			On D2.KeyField1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field9 = 'D'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set U Row Leave Number to last sent row
		*************************************************************************/	
		Set  @varLogMsg = 'Set U Row Leave Number to last sent row'
		Set  @varStep = 'Set U Row Leave Number to last sent row'

		Update D
			Set Field3 = D2.Field3,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords D2
			On D2.KeyField1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field9 = 'U'
			And IsNull (D.Field49,'') Not Like 'Change File - %'
			And D.Field3 <> D2.Field3

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Save Last sent RTW Date on unsent U rows
		*************************************************************************/	
		Set  @varLogMsg = 'Save Last sent RTW Date on unsent U rows'
		Set  @varStep = 'Save Last sent RTW Date on unsent U rows'

		Update D
			Set Field27 = D2.Field27,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField1 = D.KeyField1
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field9 In ('U')
			And D.mapErrorCode Is Not Null
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Store Last Sent Indicator
		*************************************************************************/	
		Set  @varLogMsg = 'Store Last Sent Indicator'
		Set  @varStep = 'Store Last Sent Indicator'

		Update D
			Set Field9 = D2.Field9,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField1 = D.KeyField1
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And (   D.Field9 Is Null
				 or (D.mapErrorCode Is Not Null and IsNull (D.Field10,'') <> 'Cancelled'))
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out duplicate C rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Duplicate C rows'
		Set  @varStep = 'Error out Duplicate C rows'

		Update D
			Set mapErrorCode = '90',
				Field30 = '90',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords D2
			On	D2.Field2 = D.Field2
			And D2.KeyField1 <> D.KeyField1
			And	D2.Field9 = 'C'
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = D.mapJobId
			And	Ev.EVentId = D2.KeyField1
			And Not (   IsNull (Ev.OpenLeaveIndicatorCode,'') = 'C'
					And	IsNull (Ev.ClosedReasonCode,'') = 'HIST')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')
			And D.mapErrorCode Is Null
			And	D.Field9 = 'C'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out overlapping C rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error out overlapping C rows'
		Set  @varStep = 'Error out overlapping C rows'

		Update D
			Set mapErrorCode = '90',
				Field30 = '90',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords D2
			On	D2.Field2 = D.Field2
			And D2.KeyField1 <> D.KeyField1
			And	D2.Field9 = 'C'
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = D.mapJobId
			And	Ev.EVentId = D2.KeyField1
			And Not (   Ev.OpenLeaveIndicatorCode = 'C'
					And	Ev.ClosedReasonCode = 'HIST')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')
			And D.mapErrorCode Is Null
			And	D.Field9 = 'C'
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark Leaves not in Location List
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Leaves not in Location List'
		Set  @varStep = 'Mark invalid Locations'

		Update D
			Set	Field49 = Case
							When D.Field49 Is Null Then 'Invalid Location'
							Else D.Field49  + ';' + 'Invalid Location'
						End,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And (D.Field32 Is Null
			or d.keyfield1 = 16517579
			or D.Field3 = '0016517560-02')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark Change Rows Less Than 5 Days As Delete
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Change Rows Less Than 5 Days As Delete'
		Set  @varStep = 'Mark Change Rows Less Than 5 Days As Delete'

		Update DC
			Set DC.mapActionCode = Case When IsNull (A.Field10,'') Not Like 'Cancel Out Leave%' THen 'C' Else Null End,
				DC.mapErrorCode = Null,
				DC.Field10 = 'Cancel Out Leave - Less than 5 days (' + DC.KeyField3 + ')',
				Field50 = IsNull (DC.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA DC
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = DC.mapJobId
			And A.mapRecordType = DC.mapRecordType
			And A.mapDirectionFlag = DC.mapDirectionFlag
			And A.Keyfield1 = DC.Keyfield1
			And A.Keyfield2 = DC.Keyfield2
			And A.Keyfield3 = DC.Keyfield3
		Left Join DataIOGenericFMLA D2
			On	D2.mapJobId = DC.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = DC.mapDirectionFlag
			And D2.Field2 = DC.Field2
			And (   DateAdd (dd,-1,Stuff (stuff(D2.Field5,3,0,'/'),6,0,'/')) = Case When DC.Keyfield3 = 'Updated End Date' Then Stuff (stuff(DC.Field11,3,0,'/'),6,0,'/') Else Stuff (stuff(DC.Field7,3,0,'/'),6,0,'/') End
				 or DateAdd (dd,1,Stuff (stuff(D2.Field7,3,0,'/'),6,0,'/')) = Case When DC.Keyfield3 = 'Update Start Date' Then Stuff (stuff(DC.Field11,3,0,'/'),6,0,'/') Else Stuff (stuff(DC.Field5,3,0,'/'),6,0,'/') End)
			And DC.Field3 <> D2.Field3
		Where	DC.mapJobID = @intJobID
			And DC.mapRecordType = 'DC'
			And DC.mapDirectionFlag = 0
			And DC.Field10 <> 'Action Reason Code Change'
			And DC.mapActionCode In ('N','C')
			And (   (DateDiff (dd,Stuff (stuff(DC.Field11,3,0,'/'),6,0,'/'),Stuff (stuff(DC.Field7,3,0,'/'),6,0,'/')) <= 3 And DC.KeyField3 = 'Update Start Date')
				 or (DateDiff (dd,Stuff (stuff(DC.Field5,3,0,'/'),6,0,'/'),Stuff (stuff(DC.Field11,3,0,'/'),6,0,'/')) <= 3 And DC.KeyField3 = 'Updated End Date'))
			And D2.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Change Rows Less Than 5 Days
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Change Rows Less Than 5 Days'
		Set  @varStep = 'Error out Change Rows Less Than 5 Days'

		Update DC
			Set DC.mapErrorCode = 99,
				Field50 = IsNull (DC.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA DC
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = DC.mapJobId
			And A.mapRecordType = DC.mapRecordType
			And A.mapDirectionFlag = DC.mapDirectionFlag
			And A.Keyfield1 = DC.Keyfield1
			And A.Keyfield2 = DC.Keyfield2
			And A.Keyfield3 = DC.Keyfield3
		Left Join DataIOGenericFMLA D2
			On	D2.mapJobId = DC.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = DC.mapDirectionFlag
			And D2.Field2 = DC.Field2
			And DateAdd (dd,-1,Stuff (stuff(D2.Field5,3,0,'/'),6,0,'/')) = Stuff (stuff(DC.Field7,3,0,'/'),6,0,'/')
			And DC.Field3 <> D2.Field3
		Where	DC.mapJobID = @intJobID
			And DC.mapRecordType = 'DC'
			And DC.mapDirectionFlag = 0
			And DC.Field10 = 'Add new Leave Period'
			And DC.mapActionCode In ('N','C')
			And (DateDiff (dd,Stuff (stuff(DC.Field5,3,0,'/'),6,0,'/'),Stuff (stuff(DC.Field7,3,0,'/'),6,0,'/')) <= 3)
			And D2.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Restore Change Rows Less Than 5 Days With following period
		*************************************************************************/	
		Set  @varLogMsg = 'Restore Change Rows Less Than 5 Days With following period'
		Set  @varStep = 'Restore Change Rows Less Than 5 Days With following period'

		Update DC
			Set DC.mapActionCode = 'C',
				DC.mapErrorCode = Null,
				DC.Field5 = Case When DC.Keyfield3 = 'Update Start Date' Then DC.Field11 Else DC.Field5 End,
				DC.Field7 = Case When DC.Keyfield3 = 'Updated End Date' Then DC.Field11 Else DC.Field7 End,
				DC.Field10 = 'Restore Leave Consecutive time more than 5 days',
				DC.Field11= Null,
				Field50 = IsNull (DC.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA DC
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = DC.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = DC.mapDirectionFlag
			And D2.Field2 = DC.Field2
			And (   DateAdd (dd,-1,Stuff (stuff(D2.Field5,3,0,'/'),6,0,'/')) = Case When DC.Keyfield3 = 'Updated End Date' Then Stuff (stuff(DC.Field11,3,0,'/'),6,0,'/') Else Stuff (stuff(DC.Field7,3,0,'/'),6,0,'/') End
				 or DateAdd (dd,1,Stuff (stuff(D2.Field7,3,0,'/'),6,0,'/')) = Case When DC.Keyfield3 = 'Update Start Date' Then Stuff (stuff(DC.Field11,3,0,'/'),6,0,'/') Else Stuff (stuff(DC.Field5,3,0,'/'),6,0,'/') End)
			And DC.Field3 <> D2.Field3
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = DC.mapJobId
			And A.mapRecordType = 'DC'
			And A.mapDirectionFlag = DC.mapDirectionFlag
			And A.KeyField1 = DC.KeyField1 
			And A.KeyField2 = DC.KeyField2
			And A.KeyField3 = DC.KeyField3 
			And A.Field10 Like 'Cancel Out Leave - Less than 5 days%'
		Where	DC.mapJobID = @intJobID
			And DC.mapRecordType = 'DC'
			And DC.mapDirectionFlag = 0
			And DC.Field10 <> 'Action Reason Code Change'
			And (   (DateDiff (dd,Stuff (stuff(DC.Field11,3,0,'/'),6,0,'/'),Stuff (stuff(DC.Field7,3,0,'/'),6,0,'/')) <= 3 And DC.KeyField3 = 'Update Start Date')
				 or (DateDiff (dd,Stuff (stuff(DC.Field5,3,0,'/'),6,0,'/'),Stuff (stuff(DC.Field11,3,0,'/'),6,0,'/')) <= 3 And DC.KeyField3 = 'Updated End Date'))
			And DC.Field10 In ('Update Start Date','Update End Date')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Remove Update following Leave Restore
		*************************************************************************/	
		Set  @varLogMsg = 'Remove Update following Leave Restore'
		Set  @varStep = 'Remove Update following Leave Restore'

		Update DC
			Set DC.mapActionCode = Null,
				Field50 = IsNull (DC.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA DC
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = DC.mapJobId
			And A.mapRecordType = 'DC'
			And A.mapDirectionFlag = DC.mapDirectionFlag
			And A.KeyField1 = DC.KeyField1 
			And A.KeyField2 = DC.KeyField2
			And A.KeyField3 = DC.KeyField3 
			And A.Field10 = 'Restore Leave Consecutive time more than 5 days'
		Where	DC.mapJobID = @intJobID
			And DC.mapRecordType = 'DC'
			And DC.mapDirectionFlag = 0
			And DC.Field10 <> 'Action Reason Code Change'
			And (   (DateDiff (dd,Stuff (stuff(DC.Field11,3,0,'/'),6,0,'/'),Stuff (stuff(DC.Field7,3,0,'/'),6,0,'/')) <= 3 And DC.KeyField3 = 'Update Start Date')
				 or (DateDiff (dd,Stuff (stuff(DC.Field5,3,0,'/'),6,0,'/'),Stuff (stuff(DC.Field11,3,0,'/'),6,0,'/')) <= 3 And DC.KeyField3 = 'Updated End Date'))
			And DC.Field10 In ('Update Start Date','Update End Date')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Mark Leaves where End Date Prior to Last Sent End Date
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Leaves where End Date Prior to Last Sent End Date'
		Set  @varStep = 'Mark Leaves where End Date Prior to Last Sent End Date'

		Update D
			Set Field49 = Case
							When D.Field49 Is Null Then 'End Date Prior to Last Sent End Date'
							Else D.Field49  + ';' + 'End Date Prior to Last Sent End Date'
						End,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And LS.Field9 = 'U'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field9 = 'U'
			And Cast (Stuff (Stuff (D.Field7,3,0,'/'),6,0,'/') As DateTime) < Cast (Stuff (Stuff(LS.Field7,3,0,'/'),6,0,'/') As DateTime)
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Remove Unchanged Records
		*************************************************************************/	
		Set  @varLogMsg = 'Remove Unchanged Records'
		Set  @varStep = 'Remove Unchanged Records'

		Update D
			Set mapActionCode = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords D2
			On	D2.KeyField1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And IsNull (D.mapErrorCode,10) = 10
			And D.mapActionCode iN ('N','C')
			And IsNull(D.Field1,'') = IsNull(D2.Field1,'')
			And IsNull(D.Field2,'') = IsNull(D2.Field2,'')
			And IsNull(D.Field13,'') = IsNull(D2.Field13,'')
			And IsNull(D.Field4,'') = IsNull(D2.Field4,'')
			And IsNull(D.Field5,'') = IsNull(D2.Field5,'')
			And IsNull(D.Field6,'') = IsNull(D2.Field6,'')
			And IsNull(D.Field7,'') = IsNull(D2.Field7,'')
			And IsNull(D.Field8,'') = IsNull(D2.Field8,'')
			And IsNull(D.Field9,'') = IsNull(D2.Field9,'')
			And IsNull (D.Field49,'') Not Like 'Change File%'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out D Row Changes File
		*************************************************************************/	
		Set  @varLogMsg = 'Error out D Row Changes File'
		Set  @varStep = 'Error out D Row Changes File'

		Update DT
			Set mapErrorCode = 99,
				Field50 = IsNull (DT.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA DT
		Inner Join  #TmpLastSentRecords LS
			On	LS.KeyField1 = DT.KeyField1
			And LS.Field9 = 'D'
		Where DT.mapJobID = @intJobID
			And DT.mapRecordType = 'DC'
			And DT.mapDirectionFlag = 0
			And DT.mapErrorCode Is Null
			And DT.mapActionCode iN ('N','C')
			And DT.KeyField1 = DT.KeyField2 --Ignore Prior Period Changes

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Update Linked Periods
		*************************************************************************/	
		Set  @varLogMsg = 'Update Linked Periods'
		Set  @varStep = 'Update Linked Periods'

		Update D
			Set Field63 =	Case 
								When	D.Field9 = 'C' 
									And D.mapActionCode In ('N','C')
									And D.mapErrorCode Is Null Then IsNull (A.Field63,0) + 1
								Else IsNull (A.Field63,1)
							End,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.mapRecordType = 'DT'
			And A.mapDirectionFlag = 0
			And	A.KeyField1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field63 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Changes File With Cancel Row
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Changes File With Cancel Row'
		Set  @varStep = 'Error out Changes File With Cancel Row'

		Update D
			Set D.mapErrorCode = 99,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA DC
			On	DC.mapJobID = D.mapJobID 
			And DC.mapRecordType = D.mapRecordType 
			And DC.mapDirectionFlag =D.mapDirectionFlag
			And DC.mapErrorCode Is Null
			And DC.mapActionCode iN ('N','C')
			And DC.KeyField1 = D.Keyfield1
			And DC.KeyField3 = 'Cancel Out Leave'
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'DC'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode iN ('N','C')
			And D.KeyField3 <> 'Cancel Out Leave'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		Send D row for rows with all cancelled Periods
		*************************************************************************/	
		Set  @varLogMsg = 'Send D row for rows with all cancelled Periods'
		Set  @varStep = 'Send D row for rows with all cancelled Periods'

		Update D
			Set mapActionCode = 'C',
				Field2 = LS.Field2,
				Field3 = LS.Field3,
				Field4 = LS.Field4,
				Field5 = LS.Field5,
				Field6 = LS.Field6,
				Field7 = LS.Field7,
				Field8 = LS.Field8,
				Field9 = 'D',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner join #TmpLastSentRecords LS
			On LS.KeYField1= D.Keyfield1
			And LS.Field9 = 'C'
		Left Join DataIOFMLLeave Lv
			On	Lv.mapJobId = D.mapJobId
			And	LV.EventId = D.KeyField1
			And Lv.PeriodTypeCode = 'Full'
			And Lv.CurrentStatus <> 'Cancelled'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And Lv.EventId Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		Don't send Cancelled Leave Rows if not open
		*************************************************************************/	
		Set  @varLogMsg = 'Hold Cancelled Leave Rows if not open'
		Set  @varStep = 'Hold Cancelled Leave Rows if not open'

		Update D
			Set mapActionCode = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner join #TmpLastSentRecords LS
			On LS.KeYField1= D.Keyfield1
			And LS.Field9 = 'D'
		Left Join DataIOFMLLeave Lv
			On	Lv.mapJobId = D.mapJobId
			And	LV.EventId = D.KeyField1
			And Lv.PeriodTypeCode = 'Full'
			And Lv.CurrentStatus <> 'Cancelled'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And Lv.EventId Is Null
			And D.mapActionCode In ('N','C')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Remove Unchanged Manual File Records
		*************************************************************************/	
		Set  @varLogMsg = 'Remove Unchanged Manual File Records'

		Update D
			Set D.mapActionCode = Null
		From DataIOGenericFMLA D
		Left Join  DataIOGenericFMLA DC
			On	DC.mapJobID = @intJobID
			And DC.mapRecordType = 'DC'
			And DC.mapDirectionFlag = 0
			And DC.mapErrorCode Is Null
			And DC.mapActionCode iN ('N','C')
			And DC.KeyField1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And IsNull (D.mapErrorCode,10) = 10
			And D.mapActionCode iN ('N','C')
			And D.Field49 Like 'Change File%'
			And DC.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Remove Unchanged Detail Records
		*************************************************************************/	
		Set  @varLogMsg = 'Remove Unchanged Detail Records'
		Set  @varStep = 'Remove Unchanged Detail Records'

		Update D
			Set D.mapErrorCode = 99,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLAHistory HC
			On	HC.mapJobID = @intJobID
			And HC.mapRecordType = 'DT'
			And HC.mapDirectionFlag = 0
			And HC.mapErrorCode Is Null
			And HC.mapActionCode In ('N','C')
			And HC.KeyField1 = D.KeyField1
			And HC.KeyField2 = D.KeyField2
			And HC.KeyField3 = D.KeyField3
			And IsNull (HC.Field1,'') = IsNull (D.Field1,'')
			And IsNull (HC.Field2,'') = IsNull (D.Field2,'')
			And IsNull (HC.Field3,'') = IsNull (D.Field3,'')
			And IsNull (HC.Field4,'') = IsNull (D.Field4,'')
			And IsNull (HC.Field5,'') = IsNull (D.Field5,'')
			And IsNull (HC.Field6,'') = IsNull (D.Field6,'')
			And IsNull (HC.Field7,'') = IsNull (D.Field7,'')
			And IsNull (HC.Field8,'') = IsNull (D.Field8,'')
			And IsNull (HC.Field9,'') = IsNull (D.Field9,'')
		Left Join ArchiveDataIOGenericFMLAHistory HD
			On	HD.mapJobID = @intJobID
			And HD.mapRecordType = 'DT'
			And HD.mapDirectionFlag = 0
			And HD.mapErrorCode Is Null
			And HD.mapActionCode In ('N','C')
			And HD.KeyField1 = HC.KeyField1
			And HD.KeyField2 = HC.KeyField2
			And HD.KeyField3 = HC.KeyField3
			And IsNull (HD.Field1,'') = IsNull (HC.Field1,'')
			And IsNull (HD.Field2,'') = IsNull (HC.Field2,'')
			And IsNull (HD.Field3,'') = IsNull (HC.Field3,'')
			And IsNull (HD.Field4,'') = IsNull (HC.Field4,'')
			And IsNull (HD.Field5,'') = IsNull (HC.Field5,'')
			And IsNull (HD.Field6,'') = IsNull (HC.Field6,'')
			And IsNull (HD.Field7,'') = IsNull (HC.Field7,'')
			And IsNull (HD.Field8,'') = IsNull (HC.Field8,'')
			And IsNull (HD.Field9,'') = 'D'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode iN ('N','C')
			And D.Field49 Not Like 'Change File%'
			And D.Field9 = 'C'
			And HD.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Store EmployeeTypeCode for C rows
		*************************************************************************/	
		Set  @varLogMsg = 'Store EmployeeTypeCode for C rows'
		Set  @varStep = 'Store EmployeeTypeCode for C rows'

		Update D
			Set Field14 = Field15
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And IsNull (D.mapErrorCode,10) = 10
			And D.mapActionCode iN ('N','C')
			And D.Field9 = 'C'
			And D.Field15 Is Not Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Delete Duplicate Daily rows
		*************************************************************************/	
		Set  @varLogMsg = 'Delete Duplicate Daily rows'
		Set  @varStep = 'Delete Duplicate Daily rows'

		Update D
			Set mapErrorCode = 99,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecordsChanges LS
			On	LS.Keyfield1 = D.Keyfield1
			And	LS.Field3 = D.Field3
			And (	LS.Field10 Like 'Add New%'
				 or LS.Field10 Like 'Replace Cancelled Leave%')
			And Ls.Field5 = D.Field5
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And d.Field9 <> 'D'
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Delete Duplicate Changes rows
		*************************************************************************/	
		Set  @varLogMsg = 'Delete Duplicate Changes rows'
		Set  @varStep = 'Delete Duplicate Changes rows'

		Update D
			Set mapErrorCode = 99,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataioGenericfmla D
/*
		Inner Join #TmpLastSentRecords LS
			On	LS.Keyfield1 = D.Keyfield1
			And	LS.Field3 = D.Field3
			And LS.Field9 <> 'D'
		Where	D.mapJobID = @intJobID
					And D.mapRecordType = 'DC'
					And D.mapDirectionFlag = 0
					And D.mapErrorCode Is Null
					And D.mapActionCode In ('N','C')
					And D.Field10 = 'Add New Leave Period'
					And Ls.Field5 = D.Field5
*/
		Left Join #TmpLastSentRecords LS
			On	LS.Keyfield1 = D.Keyfield1
			And	LS.Field3 = D.Field3
			And LS.Field9 <> 'D'
		Left Join #TmpLastSentRecordsChanges LSC
			On	LSC.Keyfield1 = D.Keyfield1
			And	LSC.Field3 = D.Field3
			And LSC.KeyField3 In ('Add new Leave Period','Cancel Out Leave','Cancel Out Leave - Less than 5 days','Update Start Date')
		Where	D.mapJobID = @intJobID
					And D.mapRecordType = 'DC'
					And D.mapDirectionFlag = 0
					And D.mapErrorCode Is Null
					And D.mapActionCode In ('N','C')
					And D.Field10 = 'Add New Leave Period'
					And (   (LS.Field5 = D.Field5 And LSC.KeyField1 Is Null)
						 or (LSC.Field11 = D.Field5 And LSC.KeyField3 = 'Update Start Date')
						 or (LSC.Field5 = D.Field5 And LSC.KeyField3 <> 'Update Start Date'))

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Store End Date on Termed Rows
		*************************************************************************/	
		Set  @varLogMsg = 'Store End Date on Termed Rows'
		Set  @varStep = 'Store End Date on Termed Rows'

		Select EmployeeID
		Into #t
		From (Select
				*,
				Row_Number () Over (Partition By TaxpayerID Order By LoadRecordCreateTimestamp Desc) as RN 
				From tcsIndividualInfo 
				Where mapjobid = @intJobID) I 
		Where I.RN = 1

		Select
			TCSDemo.TaxpayerID,
			EmployTerminationDate As EmploymentTerminationDate
		Into #TmpTerm
		From tcsIndividualInfo TCSDemo
		Inner Join #t t
			On	t.EmployeeID = TCSDemo.EmployeeID
		Where	TCSDemo.mapJobID = @intJobID
			And Cast (TCSDEmo.EmployTerminationDate As Date) < @drunDate

		Update D
			Set	mapActionCode = 'C',
				mapErrorCode = Null,
				Field7 = Replace (Convert (VarChar(10),Coalesce (Lv.EndDate, DateAdd (dd,-1,TCSDemo.EmploymentTerminationDate), Lv.BeginDate),101),'/',''),
				Field9 = 'U',
				Field27 = Replace (Convert (VarChar(10),Coalesce (Lv.EndDate, DateAdd (dd,-1,TCSDemo.EmploymentTerminationDate), Lv.BeginDate),101),'/',''),
				Field31 = Null,
--				Field49 =  'Employee Termination',
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords TLS
			On	TLS.KeyField1 = D.KeyField1
			And	TLS.Field9 = 'C'
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId = D.mapJobId
			And	EV.EventId = D.KeyField1
		Inner Join (Select
						Lv.EventId,
						Min (Cast (Lv.BeginDate As Date)) As BeginDate,
						Max (Cast (Case When Lv.EndDate Not like '300%' then Lv.EndDate End As Date)) As EndDate
					From DataioFMLLeave Lv
					Inner Join  DataIOGenericFMLA D
						On	D.mapJobID = @intJobID
						And D.mapRecordType = 'DT'
						And D.mapDirectionFlag = 0
						And D.Keyfield1 = Lv.EventId
					Where Lv.mapJobId = @intJobID
						And Lv.PeriodTypeCode = 'FULL'
						And Cast (Lv.BeginDate As date) >= Cast (IsNull (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/'),'1900-01-01') As Date)
					Group By EventId) Lv
			On Lv.EventId = Ev.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Ev.mapJobID
			And Emp.PartyId = Ev.EmployeePartyID
		Left Join #TmpTerm TCSDemo
			On	TCSDemo.TaxpayerID = Emp.TaxPayerID
		Left Join ArchiveDataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And	D2.KeyField1 = D.KeyField1
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode = 'T'
			And (	(Ev.OpenLeaveIndicatorCode = 'C' And CompleteClosedReasonCode = 'Employee Termination')
				or TCSDemo.EmploymentTerminationDate Is Not Null)
			And IsNull (D.Field49,'') Not Like 'Change File - %'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Future Dated End Date Rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Termed Leaves not following a C row'
		Set  @varStep = 'Error out Termed Leaves not following a C row'
		
		Update D
			Set mapErrorCode = 99,
				Field27 = A.Field27,
				Field50 = IsNull (D.Field50,'') + ';' + @varStep
		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords D2
			On	D2.KeyField1 = D.KeyField1
			And D2.Field9 In ('C')
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	A.KeyField1 = D.KeyField1
			And A.mapRecordType = 'DT'
			And A.mapDirectionFlag = 0
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode iN ('N','C')
			And D.Field9 = 'U'
			And IsNull (D.Field49,'') = 'EE Terminated'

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