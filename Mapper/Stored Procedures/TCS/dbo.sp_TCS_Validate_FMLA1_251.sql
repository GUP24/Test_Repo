Create Procedure stage.sp_TCS_Validate_FMLA1_251 (
	@intEmployersID as int,
	@intJobsID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose: This will execute the rules for the FMLA1 record

Inputs: EmployersID
		JobID
		LoadLogID
		TestMode

Returns: None

Authors: Sean Macklin 03 June 2020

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

EXEC dbo.sp_TCS_Validate_FMLA1 @intEmployersID,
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
/*
RecordType
CustomerNumber
EmployeeID
EmployeeHomePhone
EmployeeWorkPhone
EmployeeWorkPhoneExtension
EmployeeHomeEmail
EmployeeWorkEmail
EmployeeWorkMailStreetAddress1
EmployeeWorkMailStreetAddress2
*/

		/*****************************************************************************
		Create And Initialize addtional variables
		******************************************************************************/
		Declare @varRecordType varchar(2)
		Declare @varRuleNumber varchar(10)
		Declare @varErrorMSG varchar(500)
		Declare @intSeverity int
		Declare @varFieldName varchar(100)
		Declare @varHdrCustomerNumber varchar(9)
		Declare @intRecCnt int
		Declare @intDupCnt int
		Declare @intTCSAuditLogID int
		Declare @intJobDataConfigDetailID int
		
		Set @varrecordType = '05'
		Set @intTCSAuditLogID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									And KeyValue = 'TCSAuditLogID')
		Set	@intJobDataConfigDetailID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'mapJobDataConfigDetailID')

		/*****************************************************************************
		Get Cutomer Number from Header
		******************************************************************************/
		Set @varLogMsg = 'Get Customer Number from Header'
									
		Select @varHdrCustomerNumber = CustomerNumber
			From DataIOTCSValidationHeader_251
		Where mapJobID = @intJobSID
			And mapErrorCode is Null

		Set @varLogMsg = @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Store RecordType, CustomerNumber, EEID And record count of any full 
		matching duplicate FMLA1 records
		******************************************************************************/
		Set @varLogMsg = 'Locate duplicates And load to #tmp_FMLA1'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Select
			RecordType,
			CustomerNumber,
			EmployeeID,
			Count (RecordType) as RecCnt
		Into #tmp_FMLA1
		From DataIOTCSValidationFMLA1_251
		Where	mapJobID = @intJobsID
			And mapErrorCode is Null
		Group by
			RecordType, 
			CustomerNumber,
			EmployeeID,
			EmployeeHomePhone,
			EmployeeWorkPhone,
			EmployeeWorkPhoneExtension,
			EmployeeHomeEmail,
			EmployeeWorkEmail,
			EmployeeWorkMailStreetAddress1,
			EmployeeWorkMailStreetAddress2
		Having Count(RecordType) > 1

		Select @intRecCnt = Count(CustomerNumber)
        From #tmp_FMLA1
		
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Error out the greater number FMLA1 records for the EEID from the Temp table
		******************************************************************************/		
		If @intRecCnt > 0

		Begin
			Set @varLogMsg = 'Remove any duplicate FMLA1s Identified'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

			Update FMLA1
				Set FMLA1.mapErrorCode = 99
			From DataIOTCSValidationFMLA1_251 FMLA1
			Inner Join #tmp_FMLA1 TMP
				On TMP.EmployeeID = FMLA1.EmployeeID
			Where FMLA1.mapJobID = @intJobsID
				And FMLA1.mapErrorCode is Null
				And TMP.EmployeeID = FMLA1.EmployeeID
				And FMLA1.mapRecordID > (Select Min(mapRecordID)
										From DataIOTCSValidationFMLA1_251     
										Where	mapJobID = @intJobsID
											And EmployeeID = FMLA1.EmployeeID
											And mapErrorCode is Null)
			
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		End

		/*****************************************************************************
		Insert the Error Into mapTCSErrorLog_251, this gets done for each record that 
		was errored out above, it uses the record count in the temp table inserting
		an error until the record count is 1, 1 indicates the one record left
		******************************************************************************/		
		If @intRecCnt > 0
		
		Begin
			Set @varLogMsg = 'Insert Error Message to mapTCSErrorLog_251 matching dup FMLA1s'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		/*	First get the Rule, message And severity from Job Data Config */
			Set @varRuleNumber = '1124b'

			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			From mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				And Field1 = @varRuleNumber

		/* Insert a record Into mapTCSErrorLog_251 for each record in Temp having a RecordCount > 1 */
		InsertNxtDupMSG:

			Insert Into mapTCSErrorLog_251 (
				mapAuditLogID,
				mapJobID,
				mapRecordType,
				EmployeeID,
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
				TMP.EmployeeID,
				'EmployeeID',
				RTRIM(TMP.EmployeeID),
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				Null,
				Null
			From #tmp_FMLA1 TMP
			Where RecCnt > 1
			
		/* Subtract 1 from RecordCount in Temp where the RecordCount > 1 */
			Update #tmp_FMLA1
				Set RecCnt = Cast (RecCnt as int) - 1
			Where RecCnt > 1
			
		/* Get the highest recordCount from Temp */
			Select @intRecCnt = Max(RecCnt)
			From #tmp_FMLA1

		/* If the highest Record Count > 1 go back And insert more rows Into mapTCSErrorLog_251 */
			If @intRecCnt > 1
			Begin
				GoTo InsertNxtDupMSG
			End
		
			Drop Table #tmp_FMLA1
			
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		End
	
		/*****************************************************************************
		Store RecordType, CustomerNumber, EEID And record count of any remaining 
		duplicates, group by RecordType, CustomerNumber And EEID, this returns the 
		records were something doesn't match		
		******************************************************************************/
		Set @varLogMsg = 'Locate nonmatching duplicate FMLA1 records And load to #tmp_FMLA1NonMatch'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Select
			RecordType,
			CustomerNumber,
			EmployeeID,
			Count(RecordType) as RecCnt
		Into #tmp_FMLA1NonMatch
		From DataIOTCSValidationFMLA1_251
		Where	mapJobID = @intJobsID
			And mapErrorCode is Null
		Group by
			RecordType,
			CustomerNumber,
			EmployeeID
		Having Count(RecordType) > 1

		Select @intRecCnt = Count(CustomerNumber)
        From #tmp_FMLA1NonMatch

		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR								

		/*****************************************************************************
		Insert the Error Into mapTCSErrorLog_251, this gets done for each record that 
		was identified above, since the information doesn't match we need to run the
		rules on the rest of the fields so records are NOT errored out
		the same is done here as was done for matching dups an error is inserted until
		the record count is 1, 1 indicates the one record left
		******************************************************************************/		
		If @intRecCnt > 0
		Begin
			Set @varLogMsg = 'Insert Error Message to mapTCSErrorLog_251 for non-matching dup FMLA1s'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*	First get the Rule, message And severity from Job Data Config */
			Set @varRuleNumber = '1124a'

			Select
				@varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			From mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				And Field1 = @varRuleNumber

		/* Insert a record Into mapTCSErrorLog_251 for each record in Temp having a RecordCount > 1 */			
		InsertNxtDupMSGNonDup:

			Insert Into mapTCSErrorLog_251 (
				mapAuditLogID,
				mapJobID,
				mapRecordType,
				EmployeeID,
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
				TMP.EmployeeID,
				'EmployeeID',
				RTRIM(TMP.EmployeeID),
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				Null,
				Null
			From #tmp_FMLA1NonMatch TMP
			Where RecCnt > 1
			
		/* Subtract 1 from RecordCount in Temp where the RecordCount > 1 */
			Update #tmp_FMLA1NonMatch
				Set RecCnt = Cast(RecCnt as int) - 1
			Where RecCnt > 1
			
		/* Get the highest recordCount from Temp */
			Select @intRecCnt = Max(RecCnt)
			From #tmp_FMLA1NonMatch
				
		/* If the highest Record Count > 1 go back And insert more rows Into mapTCSErrorLog_251 */				
		If @intRecCnt > 1
			Begin
				GoTo InsertNxtDupMSGNonDup
			End

			Drop Table #tmp_FMLA1NonMatch
			
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		End

		/*****************************************************************************
		Check FMLA1 records Cutomer Number against the one from the Header
		******************************************************************************/
		Set @varLogMsg = 'Check FMLA1 Customer Number'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		If @varHdrCustomerNumber != '         '
		Begin
			Set @varRuleNumber = '1131'

			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				And Field1 = @varRuleNumber

			Insert Into mapTCSErrorLog_251 (
				mapAuditLogID,
				mapJobID,
				mapRecordType,
				EmployeeID,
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
				FMLA1.EmployeeID,
				'EmployeeID',
				RTrim (FMLA1.EmployeeID),
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				'FMLA1',			--- Overriding field name as this rule is used for all record types
				FMLA1.CustomerNumber
			from DataIOTCSValidationFMLA1_251 FMLA1
			Where FMLA1.mapJobID = @intJobsID
				And FMLA1.mapErrorCode is Null
				And FMLA1.CustomerNumber != @varHdrCustomerNumber
		End
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Employee ID for Blanks
		******************************************************************************/
		Set @varLogMsg = 'Check Employee ID for blanks'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1057'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		from mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber
			
		Insert Into mapTCSErrorLog_251
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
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
			FMLA.EmployeeID,
			'EmployeeID',
			RTRIM(FMLA.EmployeeID),
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			FMLA.EmployeeID
		from DataIOTCSValidationFMLA1_251 FMLA
		Where FMLA.mapJobID = @intJobsID
			And FMLA.mapErrorCode is Null
			And FMLA.EmployeeID = '                         '
		
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for missing Individual Record
		******************************************************************************/
		Set @varLogMsg = 'Check for missing Individual Record'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1077'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		from mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_251
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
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
			FMLA.EmployeeID,
			'EmployeeID',
			RTRIM(FMLA.EmployeeID),
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			FMLA.EmployeeID
		from DataIOTCSValidationFMLA1_251 FMLA
		Left Join DataIOTCSValidationDemo_251 Demo
			On	Demo.mapJobId = FMLA.mapJobId
			And Demo.EmployeeId = FMLA.EmployeeId
		Where FMLA.mapJobID = @intJobsID
			And FMLA.mapErrorCode is Null
			And Demo.EmployeeId Is Null
					
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for missing FMLA2 Record
		******************************************************************************/
		Set @varLogMsg = 'Check for missing FMLA2 Record'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1081'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		from mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert Into mapTCSErrorLog_251
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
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
			FMLA.EmployeeID,
			'EmployeeID',
			RTRIM(FMLA.EmployeeID),
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			FMLA.EmployeeID
		from DataIOTCSValidationFMLA1_251 FMLA
		Left Join DataIOTCSValidationFMLA2_251 FMLA2
			On	FMLA2.mapJobId = FMLA.mapJobId
			And FMLA2.EmployeeId = FMLA.EmployeeId
		Where FMLA.mapJobID = @intJobsID
			And FMLA.mapErrorCode is Null
			And FMLA2.EmployeeId Is Null
		
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

 		/*****************************************************************************
		Check the Filler on the FMLA1 record for blanks
		******************************************************************************/
		Set @varLogMsg = 'Check FMLA1 Filler'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1142'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		from mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			And Field1 = @varRuleNumber

		Insert INTO mapTCSErrorLog_251
			(mapAuditLogID,
			mapJobID,
			mapRecordType,
			EmployeeID,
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
			FMLA1.EmployeeID,
			'EmployeeID/Product',
			RTRIM(FMLA1.EmployeeID),
			@varRuleNumber,
			Replace(@varErrorMSG,'#XX', @varRecordType),
			@intSeverity,
			@varFieldName,
			FMLA1.Filler11
		from DataIOTCSValidationFMLA1_251 FMLA1
		Where FMLA1.mapJobID = @intJobsID
			And FMLA1.mapErrorCode is NULL
			And FMLA1.Filler11 != ''
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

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
		Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'')

		/*************************************************************************
		Log Error And Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0

		RaisError (@varMessage, 16, 1)

	End Catch
End


GO



dba.stagetodbo
go