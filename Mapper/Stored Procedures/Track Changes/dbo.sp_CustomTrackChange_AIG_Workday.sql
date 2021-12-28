Create Procedure stage.sp_CustomTrackChange_AIG_Workday (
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

Authors : Sean Macklin	28-Mar-2019

History	:

Notes	:

*******************************************************************/

	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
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

	   Select @varSPName = OBJECT_NAME(@@PROCID)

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
		Set @vcRegValue = Null

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Build List of last sent records
		*************************************************************************/	
		Set  @varLogMsg = 'Build List of last sent records'

		Select Distinct
			H.KeyField1,
			H.KeyField2,
			H.KeyField3,
			H.mapJobRunLogId,
			H.Field1 As RecordType,
			H.Field2 As EmployeeID,
			H.Field3 As EmployeeName,
			H.Field4 As SocialSecurityNumber,
			H.Field5 As OriginalLeaveStartDate,
			H.Field6 As ActionCode,
			H.Field7 As ActionReasonCode,
			H.Field8 As ExpectedReturnToWorkDate,
			H.Field9 As ActualReturnToWorkDate,
			H.Field10 As CorrectionIndicator,
			H.Field11 As CancellationIndicator,
			H.Field12 As ActionReasonEffectiveDate,
			H.Field13 As CaseNumber,
			H.Field14 As CategoryMinor,
			H.Field15 As OriginalStartDate,
			H.Field16 As WorkState,
			H.Field20 As ClaimorLeave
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
												And H2.KeyField1 = H.KeyField1
												And H2.KeyField2 = H.KeyField2
												And H2.KeyField3 = H.KeyField3)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Remove records created in track changes
		*************************************************************************/	
		Set  @varLogMsg = 'Remove records created in track changes'

		Delete
		From DataIOGenericFMLA
		Where	mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And KeyField3 Like '%TC%'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Clear Field50 on T records
		*************************************************************************/	
		Set  @varLogMsg = 'Clear Field50 on T records'

		Update D
			Set Field50 = Null
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And mapActionCode = 'T'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Mark Rows that change Period as Change not New
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Rows that change Period as Change not New'

		Select D.KeyField1,
			   D.KeyField2,
			   D.KeyField3,
			   D2.KeyField1 As NewKeyField1
		Into #TmpChangeRows
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Field13 = D.Field13
			And D2.KeyField2 = D.KeyField2
			And D2.KeyField3 = D.KeyField3
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.Field11 = 'N'
			And D2.Field20 = 'L'
			And D2.mapActionCode = 'N'
		Inner Join #TmpLastSentRecords TLS
			On	TLS.KeyField1 = D.KeyField1
			And TLS.KeyField2 = D.KeyField2
			And TLS.KeyField3 = D.KeyField3
			And TLS.CancellationIndicator = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field11 = 'N'
			And D.Field20 = 'L'
			And D.Keyfield3 Not Like 'PFL%'
			And D.mapActionCode = 'T'

		Update TLS
			Set TLS.KeyField1 = CR.NewKeyField1
		From #TmpLastSentRecords TLS
		Inner Join #TmpChangeRows CR
			On	TLS.Keyfield1 = CR.KeyField1
			And	TLS.Keyfield2 = CR.KeyField2
			And	TLS.Keyfield3 = CR.KeyField3

		Update D
			Set D.KeyField1 = CR.NewKeyField1
		From ArchiveDataIOGenericFMLA D
		Inner Join #TmpChangeRows CR
			On	D.Keyfield1 = CR.KeyField1
			And	D.Keyfield2 = CR.KeyField2
			And	D.Keyfield3 = CR.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out New Cancelled records - Leaves
		*************************************************************************/	
		Set  @varLogMsg = 'Error out New Cancelled records - Leaves'

		Update D
			Set mapErrorCode = '99',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And field11 = 'Y'
			And mapACtionCode = 'N'
			And Field20 = 'L'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out New Cancelled records - Claims
		*************************************************************************/	
		Set  @varLogMsg = 'Error out New Cancelled records - Claims'

		Update D
			Set mapErrorCode = '99',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And field11 = 'Y'
			And mapACtionCode = 'N'
			And Field20 = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out New STP RFL rows
		*************************************************************************/	
		Set  @varLogMsg = 'Error out New STP RFL rows'

		Update D
			Set mapErrorCode = '99',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords LS
			On	LS.KeyField1 = D.KeyField1
			And	LS.KeyField2 = 'LOA'
			And	LS.KeyField3 = 'STP'
			And LS.CancellationIndicator = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.KeyField2 = 'LOA'
			And D.KeyField3 = 'STP'
			And D.Field6 = 'RFL'
			And LS.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error Out Cancel Rows where other row for same period exists
		*************************************************************************/	
		Set  @varLogMsg = 'Error Out Cancel Rows where other row for same period exists'

		Update D
			Set mapErrorCode = 99,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.KeyField1 <> D.KeyField1
			And D2.Field13 = D.Field13
			And D2.Field5 = D.Field5
			And D2.Field7 = D.Field7
			And D2.Field12 = D.Field12
			And D2.Field11 = 'N'
			And D2.Field20 = 'L'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field20 = 'L'
			And D.Field7 Not In ('UNX','STP')
			And D.Field11 = 'Y'
			And D.mapActionCode In ('N','C')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/****************************************
		/*************************************************************************
		Error out RFL UNX rows if Confirmed RTW Exists
		*************************************************************************/	
		Set  @varLogMsg = 'Error out RFL UNX rows if Confirmed RTW Exists'

		Update D
			Set mapErrorCode = 99,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = 'RFL'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.Field9 Is Not Null
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.KeyField2 = 'RFL'
			And D.Field7 = 'UNX'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
