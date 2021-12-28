Create Procedure stage.sp_TCS_Validate_Trailer_250 (
	@intEmployersID as int,
	@intJobsID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose: This will execute the rules for the Trailer record

Inputs: EmployersID
		JobID
		LoadLogID
		TestMode

Returns: None

Authors: Jay Buckley May 22, 2020

History:  

Notes: 


Sample:

Declare @intEmployersID int
Declare @intJobsID int
Declare @intLogLoadID int
Declare @intTestMode int

Set @intEmployersID = 60000
Set @intJobsID = 7395
Set @intLogLoadID = -1
Set @intTestMode = 1

EXEC dbo.sp_TCS_Validate_Trailer @intEmployersID,
									@intJobsID,
									@intLogLoadID,
									@intTestMode
*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(200)

	Set NoCount On

	Set @varStoredProc = object_name(@@procid)

	Begin Try

		/*****************************************************************************
		Create and Initialize addtional variables
		******************************************************************************/
		Declare @varRecordType varchar(2)
		Set @varrecordType = '99'
		Declare @varRuleNumber varchar(10)
		Declare @varErrorMSG varchar(500)
		Declare @intSeverity int
		Declare @varFieldName varchar(100)
		Declare @varHdrCustomerNumber varchar(9)
		Declare @varTrlCustomerNumber varchar(9)
		Declare @intRecCnt int
		Declare @intDupCnt int
		Declare @intTCSAuditLogID int
		Declare @intDemoCnt bigint
		Declare @intCoverageCnt bigint
		Declare @intDeductionCnt bigint
		Declare @intFMLA1Cnt bigint
		Declare @intFMLA2Cnt bigint
		Declare @intDemoValue bigint
		Declare @intCoverageValue bigint
		Declare @intDeductionValue bigint
		Declare @intFMLA1Value bigint
		Declare @intFMLA2Value bigint
		Declare @intJobDataConfigDetailID int

		Set @intTCSAuditLogID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'TCSAuditLogID')
		Set	@intJobDataConfigDetailID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'mapJobDataConfigDetailID')
									
		/*****************************************************************************
		Get Cutomer Number from Header
		******************************************************************************/
		Set @varLogMsg = 'Get Customer Number from Header'
									
		Select @varHdrCustomerNumber = CustomerNumber
			From DataIOTCSValidationHeader_250
		Where mapJobID = @intJobSID
			AND mapErrorCode is NULL
		Set @varLogMsg = @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Get a Count of the Trailer records
		******************************************************************************/
		Set @varLogMsg = 'Count Trailer records'
									
		Select @intRecCnt = COUNT(RecordType)
			From DataIOTCSValidationTrailer_250
		Where mapJobID = @intJobSID
			AND mapErrorCode is NULL
		Set @varLogMsg = @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Fatal error if no Trailer
		******************************************************************************/
		If (@intRecCnt = 0) 
		Begin
			Set @varLogMsg = 'Fatal - no trailer found'
			Set @varRuleNumber = '1082'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_250
				(mapAuditLogID,
				mapJobID,
				mapRecordType,
				UniqueName,
				UniqueValue,
				RuleNumber,
				ErrorDescription,
				Severity,
				FieldName,
				FieldValue)
			Select
				@intTCSAuditLogID,
				@intJobsID,
				@varrecordType,
				NULL,
				NULL,
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				@varFieldName,
				NULL
			Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

			GoTo Skiprest
		End

		/*****************************************************************************
		Check for exact duplicate trailers and remove all but one if there are
		******************************************************************************/
		RemoveDup:
		If (@intRecCnt > 1)
		Begin
			Set @varLogMsg = 'Warning - duplicate trailer record found - eliminating 1'

			Select @intDupCnt = Count(RecordType)
				From DataIOTCSValidationTrailer_250
			Where mapJobID = @intJobsID
				AND mapErrorCode is NULL
			Group by RecordType, CustomerNumber, TotalIndividualBasicDataRecords, TotalCoverageRecords,
						TotalPaymentDeductionRecords, TotalFMLA1DataRecords, TotalFMLA2DataRecords
			IF @intDupCnt = @intRecCnt
			BEGIN
				Update DataIOTCSValidationTrailer_250
					Set mapErrorCode = 99
				Where mapJobID = @intJobSID
					AND mapErrorCode is NULL
					AND  mapRecordID > (select min(mapRecordID) from DataIOTCSValidationTrailer_250     
											WHERE mapJobID = @intJobsID
												AND mapErrorCode is NULL)
			/*	No message is produced for the exact duplicate
				Set @varRuleNumber = 'xxxx'
				Select @varFieldName = Field2,
					@varErrorMSG = Field3,
					@intSeverity = Cast(Field4 AS INT)
				from mapJobDataConfig
				Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
					AND Field1 = @varRuleNumber

				Insert INTO mapTCSErrorLog_250
					(mapAuditLogID,
					mapJobID,
					mapRecordType,
					UniqueName,
					UniqueValue,
					RuleNumber,
					ErrorDescription,
					Severity,
					FieldName,
					FieldValue)
				Select
					@intTCSAuditLogID,
					@intJobsID,
					'01',
					NULL,
					NULL,
					@varRuleNumber,
					@varErrorMSG,
					@intSeverity,
					@varFieldName,
					NULL
	Should there be the desire to have a warning, the above code would be uncommented 
	and a new Rule Needed with a message */ 
				Set @varLogMsg = @varLogMsg
				Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			
				Select @intRecCnt = COUNT(RecordType)
				From DataIOTCSValidationTrailer_250
				Where mapJobID = @intJobSID
					AND mapErrorCode is NULL

				Goto RemoveDup
			End
		End

		/*****************************************************************************
		Check for nonmatching duplicate trailers
		******************************************************************************/
		If (@intRecCnt > 1)
		BEGIN
			Set @varLogMsg = 'Fatal - duplicate trailer record found'
			
			Set @varRuleNumber = '1913'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_250
				(mapAuditLogID,
				mapJobID,
				mapRecordType,
				UniqueName,
				UniqueValue,
				RuleNumber,
				ErrorDescription,
				Severity,
				FieldName,
				FieldValue)
			Select
				@intTCSAuditLogID,
				@intJobsID,
				@varrecordType,
				NULL,
				NULL,
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				@varFieldName,
				NULL
				
			Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

			Goto SkipRest
		End

		/*****************************************************************************
		Get Cutomer Number from Trailer
		******************************************************************************/
		Set @varLogMsg = 'Get Customer Number from Trailer'
									
		Select @varTrlCustomerNumber = CustomerNumber
			From DataIOTCSValidationTrailer_250
		Where mapJobID = @intJobSID
			AND mapErrorCode is NULL
		Set @varLogMsg = @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Check Trailer Cutomer Number against Header
		******************************************************************************/
		Set @varLogMsg = 'Check Trailer Customer Number'
									
		If @varHdrCustomerNumber != '         '
		BEGIN
			If @varTrlCustomerNumber != @varHdrCustomerNumber
			Begin
				Set @varLogMsg = 'Trailer record Customer number not mathcing header'

				Set @varRuleNumber = '1131'
				Select @varFieldName = Field2,
					@varErrorMSG = Field3,
					@intSeverity = Cast(Field4 AS INT)
				from mapJobDataConfig
				Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
					AND Field1 = @varRuleNumber

				Insert INTO mapTCSErrorLog_250
					(mapAuditLogID,
					mapJobID,
					mapRecordType,
					UniqueName,
					UniqueValue,
					RuleNumber,
					ErrorDescription,
					Severity,
					FieldName,
					FieldValue)
				Select
					@intTCSAuditLogID,
					@intJobsID,
					@varRecordType,
					NULL,
					NULL,
					@varRuleNumber,
					@varErrorMSG,
					@intSeverity,
					'Trailer',			--- Overriding field name as this rule is used for all record types
					@varTrlCustomerNumber
				Set @varLogMsg = @varLogMsg
				Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			End
		END
		
		/*****************************************************************************
		Check records count values from trailer
		******************************************************************************/
		Set @varLogMsg = 'Get Trailer record count values'
		
		Select @intDemoValue = 
					Replace(Ltrim(Replace(CAST(TotalIndividualBasicDataRecords AS BIGINT), '0', ' ')), ' ', '0'),
				@intCoverageValue =
					Replace(Ltrim(Replace(CAST(TotalCoverageRecords AS BIGINT), '0', ' ')), ' ', '0'),
				@intDeductionValue =
					Replace(Ltrim(Replace(CAST(TotalPaymentDeductionRecords AS BIGINT), '0', ' ')), ' ', '0'),
				@intFMLA1Value =  
					Replace(Ltrim(Replace(CAST(TotalFMLA1DataRecords AS BIGINT), '0', ' ')), ' ', '0'),
				@intFMLA2Value = 
					Replace(Ltrim(Replace(CAST(TotalFMLA2DataRecords AS BIGINT), '0', ' ')), ' ', '0')
			from DataIOTCSValidationTrailer_250
		Where mapJobID = @intJobsID
			AND mapErrorCode is NULL
			
		Set @varLogMsg = @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Get Count of records from DataIOTCSValidation* Tables
		******************************************************************************/
		Set @varLogMsg = 'Get Trailer record count values'
		
		Select @intDemoCnt = Count(RecordType)
		From DataIOTCSValidationDemo_250
		Where mapJobID = @intJobsID

		Select @intCoverageCnt = Count(RecordType)
		From DataIOTCSValidationCoverage_250
		Where mapJobID = @intJobsID

		Select @intDeductionCnt = Count(RecordType)
		From DataIOTCSValidationDeduction_250
		Where mapJobID = @intJobsID

		Select @intFMLA1Cnt = Count(RecordType)
		From DataIOTCSValidationFMLA1_250
		Where mapJobID = @intJobsID

		Select @intFMLA2Cnt = Count(RecordType)
		From DataIOTCSValidationFMLA2_250
		Where mapJobID = @intJobsID

		Set @varLogMsg = @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check records received against trailer record counts
		******************************************************************************/
		Set @varLogMsg = 'Demo record count check'

		If (@intDemoCnt != @intDemoValue)
		BEGIN
			Set @varLogMsg = 'Fatal - Demo record count does not match trailer'

			Set @varRuleNumber = '1118'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_250
				(mapAuditLogID,
				mapJobID,
				mapRecordType,
				UniqueName,
				UniqueValue,
				RuleNumber,
				ErrorDescription,
				Severity,
				FieldName,
				FieldValue)
			Select
				@intTCSAuditLogID,
				@intJobsID,
				@varRecordType,
				NULL,
				NULL,
				@varRuleNumber,
				Replace(Replace(@varErrorMSG, '#1', @intDemoCnt),'#2', @intDemoValue),
				@intSeverity,
				@varFieldName,
				NULL
			Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		End
		Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/* Coverage */
		Set @varLogMsg = 'Coverage record count check'
		If (@intCoverageCnt != @intCoverageValue)
		BEGIN
			Set @varLogMsg = 'Fatal - Coverage record count does not match trailer'

			Set @varRuleNumber = '1119'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_250
				(mapAuditLogID,
				mapJobID,
				mapRecordType,
				UniqueName,
				UniqueValue,
				RuleNumber,
				ErrorDescription,
				Severity,
				FieldName,
				FieldValue)
			Select
				@intTCSAuditLogID,
				@intJobsID,
				@varRecordType,
				NULL,
				NULL,
				@varRuleNumber,
				Replace(Replace(@varErrorMSG, '#1', @intCoverageCnt),'#2', @intCoverageValue),
				@intSeverity,
				@varFieldName,
				NULL
			Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		End
		Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/* Deduction */
		Set @varLogMsg = 'Deduction record count check'
		If (@intDeductionCnt != @intDeductionValue)
		BEGIN
			Set @varLogMsg = 'Fatal - Deduction record count does not match trailer'

			Set @varRuleNumber = '1100'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_250
				(mapAuditLogID,
				mapJobID,
				mapRecordType,
				UniqueName,
				UniqueValue,
				RuleNumber,
				ErrorDescription,
				Severity,
				FieldName,
				FieldValue)
			Select
				@intTCSAuditLogID,
				@intJobsID,
				@varRecordType,
				NULL,
				NULL,
				@varRuleNumber,
				Replace(Replace(@varErrorMSG, '#1', @intDeductionCnt),'#2', @intDeductionValue),
				@intSeverity,
				@varFieldName,
				NULL
			Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		End
		Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		/* FMLA1 */
		Set @varLogMsg = 'FMLA1 record count check'
		If (@intFMLA1Cnt != @intFMLA1Value)
		BEGIN
			Set @varLogMsg = 'Fatal - FMLA1 record count does not match trailer'

			Set @varRuleNumber = '1120'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_250
				(mapAuditLogID,
				mapJobID,
				mapRecordType,
				UniqueName,
				UniqueValue,
				RuleNumber,
				ErrorDescription,
				Severity,
				FieldName,
				FieldValue)
			Select
				@intTCSAuditLogID,
				@intJobsID,
				@varRecordType,
				NULL,
				NULL,
				@varRuleNumber,
				Replace(Replace(@varErrorMSG, '#1', @intFMLA1Cnt),'#2', @intFMLA1Value),
				@intSeverity,
				@varFieldName,
				NULL
			Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		End
		Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/* FMLA2 */
		Set @varLogMsg = 'FMLA2 record count check'
		If (@intFMLA2Cnt != @intFMLA2Value)
		BEGIN
			Set @varLogMsg = 'Fatal - FMLA2 record count does not match trailer'

			Set @varRuleNumber = '1121'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_250
				(mapAuditLogID,
				mapJobID,
				mapRecordType,
				UniqueName,
				UniqueValue,
				RuleNumber,
				ErrorDescription,
				Severity,
				FieldName,
				FieldValue)
			Select
				@intTCSAuditLogID,
				@intJobsID,
				@varRecordType,
				NULL,
				NULL,
				@varRuleNumber,
				Replace(Replace(@varErrorMSG, '#1', @intFMLA2Cnt),'#2', @intFMLA2Value),
				@intSeverity,
				@varFieldName,
				NULL
			Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		End
		Set @varLogMsg = @varLogMsg + CAST (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
	SkipRest:
		
	End Try
	
	Begin Catch
		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage =
		Case @intError
			When 10 Then 'Error at ' + @varLogMsg
			Else 'General Error at #' + Cast(@intError as varchar)
		End

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0

		RaisError (@varMessage, 16, 1)

	End Catch
End


GO



dba.stagetodbo
go