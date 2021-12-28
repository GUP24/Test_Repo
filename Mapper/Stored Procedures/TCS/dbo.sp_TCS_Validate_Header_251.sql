Create Procedure stage.sp_TCS_Validate_Header_251 (
	@intEmployersID as int,
	@intJobsID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)


As Begin

/******************************************************************
Purpose:  This will execute the rules for the Header record

Inputs: EmployersID
		JobID
		LoadLogID
		TestMode

Returns: None

Authors: Jay Buckley May 20, 2020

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

EXEC dbo.sp_TCS_Validate_Header @intEmployersID,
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

	Set @varStoredProc = Object_name(@@Procid)

	Begin Try

		/*****************************************************************************
		Create and Initialize addtional variables
		******************************************************************************/

		Declare @varRecordType varchar(2)
		Set @varrecordType = '01'
		Declare @varRuleNumber varchar(10)
		Declare @varErrorMSG varchar(500)
		Declare @intSeverity int
		Declare @varFieldName varchar(100)
		Declare @intTCSAuditLogID int
		Declare @intJobDataConfigDetailID int
		Set @intTCSAuditLogID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'TCSAuditLogID')
		Set	@intJobDataConfigDetailID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'mapJobDataConfigDetailID')
		
		/*****************************************************************************
		Check and count the Header records
		1. Check for a Header existing
		2. Check for multiple Headers
			a. check for exact match - if so eliminate all but 1
		3. Check Name on Header matches name on mapTCSCsutomerConfig
		4. Check valid Enrollment Type
		******************************************************************************/

		Declare @varCustomerNumber varchar(9)
		Declare @intNameMatch int
		Declare @intRecCnt int
		Declare @varEnrollType varchar(1)
		Declare @intDupCnt int
		Set @intRecCnt = 0
		
		/*****************************************************************************
		Get a Count of the Header records
		******************************************************************************/
		Set @varLogMsg = 'Count Header records'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Select @intRecCnt = COUNT(RecordType)
			From DataIOTCSValidationHeader_251
		Where mapJobID = @intJobSID
			AND mapErrorCode is NULL
			
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Fatal error if no header
		******************************************************************************/
		If (@intRecCnt = 0)
		Begin
			Set @varLogMsg = 'Fatal - no Header found'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

			Set @varRuleNumber = '1086'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_251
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
				@varFieldName,
				NULL
			
			Set @varLogMsg = @varLogMsg + ' - Completed'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			GoTo SkipRest
		End

		/*****************************************************************************
		Check for exact duplicate headers and remove all but one if there are
		******************************************************************************/

		If (@intRecCnt > 1)
		Begin
			Select @intDupCnt = Count(RecordType)
				From DataIOTCSValidationHeader_251
			Where mapJobID = @intJobsID
				AND mapErrorCode is NULL
			Group by RecordType, ProcessDateTime, CustomerNumber, CustomerName, EnrollmentType, FileVersion
			IF @intDupCnt = @intRecCnt
			BEGIN
				Set @varLogMsg = 'Warning - duplicate header record found - eliminating 1'
				Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
				Update DataIOTCSValidationHeader_251
					Set mapErrorCode = 99
				Where mapJobID = @intJobSID
					AND mapErrorCode is NULL
					AND  mapRecordID > (select min(mapRecordID) from DataIOTCSValidationHeader_251     
											WHERE mapJobID = @intJobsID
												AND mapErrorCode is NULL)
				Set @varLogMsg = @varLogMsg + ' - Completed'
				Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
			End
		END

		RemoveDup:
		If (@intDupCnt > 1)
		Begin
			Set @varRuleNumber = '1915'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_251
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
				@varFieldName,
				NULL

				Set @varLogMsg = @varLogMsg + ' - Completed'
				Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
				
				Select @intRecCnt = COUNT(RecordType)
				From DataIOTCSValidationHeader_251
				Where mapJobID = @intJobSID
					AND mapErrorCode is NULL
				Set @intDupCnt = @intDupCnt - 1
				Goto RemoveDup
		End
	
		/*****************************************************************************
		Check for nonmatching duplicate headers
		******************************************************************************/
		If (@intRecCnt > 1)
		BEGIN
			Set @varLogMsg = 'Fatal - duplicate header record found'

			Set @varRuleNumber = '1911'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_251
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
				@varFieldName,
				NULL
			Set @varLogMsg = @varLogMsg
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		End

		/*****************************************************************************
		Check for nonmatching Customer Name
		******************************************************************************/
		/*	Right now this is being cheked in the pre-load portion Larry is working on
				we can look after of where this should reside
				if we do add this here the code will need logging added
				this code is working other than adding the names to the existing rules
				Larry created a new rule for this that we can remove
		Select @intNameMatch = Count(*)
			From DataIOTCSValidationHeader_251 HDR
			Inner Join mapTCSCustomerConfig TCC
				on TCC.CustomerNumber = HDR.CustomerNumber
				AND (TCC.CustomerName = HDR.CustomerName
					or TCC.CustomerName = NULL)
		Where mapJobID = @intJobSID
			AND mapErrorCode is NULL

		If @intNameMatch = 0
		BEGIN
			Set @varLogMsg = 'Warning - Customer name mismatch'

			Set @varRuleNumber = '1084'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_251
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
				@varFieldName,
				NULL
			Set @varLogMsg = @varLogMsg
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		End
		This is the ending of the Customer Name check */

		/*****************************************************************************
		Verify Customernumber
		******************************************************************************/
		Set @varLogMsg = 'Verify CustomerNumber'
		Select @varCustomerNumber = CustomerNumber
			From DataIOTCSValidationHeader_251
			Where mapJobID = @intJobSID
				AND mapErrorCode is NULL
		
		Select @intRecCnt = Count(CustomerNumber)
		From mapTCSCustomerConfig
		Where CustomerNumber = @varCustomerNumber
		
		If @intRecCnt = 0
		BEGIN
			Set @varLogMsg = 'Cusotmer Number Header record does not match any in TCSCustomerConfig'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
			Set @varRuleNumber = '1097'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_251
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
				@varFieldName,
				@varCustomerNumber
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		End
		
		/*****************************************************************************
		Verify Enrollment Type
		******************************************************************************/
		Set @varLogMsg = 'Verify Enrollment Type'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		Select @varEnrollType = EnrollmentType
			From DataIOTCSValidationHeader_251
			Where mapJobID = @intJobSID
				AND mapErrorCode is NULL
		
		If @varEnrollType != '1'
		BEGIN
			Set @varLogMsg = 'Fatal - Enrollment Type invalid'
			
			Set @varRuleNumber = '1912'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_251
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
				@varFieldName,
				@varEnrollType
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		End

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