****************************************/
		/*************************************************************************
		Error out UNX rows if Expected RTW is blank
		*************************************************************************/	
		Set  @varLogMsg = 'Error out UNX rows if Expected RTW is blank'

		Update D
			Set mapErrorCode = 99,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Field7 = 'UNX'
			And D.Field11 = 'N'
			And D.Field8 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*
		/*************************************************************************
		Error out FML records for same period as Claim
		*************************************************************************/	
		Set  @varLogMsg = 'Error out FML records for same period as Claim'

		Update D
			Set mapActionCode =  Case When TLS.Keyfield1 Is Not Null Then 'C' Else D.mapActionCode End,
				mapErrorCode = Case When TLS.Keyfield1 Is Null Then 99 Else Null End,
				Field11 = Case When TLS.Keyfield1 Is Not Null Then 'Y' Else D.Field11 End,
				Field24 = 'Y',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.KeyField2 = 'PLA'
			And D2.keyfield3 In ('S00','S80')
			And D2.Field2 = D.Field2
			And ABS (DateDiff (day,Stuff (Stuff(D.Field5,3,0,'/'),6,0,'/'),Stuff (Stuff(D2.Field5,3,0,'/'),6,0,'/'))) < 7
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And IsNull (D2.mapActionCode,'') <> 'T'
			And D2.Field20 = 'C'
			And D2.mapErrorCode Is Null
			And D2.Field11 = 'N'
		Left Join #TmpLastSentRecords TLS
			On	TLS.Keyfield1 = D.Keyfield1
			And	TLS.Keyfield2 = D.Keyfield2
			And	TLS.Keyfield3 = D.Keyfield3
			And TLS.CancellationIndicator = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.KeyField3 <> 'WRC'
			And D.Field20 = 'L'
			And D.KeyField3 <> 'MAT'
			And (   D.mapActionCode In ('N','C')
				 or TLS.KeyField1 Is Not Null)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
*/

		/*************************************************************************
		Error out UNX and RFL Records with no prior row sent
		*************************************************************************/	
		Set  @varLogMsg = 'Error out UNX and RFL Records with no prior row sent'

		Update D
			Set mapErrorCode = '90',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Left Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.KeyField1 = D.KeyField1
			And D2.KeyField2 <> 'RFL'
			And D2.Field7 <> 'UNX'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapActionCode In ('N','C')
			And D2.mapErrorCode Is Null
		Left Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 <> 'RFL'
			And H.ActionReasonCode <> 'UNX'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And H.Keyfield1 Is Null
			And D2.Keyfield1 Is Null
--			And (  H.KeyField2 = 'RFL'
--				or H.ActionReasonCode <> 'UNX')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Set LOA UNX row to Cancelled if no gap in time
		*************************************************************************/	
		Set  @varLogMsg = 'Set LOA UNX row to Cancelled if no gap in time'

		Update D
			Set MapErrorCode = Case When D.mapActionCode = 'N' Then 99 Else Null End,
				mapActionCode = Case When D.mapActionCode = 'N' Then 'N' Else 'C' End,
				Field11 = 'Y',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA DRFL
			On	DRFL.mapJobId = D.mapJobId
			And DRFL.mapRecordType = 'DT'
			And DRFL.mapDirectionFlag = 0
			And DRFL.KeyField1 = D.KeyField1
			And DRFL.KeyField2 = 'LOA'
			And DRFL.Field7 = 'UNX'
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.Field2 = D.Field2
			And D2.KeyField1 <> D.KeyField1
			And D2.KeyField2 In ('LOA','PLA')
			aND D2.Field7 <> 'UNX'
			And D2.Field12 = DRFL.Field12
--			And Abs (DateDiff (dd,Cast (Stuff (stuff(DRFL.Field12,3,0,'/'),6,0,'/') As Date),Cast (Stuff (stuff(D2.Field12,3,0,'/'),6,0,'/') As Date))) <= 1
			And D2.Field11 = 'N'
			And IsNull (D2.mapActionCode,'') <> 'T'
			And D2.mapActionCode Is Null
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
And D.mapActionCode In ('N','C')
			And D.Field7 = 'UNX'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Create Cancel Rows for Leaves that have changed from FULL to INT
		*************************************************************************/	
		Set  @varLogMsg = 'Create Cancel Rows for Leaves that have changed from FULL to INT'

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
			Field4,
			Field5,
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15,
			Field16,
			Field20,
			Field23,
			Field49)
		Select
			D.mapJobID,
			D.mapJobRunLogID,
			D.mapDirectionFlag,
			D.mapSystemID,
			D.mapClientID,
			D.mapRecordType,
			'N',
			Null,
			A.KeyField1,
			A.KeyField2,
			A.KeyField3 + 'TCPFL',
			A.Field1,
			A.Field2,
			A.Field3,
			A.Field4,
			A.Field5,
			A.Field6,
			A.Field7,
			A.Field8,
			A.Field9,
			'N',
			'Y',
			A.Field12,
			A.Field13,
			A.Field14,
			Null,
			A.Field16,
			A.Field20,
			A.Field23,
			@varLogMsg
		From ArchiveDataIOGenericFmla A
		Inner Join DataIOGenericFmla D
			On	D.mapJobId = A.mapJobId
			And D.Keyfield1 = A.Keyfield1
			And D.Keyfield2 = A.Keyfield2
			And D.Keyfield3 = A.Keyfield3 + Convert (Varchar,Cast (Stuff (stuff(A.Field5,3,0,'/'),6,0,'/') As Date),112)
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
	
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Set Correction indicator
		*************************************************************************/	
		Set  @varLogMsg = 'Set Correction indicator'

		Update D
			Set Field10 = 'Y',
				Field21 = 'Y',
				Field15 = Case 
							When IsNull (D.Field5,'')  <> IsNull (A.Field5,'') Then A.Field5
							When IsNull (D.Field8,'')  <> IsNull (A.Field8,'') Then A.Field8
						  End,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.Keyfield2
			And A.Keyfield3 = D.Keyfield3
			And A.mapRecordType = 'DT'
			And A.mapErrorCode Is Null
			And A.mapDirectionFlag = 0
			And A.Field11 = 'N'
		Inner Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field11 = 'N'
			And (	IsNull (D.Field5,'')  <> IsNull (A.Field5,'') 
				or	IsNull (D.Field8,'')  <> IsNull (A.Field8,'')
				or (IsNull (D.Field9,'') <> IsNull (H.ActualReturnToWorkDate,'') And H.ActualReturnToWorkDate Is Not Null))
			And (   (D.Field9 Is Not Null And D.Keyfield2 = 'RFL')
				 or D.KeyField2 <> 'RFL')
			And D.Field7 <> 'UNX'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Set Correction indicator RFL
		*************************************************************************/	
		Set  @varLogMsg = 'Set Correction indicator RFL'

		Update D
			Set Field21 = 'Y',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.Keyfield2
			And A.Keyfield3 = D.Keyfield3
			And A.mapRecordType = 'DT'
			And A.mapErrorCode Is Null
			And A.mapDirectionFlag = 0
			And A.Field11 = 'N'
		Inner Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			aND D.Field11 = 'N'
			And (	IsNull (D.Field5,'')  <> IsNull (A.Field5,'') 
				or	IsNull (D.Field8,'')  <> IsNull (A.Field8,'') )
			And D.Field9 Is Null
			And (   D.Keyfield2 = 'RFL'
				 or D.Field7 = 'UNX')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		'Set Correction indicator Effective Date'
		*************************************************************************/	
		Set  @varLogMsg = 'Set Correction indicator Effective Date'

		Update D
			Set Field10 = 'Y',
				Field21 = 'Y',
				Field15 = A.Field12,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.Keyfield2
			And A.Keyfield3 = D.Keyfield3
			And A.mapRecordType = 'DT'
			And A.mapErrorCode Is Null
			And A.mapDirectionFlag = 0
			And A.Field11 = 'N'
		Inner Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field10 = 'N'
			And D.Field11 = 'N'
			And IsNull (D.Field12,'') <> IsNull (A.Field12,'')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Create Expected Return to Work Date Change Row
		*************************************************************************/	
		Set  @varLogMsg = 'Create Expected Return to Work Date Change Row'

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
			Field4,
			Field5,
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15,
			Field16,
			Field20,
			Field23,
			Field49)
		Select
			D.mapJobID,
			D.mapJobRunLogID,
			D.mapDirectionFlag,
			D.mapSystemID,
			D.mapClientID,
			D.mapRecordType,
			'N',
			D.mapErrorCode,
			D.KeyField1,
			D.KeyField2,
			D.KeyField3 + 'TCC',
			D.Field1,
			D.Field2,
			D.Field3,
			D.Field4,
			A.Field5,
			D.Field6,
			D.Field7,
			D.Field8,
			D.Field9,
			D.Field10,
			D.Field11,
			A.Field12,
			D.Field13,
			D.Field14,
			A.Field8,
			D.Field16,
			D.Field20,
			D.Field23,
			@varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.Keyfield2
			And A.Keyfield3 = D.Keyfield3
			And A.mapRecordType = 'DT'
			And A.mapErrorCode Is Null
			And A.mapDirectionFlag = 0
			And A.Field11 = 'N'
		Inner Join #TmpLastSentRecords TLS
			On	TLS.KeyField1 = D.KeyField1
			And TLS.KeyField2 = D.KeyField2
			And TLS.KeyField3 = D.KeyField3
			And TLS.CancellationIndicator = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field11 = 'N'
			And IsNull (D.Field5,'')  <> IsNull (A.Field5,'') 
			And IsNull (D.Field8,'')  <> IsNull (A.Field8,'')
			And D.Field6 <> 'RFL'
			And D.Field7 <> 'UNX'
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
/*
		/*************************************************************************
		Set Cancellation Indicator For Claims moved to Leave WRC
		*************************************************************************/	
		Set  @varLogMsg = 'Set Cancellation Indicator For Claims moved to Leave WRC'

		Update D
			Set mapActionCode = IsNull (D.mapActionCode,'C'),
				mapErrorCode = Case When D.mapActionCode = 'N' Then 99 Else Null End,
				Field11 = 'Y',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Field2 = D.Field2
			And ABS (DateDiff (day,Stuff (Stuff(D.Field5,3,0,'/'),6,0,'/'),Stuff (Stuff(D2.Field5,3,0,'/'),6,0,'/'))) < 7
			And D2.KeyField3 = 'WRC'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And IsNull (D2.mapActionCode,'') <> 'T'
--			And D2.Field11 = 'N'
			And D2.Field20 = 'L'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field20 = 'C'
			And IsNull (D.mapActionCode,'') <> 'T'
			And D.mapErrorCode Is Null
			And D.KeyField3 Not In ('LIS','LTA')

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
*/
		/*************************************************************************
		Set Cancellation Indicator For Leaves moved to Leave WRC
		*************************************************************************/	
		Set  @varLogMsg = 'Set Cancellation Indicator For Leaves moved to Leave WRC'

		Update D
			Set mapActionCode = IsNull (D.mapActionCode,'C'),
				Field11 = 'Y',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Field2 = D.Field2
			And D2.Field13 <> D.Field13
			And ABS (DateDiff (day,Stuff (Stuff(D.Field5,3,0,'/'),6,0,'/'),Stuff (Stuff(D2.Field5,3,0,'/'),6,0,'/'))) < 7
			And D2.KeyField3 = 'WRC'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
--			And D2.Field11 = 'N'
			And IsNull (D2.mapActionCode,'') <> 'T'
			And D2.Field20 = 'L'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field20 = 'L'
			And IsNull (D.mapActionCode,'') <> 'T'
			And D.KeyField3 <> 'WRC'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Create Cancel Row for Leaves moving to Claim
		*************************************************************************/	
		Set  @varLogMsg = 'Create Cancel Row for Leaves moving to Claim'

		Update D
			Set mapActionCode = 'C',
				mapErrorCode = Null,
				Field11 = 'Y',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Field2 = D.Field2
			And ABS (DateDiff (day,Stuff (Stuff(D.Field5,3,0,'/'),6,0,'/'),Stuff (Stuff(D2.Field5,3,0,'/'),6,0,'/'))) < 7
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.Field20 = 'C'
		Inner Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
			And H.CancellationIndicator = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field20 = 'L'
			And D.mapActionCode = 'T'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Create cancel row for RTW where RTW Date is removed
		*************************************************************************/	
		Set  @varLogMsg = 'Create cancel row for RTW or UNX where dates are changed'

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
			Field4,
			Field5,
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15,
			Field16,
			Field20,
			Field23,
			Field49)
		Select
			D.mapJobID,
			D.mapJobRunLogID,
			D.mapDirectionFlag,
			D.mapSystemID,
			D.mapClientID,
			D.mapRecordType,
			'N',
			Null,
			A.KeyField1,
			A.KeyField2,
			A.KeyField3 + 'TCR',
			A.Field1,
			A.Field2,
			A.Field3,
			A.Field4,
			A.Field5,
			A.Field6,
			A.Field7,
			A.Field8,
			A.Field9,
			'N',
			'Y',
			A.Field12,
			A.Field13,
			A.Field14,
			Null,
			A.Field16,
			A.Field20,
			A.Field23,
			@varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.Keyfield2
			And A.Keyfield3 = D.Keyfield3
			And A.mapRecordType = 'DT'
			And A.mapErrorCode Is Null
			And A.mapDirectionFlag = 0
			And (	IsNull (A.Field9,'') <> IsNull (D.Field9,'')
				 or	IsNull (A.Field5,'') <> IsNull (D.Field5,'')
				 or	IsNull (A.Field8,'') <> IsNull (D.Field8,''))
		Inner Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = D.KeyField3
			And H.CancellationIndicator = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And (   D.KeyField2 = 'RFL'
				 or D.Field7 = 'UNX')
			And D.Field9 Is Null
			And D.Field11 = 'N'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Remmove Change Flag for RTW where RTW Date is removed
		*************************************************************************/	
		Set  @varLogMsg = 'Create cancel row for RTW where dates are changed'

		Update D
			Set Field10 = 'N',
				Field15 = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.Keyfield2
			And A.Keyfield3 = D.Keyfield3
			And A.mapRecordType = 'DT'
			And A.mapErrorCode Is Null
			And A.mapDirectionFlag = 0
			And IsNull (A.Field9,'') <> IsNull (D.Field9,'')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And (   D.KeyField2 = 'RFL'
				 or D.Field7 = 'UNX')
			And D.Field9 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out MAT Leaves with current Claim
		*************************************************************************/	
		Set  @varLogMsg = 'Error out MAT Leaves with current Claim'

		Update D
			Set mapErrorCode = Case When TLS.KeyField1 Is Null Then 99 Else D.mapErrorCode End,
				Field11  = Case When TLS.KeyField1 Is Not Null Then 'Y' Else D.Field11 End,
				Field24 = 'Y',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From dataiogenericfmla D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Field2 = D.Field2
			And D2.KeyField1 <> D.KeyField1
			And D2.KeyField2 <> 'RFL'
			And D2.Field7 <> 'UNX'
			And D2.Field7 <> 'PTO'
			And D2.Field7 <> 'STP'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.Field20 = 'C'
			And D2.Field11 = 'N'
		Left Join DataIOGenericFMLA D3
			On	D3.mapJobId = D2.mapJobId
			And D3.KeyField1 = D2.KeyField1
			And D3.KeyField2 = 'RFL'
			And Left (D3.KeyField3,3) = Left (D2.KeyField3,3)
			And D3.mapRecordType = 'DT'
			And D3.mapDirectionFlag = 0
			And D3.mapErrorCode Is Null
			And D3.Field20 = 'C'
			And D2.Field11 = 'N'
		Left Join DataIOGenericFMLA D4
			On	D4.mapJobId = D.mapJobId
			And D4.KeyField1 = D.KeyField1
			And D4.KeyField2 = 'RFL'
			And D4.KeyField3 = 'MAT'
			And D4.mapRecordType = 'DT'
			And D4.mapDirectionFlag = 0
			And D2.Field11 = 'N'
		Left Join #TmpLastSentRecords TLS
			On	TLS.KeyField1 = D.KeyField1
			And TLS.KeyField2 = D.KeyField2
			And TLS.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And (   D.KeyField3 = 'MAT'
				 or (D.Keyfield3 = 'UNX' and D4.KeyField3 = 'MAT'))
			And D3.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out reported Claims moved to Leave WRC
		*************************************************************************/	
		Set  @varLogMsg = 'Error out reported Claims moved to Leave WRC'

		Update D
			Set mapErrorCode = 99,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Field2 = D.Field2
			And D2.Field5 = D.Field5
			And D2.KeyField2 In ('PLA','LOA')
			And D2.KeyField3 = 'WRC'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And IsNull (D2.mapActionCode,'') <> 'N'
			And D2.Field11 = 'N'
			And D2.Field20 = 'L'
		Left Join DataIOGenericFMLA D3
			On	D3.mapJobId = D.mapJobId
			And D3.Field2 = D.Field2
			And D3.Field5 = D.Field5
			And D3.KeyField2 In ('PLA','LOA')
			And D3.KeyField3 = 'WRC'
			And D3.mapRecordType = 'DT'
			And D3.mapDirectionFlag = 0
			And D3.mapActionCode = 'N'
			And D3.Field11 = 'N'
			And D3.Field20 = 'L'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field20 = 'C'
			And IsNull (D.mapActionCode,'') <> 'T'
			And D.mapActionCode In ('N','C')
			And D3.KeyField1 Is Null
			And D.Field11 = 'N'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Mark RFL, UNX rows that Term as Cancelled if Date has changed
		*************************************************************************/	
		Set  @varLogMsg = 'Mark RFL, UNX rows that Term as Cancelled if Date has changed'

		Update D
			Set	mapActionCode = 'C',
				Field10 = 'N',
				Field11 = 'Y',
				Field15 = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.Keyfield2
			And A.Keyfield3 = D.Keyfield3
			And A.mapRecordType = 'DT'
			And A.mapErrorCode Is Null
			And A.mapDirectionFlag = 0
			And A.Field11 = 'N'
			And IsNull (A.mapActionCode,'') <> 'T'
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Keyfield1 = D.Keyfield1
			And D2.Keyfield2 In ('LOA','PLA')
			And D2.Field7 <> 'UNX'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapActionCode = 'C'
			And D2.Field10 = 'Y'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'T'
			And (D.Keyfield2 = 'RFL'
				or D.Field7 = 'UNX')
			And D.Field20 = 'L'
			And Cast (IsNull (Stuff (stuff(D.Field8,3,0,'/'),6,0,'/'),'1900-01-01') As Date)>= DateAdd (dd,-4,@drunDate)
			And Not (	D.Keyfield2 = 'RFL'
					And (D2.Keyfield1 Is Not Null
					or A.Keyfield1 Is Not Null))

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Mark rows that change Action Reason Code as Cancelled
		*************************************************************************/	
		Set  @varLogMsg = 'Mark rows that change Action Reason Code as Cancelled'

		Update D
			Set	mapActionCode = 'C',
				Field10 = 'N',
				Field11 = 'Y',
				Field15 = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.Keyfield2
			And A.Keyfield3 = D.Keyfield3
			And A.mapRecordType = 'DT'
			And A.mapDirectionFlag = 0
			And A.mapErrorCode is Null
			And A.Field11 <> 'Y'
			And IsNull (A.mapActionCode,'') <> 'T'
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Keyfield1 = D.Keyfield1
			And D2.Keyfield2 In ('LOA','PLA')
			And Left (D2.Keyfield3,3) <> Left (D.Keyfield3,3)
			And D2.Field7 <> 'UNX'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And IsNull (D2.mapActionCode,'C') In ('N','C')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'T'
			And D.Field7 <> 'UNX'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Mark rows that change between PLA and LOA
		*************************************************************************/	
		Set  @varLogMsg = 'Mark rows that change between PLA and LOA'

		Update D
			Set	mapActionCode = 'C',
				Field10 = 'N',
				Field11 = 'Y',
				Field15 = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.Keyfield2
			And A.Keyfield3 = D.Keyfield3
			And A.mapRecordType = 'DT'
			And A.mapDirectionFlag = 0
			And A.mapErrorCode is Null
			And IsNull (A.mapActionCode,'') <> 'T'
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And D2.Keyfield1 = D.Keyfield1
			And D2.Keyfield2 In ('LOA','PLA')
			And Left (D2.Keyfield3,3) = Left (D.Keyfield3,3)
			And D2.Field7 <> 'UNX'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And D2.mapActionCode In ('N','C')
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'T'
			And D.KeyField2 <> D2.KeyField2
			And D.Keyfield2 <> 'RFL'
			And D.Field7 <> 'UNX'
			And D.Field20 = 'L'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Send Cancel For T Rows
		*************************************************************************/	
		Set  @varLogMsg = 'Send Cancel For T Rows'

		Update D
			Set	mapActionCode = 'C',
				mapErrorCode = Null,
				Field10 = 'N',
				Field11 = 'Y',
				Field15 = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords L
			On	L.KeyField1 = D.KeyField1
			And	L.KeyField2 = D.KeyField2
			And	L.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
		--	And D.mapErrorCode Is Null
			And D.mapActionCode In ('T')
			And L.CancellationIndicator = 'N'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
/*
		/*************************************************************************
		Error out overlapping Leaves
		*************************************************************************/	
		Set  @varLogMsg = 'Error out overlapping Leaves'

		Select Distinct
			D.KeyField1,
			D.KeyField2,
			D.KeyField3
		Into #TmpOverlappingLeaves
		From #TmpLastSentRecords D
		Inner Join #TmpLastSentRecords D2
			On	D2.KeyField2 In ('PLA','LOA')
			And D2.ActionReasonCode <> 'UNX'
			And D2.KeyField1 <> D.KeyField1
			And D2.ClaimorLeave = 'L'
			And D2.CancellationIndicator = 'N'
			And D2.CaseNumber = D.CaseNumber
			And D2.ActionReasonCode = D2.KeyField3
		Left Join #TmpLastSentRecords D3
			On	D3.KeyField1 = D2.KeyField1
			And D3.KeyField2 In ('RFL')
			And D3.KeyField3 = D2.KeyField3
			And D3.CancellationIndicator = 'N'
		Where	D.KeyField2 In ('PLA','LOA')
			And D.ActionReasonCode <> 'UNX'
			And D.ClaimorLeave = 'L'
			And D.CancellationIndicator = 'N'
			And D.ActionReasonCode = D.KeyField3
			And Cast (Stuff (Stuff(D.ActionReasonEffectiveDate,3,0,'/'),6,0,'/') As Date) > Cast (Stuff (Stuff(D2.ActionReasonEffectiveDate,3,0,'/'),6,0,'/') As Date)
			And Cast (Stuff (Stuff(D.ActionReasonEffectiveDate,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (Stuff(IsNull (D3.ActionReasonEffectiveDate,D2.ActionReasonEffectiveDate),3,0,'/'),6,0,'/') As Date)

		Update D
			Set	D.mapActionCode = 'C',
				D.mapErrorCode = Null,
				D.Field11 = 'Y',
				D.Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpOverlappingLeaves OL
			On	OL.KeyField1 = D.KeyField1
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.Field11 = 'N'


		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
*/
		/*************************************************************************
		Clear RTW Date on old Leaves
		*************************************************************************/	
		Set  @varLogMsg = 'Clear RTW Date on old Leaves'

		Update D
			Set	mapActionCode = Case
									When	IsNull (D.Field2,'') <> IsNull (A.Field2,'') 
										or	IsNull (D.Field3,'') <> IsNull (A.Field3,'')
										or	IsNull (D.Field6,'') <> IsNull (A.Field6,'')
										or	IsNull (D.Field7,'') <> IsNull (A.Field7,'')
										or	IsNull (D.Field8,'') <> IsNull (A.Field8,'')
										or	IsNull (D.Field11,'') <> IsNull (A.Field11,'')
										or	IsNull (D.Field16,'') <> IsNull (A.Field16,'') Then 'C'
									Else Null
								End,
				Field9 = A.Field9,
				Field12 = A.Field12,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.Keyfield2
			And A.Keyfield3 = D.Keyfield3
			And A.mapRecordType = 'DT'
			And A.mapDirectionFlag = 0
			And A.mapErrorCode is Null
			And A.Field9 Is Not Null
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobId = D.mapJobId
			And Left (D2.Keyfield1,8) = LEft (D.Keyfield1,8)
			And D2.Keyfield2 = 'RFL'
			And D2.Field7 <> 'UNX'
			And D2.mapRecordType = 'DT'
			And D2.mapDirectionFlag = 0
			And Cast (Stuff (stuff(D2.Field5,3,0,'/'),6,0,'/') As Date) > Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date)
			And Cast (Stuff (stuff(D2.Field5,3,0,'/'),6,0,'/') As Date) < Cast (Stuff (stuff(D.Field9,3,0,'/'),6,0,'/') As Date)
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Keyfield2 = 'RFL'
			And D.Field9 <> A.Field9
			And D.Field20 = 'L'
			And D.Keyfield3 <> D.Field7 + Convert (Varchar,Cast (Stuff (stuff(D.Field5,3,0,'/'),6,0,'/') As Date),112)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out Cancel Records that have never been sent
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Cancel Records that have never been sent'

		Update D
			Set mapErrorCode = 99,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Left Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And Left (H.KeyField3,3) = Left (D.KeyField3,3)
			And H.CancellationIndicator = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field11 = 'Y'
			And H.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out Cancel Records that were last sent as Cancel
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Cancel Records that were last sent as Cancel'

		Update D
			Set mapErrorCode = 99,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords H
			On	H.KeyField1 = D.KeyField1
			And H.KeyField2 = D.KeyField2
			And H.KeyField3 = Left (D.KeyField3,3)
			And H.CancellationIndicator = 'Y'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field11 = 'Y'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
		/*************************************************************************
		Error out Correction rows where Expected RTW changed To Actual RTW
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Correction rows where Expected RTW changed To Actual RTW'

		Update D
			Set mapErrorCode = '99',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords A
			On	A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.KeyField2
			And A.Keyfield3 = D.KeyField3
			And A.ActualReturnToWorkDate Is Not Null
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Keyfield2 = 'RFL'
			And D.Field7 Not In ('UNX','PTO')
			And D.Field10 = 'Y'
			And D.Field8 = A.ActualReturnToWorkDate
			And IsNull (A.ActualReturnToWorkDate,'') = IsNull (D.Field9,'')
			And D.Field5 = A.OriginalLeaveStartDate

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


		/*************************************************************************
		Clear Correction rows where Expected RTW changed To Actual RTW And RTW Date is entered
		*************************************************************************/	
		Set  @varLogMsg = 'Clear Correction rows where Expected RTW changed To Actual RTW And RTW Date is entered'

		Update D
			Set Field10 = 'N',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords A
			On	A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.KeyField2
			And A.Keyfield3 = D.KeyField3
			And A.ActualReturnToWorkDate Is Null
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And D.Keyfield2 = 'RFL'
			And D.Field7 Not In ('UNX','PTO')
			And D.Field10 = 'Y'
			And D.Field8 = D.Field9
			And IsNull (A.ExpectedReturnToWorkDate,'') <> IsNull (D.Field8,'')
			And D.Field5 = A.OriginalLeaveStartDate

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Send Cancellation Record for Termed rows
		*******************************************************************/
		Set @varLogMsg = 'Send Cancellation Record for Termed rows'

		Update D
			Set mapActionCode = 'C',
				mapErrorCode = Null,
				Field10 = 'N',
				Field11 = 'Y',
				Field15 = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords TLS
			On	TLS.Keyfield1 = D.Keyfield1
			And	TLS.Keyfield2 = D.Keyfield2
			And	TLS.Keyfield3 = D.Keyfield3
			And TLS.CancellationIndicator = 'N'
		Inner Join DataIOFMLLeave Lv
			On Lv.mapJobId = D.mapJobId
			And Lv.EventId = Left (D.KeyField1,8)
			And Lv.PeriodId = Right (D.KeyField1,2)
			And Lv.PeriodTypeCode = 'INT'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode = 'T'	
			And D.KeyField3 = D.Field7

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out RFL UNX rows with Cancelled following Period
		*************************************************************************/	
		Set  @varLogMsg = 'Error out RFL UNX rows with Cancelled following Period'

		Select *
		Into #TmpDLOA
		From DataIOGenericFMLA DLOA
		Where DLOA.mapJobId = @intJobID
			And	DLOA.mapRecordType = 'DT'
			And DLOA.mapDirectionFlag = 0
			And DLOA.Field6 <> 'RFL'
			And DLOA.Field7 <> 'UNX'
			And DLOA.Field20 = 'L'
			And DLOA.Field11 = 'N'

		Update D
			Set mapActionCode =  Case When TLS.Keyfield1 Is Not Null Then 'C' Else D.mapActionCode End,
				mapErrorCode = Case When TLS.Keyfield1 Is Null Then 99 Else Null End,
				Field11 = 'Y',
				Field24 = 'Y',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Left Join #TmpDLOA DLOA
			On	DLOA.mapJobId = @intJobID
			And	DLOA.mapRecordType = 'DT'
			And DLOA.mapDirectionFlag = 0
			And	Left (DLOA.keyfield1,8) = Left (D.keyfield1,8)
			And DLOA.Field6 <> 'RFL'
			And DLOA.Field7 <> 'UNX'
			And DLOA.Field20 = 'L'
			And DLOA.Field11 = 'N'
			And Cast (Stuff (stuff(DLOA.Field5,3,0,'/'),6,0,'/') As Date) > Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date)
			And Cast (Stuff (stuff(DLOA.Field5,3,0,'/'),6,0,'/') As Date) = (	Select Min (Cast (Stuff (stuff(DLOA2.Field5,3,0,'/'),6,0,'/') As Date) )
																				From #TmpDLOA DLOA2
																				Where	DLOA2.mapJobId = @intJobID
																					And	DLOA2.mapRecordType = 'DT'
																					And DLOA2.mapDirectionFlag = 0
																					And	Left (DLOA2.keyfield1,8) = Left (D.keyfield1,8)
																					And DLOA2.Field6 <> 'RFL'
																					And DLOA2.Field7 <> 'UNX'
																					And DLOA2.Field11 = 'N'
																					And Cast (Stuff (stuff(DLOA2.Field5,3,0,'/'),6,0,'/') As Date) > Cast (Stuff (stuff(D.Field12,3,0,'/'),6,0,'/') As Date))
		Left Join #TmpLastSentRecords TLS
			On	TLS.Keyfield1 = D.Keyfield1
			And	TLS.Keyfield2 = D.Keyfield2
			And	TLS.Keyfield3 = D.Keyfield3
			And TLS.CancellationIndicator = 'N'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field6 = 'RFL'
			And D.Field7 = 'UNX'
			And D.Field11 = 'N'
			And D.Field20 = 'L'
			And DLOA.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Set Cancel Row fields to last sent row
		*************************************************************************/	
		Set  @varLogMsg = 'Set Cancel Row fields to last sent row'

		Update D
			Set	Field2 = A.EmployeeID,
				Field3 = A.EmployeeName,
				Field5 = A.OriginalLeaveStartDate,
				Field8 = A.ExpectedReturnToWorkDate,
				Field9 = A.ActualReturnToWorkDate,
				Field12 = A.ActionReasonEffectiveDate,
				Field13 = A.CaseNumber,
				Field15 = Null,
				Field16 = A.WorkState,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join #TmpLastSentRecords A
			On	A.Keyfield1 = D.Keyfield1
			And A.Keyfield2 = D.KeyField2
			And A.KeyField3 = Replace (Replace (D.KeyField3,'TCC',''),'TCR','') 
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')
			And D.Field11 = 'Y'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Error out non test records
		*************************************************************************/	
		Set  @varLogMsg = 'Error out non test records NON UNM'

		Update D
			Set mapErrorCode = '99',
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Inner Join mapServerAddresses SA
			On	SA.mapServerAddressesID = 1
			And SA.DatabaseName <> 'Mapper_RT'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And IsNull (D.Field2,'') Like 'UNM%'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*************************************************************************
		Clear Change Fields on Cancel rows
		*************************************************************************/	
		Set  @varLogMsg = 'Clear Change Fields on Cancel rows'
		
		Update D
			Set D.Field10 = 'N',
				D.Field15 = Null,
				Field50 = IsNull (D.Field50,'') + ';' + @varLogMsg
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapActionCode In ('N','C')
			And D.Field10 = 'Y'
			And D.Field11 = 'Y'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Trailer Record Mapping
		*******************************************************************/
		Set @varLogMsg = 'Trailer Record Mapping'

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
			@intJobID,													-- mapJobID
			@intJobRunLogID,											-- mapJobRunLogID
			0,															-- mapDirectionFlag
			3,															-- mapSystemID
			@intClientID,												-- mapClientID
			'TR',														-- mapRecordType
			Null,														-- mapActionCode
			Null,														-- mapErrorCode
			'T',														-- KeyField1
			'T',														-- KeyField2
			'T',														-- KeyField3
			'T',														-- RecordType
			Count (*),													-- Detail Record Count
			Null,														-- Offset Record Count
			Count (*)+ 2												-- Total number of Rows
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And mapActionCode In ('N','C')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
	   Select @varSPName = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   SELECT @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   SET @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RAISERROR(@varMessage, 16, 1)
	End Catch
End
Go

Exec dba.stagetodbo
Go
