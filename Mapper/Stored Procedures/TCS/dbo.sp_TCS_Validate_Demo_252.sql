Create Procedure stage.sp_TCS_Validate_Demo_252 (
	@intEmployersID as int,
	@intJobsID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose: This will execute the rules for the Demographic record

Inputs: EmployersID
		JobID
		LoadLogID
		TestMode

Returns: None

Authors: Gopala May 24, 2020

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

EXEC dbo.sp_TCS_Validate_Demo @intEmployersID,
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
		Create and Initialize additional variables
		******************************************************************************/
		Declare @varRecordType varchar(2)
		Set @varrecordType = '02'
		Declare @varRuleNumber varchar(10)
		Declare @varErrorMSG varchar(500)
		Declare @intSeverity int
		Declare @varFieldName varchar(100)
		Declare @varHdrCustomerNumber varchar(9)
		Declare @varTrlCustomerNumber varchar(9)
		Declare @intRecCnt int
		Declare @intDupCnt int
		Declare @intTCSAuditLogID int
		Declare @varFileVersion varchar(20)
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
									
		Select @varHdrCustomerNumber = CustomerNumber,
		       	/*  @varFileVersion = CASE WHEN FileVersion like '%ADI%' THEN 'ADI' ELSE 'TCS' END */

			   @varFileVersion = 
				CASE 
					WHEN FileVersion like '%-ADI%' THEN 'ADI' 
					WHEN FileVersion like '%-LMRA%' THEN 'ADI' 
					WHEN FileVersion like '%-VER1%' THEN 'ADI' 
					WHEN FileVersion like '%-HRC%' THEN 'ADI' 
				ELSE 'TCS' END

			From DataIOTCSValidationHeader_252
		Where mapJobID = @intJobSID
			AND mapErrorCode is NULL
		Set @varLogMsg = @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Duplicate Demographic check logic is as follows:
		1. Identify if the File is coming from an ADI source or TCS source
		2. If TCS source
			a. Identical duplicates (all fields match) - error out one (no error record inserted into error table)
			b. non-identical duplicates (only employeeid matches) - error out duplicates and insert into error table
			
		3. If ADI source
			a. Identical duplicates (all fields match) - error out one (no error record inserted into error table)
				Update trailer record to match the new total
			b. Duplicates with different Tobacco use flag - Error priority sequence "Y", "N" and " ". 
				Update trailer record to match the new total
			c. Duplicates with different Spouse DOB - Error priority sequence DOB and " " 
				Update trailer record to match the new total

		*****************************************************************************/
		/*****************************************************************************
		Store RecordType, CustomerNumber, EEID and record count of ADI  duplicate Demo records
		Where **EmployeeTobaccoUse** is different - ADI ONLY
		******************************************************************************/
		Set @varLogMsg = 'Locate ADI duplicates and load to #tmp_ADIDemo - Tobacco Use'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Select recordType, CustomerNumber, @varFileVersion AS FileVersion, EmployeeID, Count(RecordType) as RecCnt
			Into #tmp_ADIDemo
		from DataIOTCSValidationDemo_252
		Where mapJobID = @intJobsID
				And mapErrorCode is NULL
				And @varFileVersion = 'ADI'			--- Jay added 6/22/2020
		Group by RecordType, CustomerNumber, EmployeeID,	EmployeeIDType,	EmployeeFirstName, EmployeeMiddleName, 
			EmployeeLastName, StreetAddress1,	StreetAddress2,	StreetAddress3,	City, ResidenceStateProvince, PostalCode,
			CountryCode, WorkStateProvince, DateofBirth, Gender, MaritalStatus, Occupation, HireDate, EmploymentTerminationDate,
			EmploymentStatus, WeeklyScheduledWorkHours, DateofLastSalaryChange, AccommodatesRestrictions, SickPayHours,
			EmployeeTaxpayerID, OriginalHireDate
		Having Count(RecordType) > 1

		Select @intRecCnt = Count(CustomerNumber)
		From #tmp_ADIDemo

		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Error out the ADI Demo records for the EEID from the Temp table based on Tobacco logic
		******************************************************************************/
		--- Jay 6/22/2020 I think this still needs to be tweaked - I believe what needs to be done is to udpate the
		--- Tobacco use indicator for all duplcauite records identified here. If there is a record from the temp table
		--- that is a Y. Update all these records with the Y and get out of this section.
		---				Suggesting this change because looking only at the TobaccoUseInd
		---				will loose diffirent SP DOB if there are any
		Set @varLogMsg = 'Error out the ADI Demo records - Tobacco logic'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		If (@intRecCnt > 0 AND @varFileVersion = 'ADI')
		BEGIN
			Update Demo
				Set Demo.EmployeeTobaccoUse = 'N' 
			From DataIOTCSValidationDemo_252 Demo
				Inner Join #tmp_ADIDemo TMP
					on TMP.EmployeeID = Demo.EmployeeID
			     INNER JOIN DataIOTCSValidationDemo_252 D2
			     		ON D2.mapJobID = @intJobsID
			     		AND D2.EmployeeID = TMP.EmployeeID
			     		AND D2.EmployeeTobaccoUse = 'N'
			Where RecCnt > 1 --AND FileVersion = 'ADI'
				AND Demo.mapJobID = @intJobsID
				AND Demo.mapErrorCode is NULL
				AND ISNULL(Demo.EmployeeTobaccoUse,'') = ''

		--- Jay 6/22/2020 same comment as above now looking for a records with N and update all records to N
			Update Demo
				Set Demo.EmployeeTobaccoUse = 'Y' 
			From DataIOTCSValidationDemo_252 Demo
				Inner Join #tmp_ADIDemo TMP
					on TMP.EmployeeID = Demo.EmployeeID
			     INNER JOIN DataIOTCSValidationDemo_252 D2
			     		ON D2.mapJobID = @intJobsID
			     		AND D2.EmployeeID = TMP.EmployeeID
			     		AND D2.EmployeeTobaccoUse = 'Y'
			Where RecCnt > 1 --AND FileVersion = 'ADI'
				AND Demo.mapJobID = @intJobsID
				AND Demo.mapErrorCode is NULL
				AND ISNULL(Demo.EmployeeTobaccoUse,'') != 'Y'

		END
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Insert the Error into mapTCSErrorLog_252, this gets done for each record that 
		was errored out above, it uses the record count in the temp table inserting
		an error until the record count is 1, 1 indicates the one record left - ADI Tobacco only
		******************************************************************************/		
		--- Jay 6/22/2020 this error insertion can be removed, there is no error message associated for rule 1110c
		Set @varLogMsg = 'Insert Error Message to mapTCSErrorLog_252 ADI - Tobacco dup Demos'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/*********** commented out as unnecessary
		If (@intRecCnt > 0 AND @varFileVersion = 'ADI')
		BEGIN
		
		--	First get the Rule, message and severity from Job Data Config 
			Set @varRuleNumber = '1110c'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

		-- Insert a record into mapTCSErrorLog_252 for each record in Temp having a RecordCount > 1 
			InsertNxtADIDupMSG:
			Insert INTO mapTCSErrorLog_252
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
				TMP.EmployeeID,
				'EmployeeID',
				RTRIM(TMP.EmployeeID),
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				NULL,
				NULL
			From #tmp_ADIDemo TMP
			Where RecCnt > 1 AND FileVersion = 'ADI'
			
		-- Subtract 1 from RecordCount in Temp where the RecordCount > 1 
			Update #tmp_ADIDemo
				Set RecCnt = Cast(RecCnt as int) - 1
			Where RecCnt > 1
			
		-- Get the highest recordCount from Temp 
			Select @intRecCnt = max(RecCnt)
				from #tmp_ADIDemo
*********/								
		/*****************************************************************************
		Update Trailer Demo totals if ADI file and contains tobacco duplicates - ADI ONLY
		******************************************************************************/
		--- Jay 6/22/2020 this should wait and be done following the Exact duplciate section.

/******* commented as unnecessary
			If @varFileVersion = 'ADI'
			BEGIN
			Update TRL
			       Set TRL.TotalIndividualBasicDataRecords = TRL.TotalIndividualBasicDataRecords - 
			       	(SELECT sum(RecCnt) from #tmp_ADIDemo)
			From DataIOTCSValidationTrailer_252 TRL
			Where mapJobID = @intJobsID
			       And mapErrorCode is NULL
			END

		-- If the highest Record Count > 1 go back and insert more rows into mapTCSErrorLog_252 
			If @intRecCnt > 1 
			Begin
				GoTo InsertNxtADIDupMSG
			END
		
			Drop Table #tmp_ADIDemo
			
		END
*************/
		Drop table #tmp_ADIDemo

		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		*****************************************************************************/
		/*****************************************************************************
		Store RecordType, CustomerNumber, EEID and record count of ADI  duplicate Demo records
		Where **Spouse DOB** is different - ADI ONLY
		******************************************************************************/
		--- Jay 6/22/2020 see comments on TobaccoUseIND, the same thing can be done for SP DOB#
		--- then fall into the exact dup check and update the trailer record counts only once.
		Set @varLogMsg = 'Locate ADI duplicates and load to #tmp_ADIDemo - Spouse DOB'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Select recordType, CustomerNumber, @varFileVersion AS FileVersion, EmployeeID, Count(RecordType) as RecCnt
			Into #tmp_ADISPDemo
		from DataIOTCSValidationDemo_252
		Where mapJobID = @intJobsID
				And mapErrorCode is NULL
		Group by RecordType, CustomerNumber, EmployeeID,	EmployeeIDType,	EmployeeFirstName, EmployeeMiddleName, 
			EmployeeLastName, StreetAddress1,	StreetAddress2,	StreetAddress3,	City, ResidenceStateProvince, PostalCode,
			CountryCode, WorkStateProvince, DateofBirth, Gender, MaritalStatus, Occupation, HireDate, EmploymentTerminationDate,
			EmploymentStatus, WeeklyScheduledWorkHours, DateofLastSalaryChange, AccommodatesRestrictions, SickPayHours,
			EmployeeTaxpayerID, OriginalHireDate, EmployeeTobaccoUse
		Having Count(RecordType) > 1

		Select @intRecCnt = Count(CustomerNumber)
		From #tmp_ADISPDemo

		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Error out the ADI Demo records for the EEID from the Temp table based on **Spouse DOB** 
		******************************************************************************/		
		Set @varLogMsg = 'Error out the ADI Demo records - **Spouse DOB**'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		If (@intRecCnt > 0 AND @varFileVersion = 'ADI')
		BEGIN
			Update Demo
				Set Demo.SpouseDateofBirth = D2.SpouseDateofBirth
			From DataIOTCSValidationDemo_252 Demo
				Inner Join #tmp_ADISPDemo TMP
					on TMP.EmployeeID = Demo.EmployeeID
			     INNER JOIN DataIOTCSValidationDemo_252 D2
			     		ON D2.mapJobID = @intJobsID
			     		AND D2.EmployeeID = TMP.EmployeeID
			     		AND ISNULL(D2.SpouseDateofBirth,'') != ''
			Where RecCnt > 1 --AND FileVersion = 'ADI'
				AND Demo.mapJobID = @intJobsID
				AND Demo.mapErrorCode is NULL
				AND ISNULL(Demo.SpouseDateofBirth,'') = ''
		END
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Insert the Error into mapTCSErrorLog_252, this gets done for each record that 
		was errored out above, it uses the record count in the temp table inserting
		an error until the record count is 1, 1 indicates the one record left - ADI **Spouse DOB** 
		******************************************************************************/		
		Set @varLogMsg = 'Insert Error Message to mapTCSErrorLog_252 ADI - **Spouse DOB** dup Demos'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
/**** commented as not needed
		If (@intRecCnt > 0 AND @varFileVersion = 'ADI')
		BEGIN
		
		--	First get the Rule, message and severity from Job Data Config 
			Set @varRuleNumber = '1110c'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

		-- Insert a record into mapTCSErrorLog_252 for each record in Temp having a RecordCount > 1 
			InsertNxtADIDupMSG1:
			Insert INTO mapTCSErrorLog_252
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
				TMP.EmployeeID,
				'EmployeeID',
				RTRIM(TMP.EmployeeID),
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				NULL,
				NULL
			From #tmp_ADISPDemo TMP
			Where RecCnt > 1 AND FileVersion = 'ADI'
			
		-- Subtract 1 from RecordCount in Temp where the RecordCount > 1 
			Update #tmp_ADISPDemo
				Set RecCnt = Cast(RecCnt as int) - 1
			Where RecCnt > 1
			
		-- Get the highest recordCount from Temp 
			Select @intRecCnt = max(RecCnt)
				from #tmp_ADISPDemo
*********/
		/*****************************************************************************
		Update Trailer Demo totals if ADI file and contains **Spouse DOB**  duplicates - ADI ONLY
		******************************************************************************/
/****** commented out as unnecessary

			If @varFileVersion = 'ADI'
			BEGIN
			Update TRL
			       Set TRL.TotalIndividualBasicDataRecords = TRL.TotalIndividualBasicDataRecords - 
			       	(SELECT sum(RecCnt) from #tmp_ADISPDemo)
			From DataIOTCSValidationTrailer_252 TRL
			Where mapJobID = @intJobsID
			       And mapErrorCode is NULL
			END

		-- If the highest Record Count > 1 go back and insert more rows into mapTCSErrorLog_252 
			If @intRecCnt > 1 
			Begin
				GoTo InsertNxtADIDupMSG1
			END
		
			Drop Table #tmp_ADISPDemo
			
		END

		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
*****/

	/*****************************************************************************
		Store RecordType, CustomerNumber, EEID and record count of any full 
		matching duplicate Demo records (ALL Fields) - Both TCS and ADI
		******************************************************************************/
		Set @varLogMsg = 'Locate FULL duplicates and load to #tmp_Demo'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Select recordType, CustomerNumber, @varFileVersion AS FileVersion, EmployeeID, Count(RecordType) as RecCnt
			Into #tmp_Demo
		from DataIOTCSValidationDemo_252
		Where mapJobID = @intJobsID
				And mapErrorCode is NULL
		Group by RecordType, CustomerNumber, EmployeeID,	EmployeeIDType,	EmployeeFirstName, EmployeeMiddleName, 
			EmployeeLastName, StreetAddress1,	StreetAddress2,	StreetAddress3,	City, ResidenceStateProvince, PostalCode,
			CountryCode, WorkStateProvince, DateofBirth, Gender, MaritalStatus, Occupation, HireDate, EmploymentTerminationDate,
			EmploymentStatus, WeeklyScheduledWorkHours, DateofLastSalaryChange, AccommodatesRestrictions, SickPayHours,
			EmployeeTaxpayerID, OriginalHireDate, EmployeeTobaccoUse, SpouseDateofBirth
		Having Count(RecordType) > 1

		Select @intRecCnt = Count(CustomerNumber)
		From #tmp_Demo

		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Error out the greater number Demo records for the EEID from the Temp table
		******************************************************************************/		
		Set @varLogMsg = 'Remove any duplicate Demos Identified'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		If @intRecCnt > 0
		BEGIN
			If @varFileVersion != 'ADI'
			BEGIN
			Update Demo
				Set Demo.mapErrorCode = 99
			From DataIOTCSValidationDemo_252 Demo
				Inner Join #tmp_Demo TMP
					on TMP.EmployeeID = Demo.EmployeeID
			Where Demo.mapJobID = @intJobsID
				AND Demo.mapErrorCode is NULL
				AND TMP.EmployeeID = Demo.EmployeeID
				AND Demo.mapRecordID > (select min(mapRecordID) from DataIOTCSValidationDemo_252     
											WHERE mapJobID = @intJobsID
												AND EmployeeID = Demo.EmployeeID
												AND mapErrorCode is NULL)
			END
			/*** Jay added code to delete the Demos when it is an ADI file rather than error them out ***/
			If @varFileVersion = 'ADI'
			BEGIN
			Delete Demo
			From DataIOTCSValidationDemo_252 Demo
				Inner Join #tmp_Demo TMP
					on TMP.EmployeeID = Demo.EmployeeID
			Where Demo.mapJobID = @intJobsID
				AND Demo.mapErrorCode is NULL
				AND TMP.EmployeeID = Demo.EmployeeID
				AND Demo.mapRecordID > (select min(mapRecordID) from DataIOTCSValidationDemo_252     
											WHERE mapJobID = @intJobsID
												AND EmployeeID = Demo.EmployeeID
												AND mapErrorCode is NULL)
			END
		END
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Insert the Error into mapTCSErrorLog_252, this gets done for each record that 
		was errored out above, it uses the record count in the temp table inserting
		an error until the record count is 1, 1 indicates the one record left
		******************************************************************************/		
		Set @varLogMsg = 'Insert Error Message to mapTCSErrorLog_252 matching dup Demos'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*   Update  Error file for TCS ONLY  */
		If (@intRecCnt > 0)
		BEGIN
			If @varFileVersion != 'ADI'
			Begin
				/*	First get the Rule, message and severity from Job Data Config */
				Set @varRuleNumber = '1110b'
				Select @varFieldName = Field2,
					@varErrorMSG = Field3,
					@intSeverity = Cast(Field4 AS INT)
				from mapJobDataConfig
				Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
					AND Field1 = @varRuleNumber

			/* Insert a record into mapTCSErrorLog_252 for each record in Temp having a RecordCount > 1 */
				InsertNxtDupMSG:
				Insert INTO mapTCSErrorLog_252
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
					TMP.EmployeeID,
					'EmployeeID',
					RTRIM(TMP.EmployeeID),
					@varRuleNumber,
					@varErrorMSG,
					@intSeverity,
					NULL,
					NULL
				From #tmp_Demo TMP
				Where RecCnt > 1 --AND FileVersion = 'TCS'

			/* Subtract 1 from RecordCount in Temp where the RecordCount > 1 */
				Update #tmp_Demo
					Set RecCnt = Cast(RecCnt as int) - 1
				Where RecCnt > 1
			
			/* Get the highest recordCount from Temp */
				Select @intRecCnt = max(RecCnt)
					from #tmp_Demo

			/* If the highest Record Count > 1 go back and insert more rows into mapTCSErrorLog_252 */
				If @intRecCnt > 1 
				Begin
					GoTo InsertNxtDupMSG
				END
		
 				Drop Table #tmp_Demo
			END

		/*****************************************************************************
		Update Trailer Demo totals if ADI file and contains exact duplicates - ADI ONLY
		******************************************************************************/
			If @varFileVersion = 'ADI'
			BEGIN
			Update TRL
			       Set TRL.TotalIndividualBasicDataRecords = 
						(Select count(EmployeeID) from DataIOTCSValidationDemo_252
							Where mapJobID = @intJobsID)
			From DataIOTCSValidationTrailer_252 TRL
			Where mapJobID = @intJobsID
			       And mapErrorCode is NULL
			END
		END

		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		--- Jay 6/22/2020 this needs to be done after the full duplcaite check. If there are full dups
		--- they will be identified here when they shoudlnt be.
		/*****************************************************************************
		Duplicates for EmployeeID only - other fields do not match
		*****************************************************************************/
		/*****************************************************************************
		Store RecordType, CustomerNumber, EEID and record count of any remaining 
		duplicates, group by RecordType, CustomerNumber and EEID, this returns the 
		records were something doesn't match		
		******************************************************************************/
		Set @varLogMsg = 'Locate nonmatching duplicate Demo records and load to #tmp_DemoNonMatch'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Select recordType, CustomerNumber, EmployeeID, Count(RecordType) as RecCnt
			Into #tmp_DemoNonMatch
		from DataIOTCSValidationDemo_252
		Where mapJobID = @intJobsID
			And mapErrorCode is NULL
		Group by recordType, CustomerNumber, EmployeeID
			Having Count(RecordType) > 1

		select @intRecCnt = count(CustomerNumber)
        	From #tmp_DemoNonMatch

		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR								

		/*****************************************************************************
		Insert the Error into mapTCSErrorLog_252, this gets done for each record that 
		was identified above, since the information doesn't match we need to run the
		rules on the rest of the fields so records are NOT errored out
		the same is done here as was done for matching dups an error is inserted until
		the record count is 1, 1 indicates the one record left
		******************************************************************************/		
		If @intRecCnt > 0
		BEGIN
			Set @varLogMsg = 'Insert Error Message to mapTCSErrorLog_252 for non-matching dup Demos'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*	First get the Rule, message and severity from Job Data Config */
			Set @varRuleNumber = '1110'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

		/* Insert a record into mapTCSErrorLog_252 for each record in Temp having a RecordCount > 1 */			
			InsertNxtDupMSGNonDup:
			Insert INTO mapTCSErrorLog_252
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
				TMP.EmployeeID,
				'EmployeeID',
				RTRIM(TMP.EmployeeID),
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				NULL,
				NULL
			From #tmp_DemoNonMatch TMP
			Where RecCnt > 1
			
		/* Subtract 1 from RecordCount in Temp where the RecordCount > 1 */
			Update #tmp_DemoNonMatch
				Set RecCnt = Cast(RecCnt as int) - 1
			Where RecCnt > 1
			
		/* Get the highest recordCount from Temp */
			select @intRecCnt = max(RecCnt)
				from #tmp_DemoNonMatch
				
		/* If the highest Record Count > 1 go back and insert more rows into mapTCSErrorLog_252 */				
			If @intRecCnt > 1
			Begin
				GoTo InsertNxtDupMSGNonDup
			END

			Drop Table #tmp_DemoNonMatch
			
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		END

		/*****************************************************************************
		Check Demo records Customer Number against the one from the Header
		******************************************************************************/
		Set @varLogMsg = 'Check Demo Customer Number'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		If @varHdrCustomerNumber != '         '
		BEGIN
			Set @varRuleNumber = '1131'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

			Insert INTO mapTCSErrorLog_252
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
				Demo.EmployeeID,
				'EmployeeID',
				RTRIM(Demo.EmployeeID),
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				'Demo',			--- Overriding field name as this rule is used for all record types
				Demo.CustomerNumber
			from DataIOTCSValidationDemo_252 Demo
			Where Demo.mapJobID = @intJobsID
				And Demo.mapErrorCode is NULL
				And Demo.CustomerNumber != @varHdrCustomerNumber
		END
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		

/***********************************************************************************************
BEGIN VALIDATION
***********************************************************************************************/

              /*****************************************************************************
              Validate EE ID Type
              ******************************************************************************/
              Set @varLogMsg = 'Valid EEID Type Rule# 1001'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1001'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			  Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.EmployeeIDType
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     And EmployeeIDType NOT IN ('EEID', 'SSN')
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

             /*****************************************************************************
              Validate SSN
              ******************************************************************************/
/*
              Set @varLogMsg = 'Valid SSN Rule# 1002'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1002'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			  Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				 AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.EmployeeID
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     And EmployeeIDType = 'SSN'
                     And (LEN(D.EmployeeID) != 9 or 
                           (ISNUMERIC(D.EmployeeID) = 0))
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/
              /*****************************************************************************
              Validate EE ID 
              ******************************************************************************/
              Set @varLogMsg = 'Valid EEID Rule# 1003'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1003'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			  Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.EmployeeID
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                ---     And EmployeeIDType = 'EEID' Jay commented out 6/22/2020
                     And LEN(ISNULL(D.EmployeeID,'')) !> 0 --- Jay updated 6/22/2020 adding '!'
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


              /*****************************************************************************
              Validate EE DOB
              ******************************************************************************/
              Set @varLogMsg = 'Valid DateOfBirth Rule# 1004'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1004'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			  Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.DateOfBirth
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
             		AND ((ISNULL(D.DateOfBirth,'') = '')
		     	OR (ISDATE(D.DateOfBirth) = 0 AND LEN(D.DateOfBirth) != 0)
			 OR (ISDATE(D.DateOfBirth) = 1) AND LEN(D.DateOfBirth) != 10)
			 OR (ISDATE(D.DateOfBirth) = 1) AND LEN(D.DateOfBirth) = 10 
     		     	AND (SUBString(D.DateOfBirth,3,1) != '/' OR  
				SUBSTRING(D.DateOfBirth,6,1) != '/')
             
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              /*****************************************************************************
              Validate EE DOB - Hospital Initiative
              ******************************************************************************/
              Set @varLogMsg = 'Valid DateOfBirth Hospital Rule# 1005'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1005'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

		SELECT D.EmployeeID as EmployeeID, D.DateofBirth as DateofBirth , C.EffectiveDateofEmployeeCoverage as EffectiveDateofEmployeeCoverage
			INTO #tmpHospital
    		FROM DataIOTCSValidationDemo_252 D
 			  	INNER JOIN DataIOTCSValidationCoverage_252 C 
 					ON  C.mapJobID = D.mapJobID
                      			AND C.EmployeeID = D.EmployeeID
                      			AND C.Product in ('0822', '0824', '0825')
                      			AND ISDATE(C.EffectiveDateofEmployeeCoverage) = 1
			        left outer Join mapTCSErrorLog_252 ERR
				     On ERR.mapJobID = D.mapJobID
				     And ERR.UniqueValue = RTRIM(D.EmployeeID)
				     And ERR.RuleNumber IN ('1004','1006','1007')
	      Where D.mapJobID = @intJobsID
                      And D.mapErrorCode is NULL
                      AND ISDATE(D.DateofBirth) = 1
                      And ERR.RuleNumber is NULL
 
 	      Insert INTO mapTCSErrorLog_252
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
                     t.EmployeeID,
                     'EmployeeID',
                     RTRIM(t.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     t.DateOfBirth
              from #tmpHospital t
              Where cast(datediff(day, cast(t.dateofbirth as date), cast(getdate() as date)) as int)/365  NOT BETWEEN 16 AND 99
             
              DROP TABLE #tmpHospital
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


              /*****************************************************************************
              Validate EE Employment Termination Date
              ******************************************************************************/
              Set @varLogMsg = 'Valid EmploymentTerminationDate Rule# 1012'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1012'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.EmploymentTerminationDate
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
    		     And D.EmploymentTerminationDate != Replicate(' ',10) --- Jay added 6/22/2020
		     And ((SUBString(D.EmploymentTerminationDate,3,1) != '/' OR  
						     SUBSTRING(D.EmploymentTerminationDate,6,1) != '/')  or
						     ISDATE(D.EmploymentTerminationDate) = 0)
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              /*****************************************************************************
              Validate EE CI Spouse Indicator
              ******************************************************************************/
              Set @varLogMsg = 'Valid CI Spouse DOB Rule# 1029'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1029'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.SpouseDateofBirth
              from DataIOTCSValidationDemo_252 D
			  Where D.mapJobID = @intJobsID
				And D.mapErrorCode is NULL
				And Exists (SELECT C.EmployeeID FROM DataIOTCSValidationCoverage_252 C 
                     			WHERE C.mapJobID = @intJobsID
                     				AND C.EmployeeID = D.EmployeeID
                     				AND C.Product in ('0822','0824', '0825')
                     				And C.mapErrorCode is NULL)
				And ((ISNULL(D.SpouseDateofBirth,'') != '')
					And ((LEN(D.SpouseDateofBirth) != 10 OR
						SUBString(D.SpouseDateofBirth,3,1) != '/' OR  
						SUBSTRING(D.SpouseDateofBirth,6,1) != '/')  OR
						ISDATE(D.SpouseDateofBirth) = 0))
 
 /*
				Where D.mapJobID = @intJobsID
				And D.mapErrorCode is NULL
            	AND ((ISNULL(D.SpouseDateofBirth,'') != '')
		     		AND (ISDATE(D.SpouseDateofBirth) = 0 AND LEN(D.SpouseDateofBirth) != 0)
						OR (ISDATE(D.SpouseDateofBirth) = 1) AND LEN(D.SpouseDateofBirth) != 10)
						OR (ISDATE(D.SpouseDateofBirth) = 1) AND LEN(D.SpouseDateofBirth) = 10 
     		     	AND (SUBString(D.SpouseDateofBirth,3,1) != '/' OR  
						SUBSTRING(D.SpouseDateofBirth,6,1) != '/')
                     And Exists
                     (SELECT C.EmployeeID FROM DataIOTCSValidationCoverage_252 C 
                     		WHERE C.mapJobID = @intJobsID
                     		AND C.EmployeeID = D.EmployeeID
                     		AND C.Product in ('0822','0824', '0825')
---                    		AND C.SpouseIndicator = 'Y'
                     		And C.mapErrorCode is NULL
                     ) */
             
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              /*****************************************************************************
              Validate Employee Tax PayerID 
              ******************************************************************************/
              Set @varLogMsg = 'Valid Employee Tax PayerID  Rule# 1060'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1060'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.EmployeeTaxpayerID
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     And (LEN(ISNULL(D.EmployeeTaxpayerID,'')) != 9 or 
                 (ISNUMERIC(D.EmployeeTaxpayerID) = 0) OR D.EmployeeTaxpayerID LIKE '%[^0-9]%')
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
 
             /*****************************************************************************
              Validate EE Country Code
              ******************************************************************************/
              Set @varLogMsg = 'Valid Country Code Rule# 1063'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1063'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.CountryCode
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND NOT Exists (SELECT J.JuristictionType FROM TCS_JuristictionCode J WHERE J.JuristictionType = 'CR'
                     			AND J.JuristictionCode = D.CountryCode)
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	      /*****************************************************************************
              Validate EE DateofLastSalaryChange
              ******************************************************************************/
              Set @varLogMsg = 'Valid DateofLastSalaryChange Rule# 1064'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1064'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
           @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.DateofLastSalaryChange
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
             		AND ((ISNULL(D.DateofLastSalaryChange,'') != '')
		     AND	 (ISDATE(D.DateofLastSalaryChange) = 0 AND LEN(D.DateofLastSalaryChange) != 0)
			 OR (ISDATE(D.DateofLastSalaryChange) = 1) AND LEN(D.DateofLastSalaryChange) != 10)
			 OR (ISDATE(D.DateofLastSalaryChange) = 1) AND LEN(D.DateofLastSalaryChange) = 10 
     		     	AND (SUBString(D.DateofLastSalaryChange,3,1) != '/' OR  
				SUBSTRING(D.DateofLastSalaryChange,6,1) != '/')

              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

             /*****************************************************************************
              Validate EE HireDate
              ******************************************************************************/
              Set @varLogMsg = 'Valid HireDate Rule# 1065'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1065'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.HireDate
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.HireDate,'') = '' 
		     OR (ISDATE(D.HireDate) = 1) AND LEN(D.HireDate) != 10)
		     OR (ISDATE(D.HireDate) = 0)
     		     OR (SUBString(D.HireDate,3,1) != '/' OR  
				SUBSTRING(D.HireDate,6,1) != '/')

              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

             /*****************************************************************************
              Validate EE OriginalHireDate
              ******************************************************************************/
              Set @varLogMsg = 'Valid OriginalHireDate Rule# 1066'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1066'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.OriginalHireDate
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
             		AND ((ISNULL(D.OriginalHireDate,'') != '')
		     	AND (ISDATE(D.OriginalHireDate) = 0 AND LEN(D.OriginalHireDate) != 0)
			 OR (ISDATE(D.OriginalHireDate) = 1) AND LEN(D.OriginalHireDate) != 10)
			 OR (ISDATE(D.OriginalHireDate) = 1) AND LEN(D.OriginalHireDate) = 10 
     		     	AND (SUBString(D.OriginalHireDate,3,1) != '/' OR  
				SUBSTRING(D.OriginalHireDate,6,1) != '/')
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

             /*****************************************************************************
              Validate EE Residence State
              ******************************************************************************/
              Set @varLogMsg = 'Valid Residence State Rule# 1067'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1067'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.ResidenceStateProvince
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     And ((CountryCode = 'US' 
                     AND NOT Exists (SELECT J.JuristictionType FROM TCS_JuristictionCode J WHERE J.JuristictionType = 'ST'
                     			AND J.JuristictionCode = D.ResidenceStateProvince))
 		     Or (CountryCode = 'CA' and NOT Exists (SELECT J.JuristictionType FROM TCS_JuristictionCode J WHERE J.JuristictionType = 'PR'
                                         AND J.JuristictionCode = D.ResidenceStateProvince)))
             
              Set @varLogMsg = @varLogMsg + ' - Complete'
    Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

             /*****************************************************************************
              Validate EE Postal Code
              ******************************************************************************/
              Set @varLogMsg = 'Valid Postal Code Rule# 1068'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1068'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.PostalCode
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     And ((LEN(D.PostalCode) not in (5,9,10,11)				--- 11/11/20 Jay added LEN of 11
			  or  (LEN(D.PostalCode)  in (5,9,11) AND ISNUMERIC(D.PostalCode) = 0) --- 11/11/20 Jay added LEN of 11
                          or (LEN(D.PostalCode) = 10 AND SUBSTRING(D.PostalCode,6,1) != '-')))
                     AND D.CountryCode = 'US'

              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

             /*****************************************************************************
              Validate EE Work State
              ******************************************************************************/
              Set @varLogMsg = 'Valid Work State Rule# 1069'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1069'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
            @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.WorkStateProvince
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     And CountryCode in ('US', 'CA')
                     AND NOT Exists (SELECT J.JuristictionType FROM TCS_JuristictionCode J WHERE J.JuristictionType = 'ST'
                                         AND J.JuristictionCode = D.WorkStateProvince)
                     AND NOT Exists (SELECT J.JuristictionType FROM TCS_JuristictionCode J WHERE J.JuristictionType = 'PR'
                                         AND J.JuristictionCode = D.WorkStateProvince)
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              /*****************************************************************************
              Validate EE City
              ******************************************************************************/
              Set @varLogMsg = 'Valid City Rule# 1070'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1070'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.City
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     And LEN(ISNULL(D.City,'')) < 1
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

               /*****************************************************************************
              Validate EE Street Address 1
              ******************************************************************************/
              Set @varLogMsg = 'Valid Street Address 1 Rule# 1071'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1071'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.StreetAddress1
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     And LEN(D.StreetAddress1) < 1
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

                /*****************************************************************************
              Validate EE Weekly Scheduled Work Hours
              ******************************************************************************/
              Set @varLogMsg = 'Weekly Scheduled Work Hours Rule# 1072'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1072'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.WeeklyScheduledWorkHours
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     And (LEN(ISNULL(D.WeeklyScheduledWorkHours,'')) < 1 OR ISNUMERIC(D.WeeklyScheduledWorkHours) = 0
                          OR D.WeeklyScheduledWorkHours LIKE '%[^0-9]%')
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


                /*****************************************************************************
              Validate EE SickPayHours
              ******************************************************************************/
              Set @varLogMsg = 'SickPayHours Rule# 1073'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1073'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.SickPayHours
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
					 And D.SickPayHours != '      '			--- Jay added 11/3/2020
                     And (LEN(ISNULL(D.SickPayHours,'')) < 1 OR ISNUMERIC(D.SickPayHours) = 0
                       OR ltrim(rtrim(D.SickPayHours)) LIKE '%[^0-9]%')
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              /*****************************************************************************
              Validate EE Postal Code - Canada 6 digits
              ******************************************************************************/
              Set @varLogMsg = 'Valid Postal Code 0 Rule# 1074'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1074'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.PostalCode
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                      AND D.CountryCode = 'CA'
                     AND LEN(ISNULL(D.PostalCode,'')) NOT BETWEEN '6' AND '7'
			  --- Jay 6/22/2020 possible Where to allow just one set of code for CA Postal:
				/*
			  Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                      AND D.CountryCode = 'CA'
                     AND (
								(
									LEN(ISNULL(D.PostalCode,'')) NOT BETWEEN 6 AND 7
								)
						or
								(
									(LEN(ISNULL(D.PostalCode,'')) = 6)
									AND NOT (SUBSTRING(D.PostalCode,1,1) BETWEEN 'A' AND 'Z') AND
											(SUBSTRING(D.PostalCode,2,1) BETWEEN '0' AND '9') AND
											(SUBSTRING(D.PostalCode,3,1) BETWEEN 'A' AND 'Z') AND
											(SUBSTRING(D.PostalCode,4,1) BETWEEN '0' AND '9') AND
											(SUBSTRING(D.PostalCode,5,1) BETWEEN 'A' AND 'Z') AND
											(SUBSTRING(D.PostalCode,6,1) BETWEEN '0' AND '9')
								)
						or
								(
									(LEN(ISNULL(D.PostalCode,'')) = 7)
									AND NOT (SUBSTRING(D.PostalCode,1,1) BETWEEN 'A' AND 'Z') AND
											(SUBSTRING(D.PostalCode,2,1) BETWEEN '0' AND '9') AND
											(SUBSTRING(D.PostalCode,3,1) BETWEEN 'A' AND 'Z') AND
											(SUBSTRING(D.PostalCode,4,1) = ' ') AND
											(SUBSTRING(D.PostalCode,5,1) BETWEEN '0' AND '9') AND
											(SUBSTRING(D.PostalCode,6,1) BETWEEN 'A' AND 'Z') AND
											(SUBSTRING(D.PostalCode,7,1) BETWEEN '0' AND '9')
								)
						)
				*/			  
           
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

             Set @varLogMsg = 'Valid Postal Code 1 Rule# 1074'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1074'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.PostalCode
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                      AND D.CountryCode = 'CA'
                     AND LEN(ISNULL(D.PostalCode,'')) = 6
                     AND NOT 	((SUBSTRING(D.PostalCode,1,1) BETWEEN 'A' AND 'Z') AND
			 	(SUBSTRING(D.PostalCode,2,1) BETWEEN '0' AND '9') AND
			 	(SUBSTRING(D.PostalCode,3,1) BETWEEN 'A' AND 'Z') AND
			 	(SUBSTRING(D.PostalCode,4,1) BETWEEN '0' AND '9') AND
			 	(SUBSTRING(D.PostalCode,5,1) BETWEEN 'A' AND 'Z') AND
			 	(SUBSTRING(D.PostalCode,6,1) BETWEEN '0' AND '9'))
           
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              /*****************************************************************************
              Validate EE Postal Code - Canada 7 digits
              ******************************************************************************/
              Set @varLogMsg = 'Valid Postal Code 2 Rule# 1074'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1074'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.PostalCode
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND D.CountryCode = 'CA'
                     AND LEN(ISNULL(D.PostalCode,'')) = 7
                     AND NOT 	((SUBSTRING(D.PostalCode,1,1) BETWEEN 'A' AND 'Z') AND
			 	(SUBSTRING(D.PostalCode,2,1) BETWEEN '0' AND '9') AND
			 	(SUBSTRING(D.PostalCode,3,1) BETWEEN 'A' AND 'Z') AND
			 	(SUBSTRING(D.PostalCode,4,1) = ' ') AND
			 	(SUBSTRING(D.PostalCode,5,1) BETWEEN '0' AND '9') AND
			 	(SUBSTRING(D.PostalCode,6,1) BETWEEN 'A' AND 'Z') AND
			 	(SUBSTRING(D.PostalCode,7,1) BETWEEN '0' AND '9'))
             
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

             /*****************************************************************************
              Validate EE against Cov/FMLA1
              ******************************************************************************/
              Set @varLogMsg = 'Cov/FMLA1 Rule# 1079'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1079'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     'FMLA/COV'
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
					 --- Jay changed 6/22/2020
					 And NOT EXISTS
						(Select C.EmployeeID FROM DataIOTCSValidationCoverage_252 C
                     		WHERE C.mapJobID = @intJobsID
                     		AND C.EmployeeID = D.EmployeeID)
					 And NOT EXISTS
						(Select F1.EmployeeID FROM DataIOTCSValidationFMLA1_252 F1
           		WHERE F1.mapJobID = @intJobsID
                     		AND F1.EmployeeID = D.EmployeeID)
					--- End Jay changed
					
					/* Jay commented out 6/22/2020
                     AND EXISTS 
                     (SELECT C.EmployeeID FROM DataIOTCSValidationCoverage_252 C 
                     		WHERE C.mapJobID = @intJobsID
                     		AND C.EmployeeID = D.EmployeeID
                     		And C.mapErrorCode is NULL
                     	UNION ALL
                     	SELECT F1.EmployeeID FROM DataIOTCSValidationFMLA1_252 F1
			        WHERE F1.mapJobID = @intJobsID
                     		AND F1.EmployeeID = D.EmployeeID
                     		And F1.mapErrorCode is NULL
                     )
					End commented out section Jay */
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              /*****************************************************************************
              Validate EE Tobacco Use
              ******************************************************************************/
              Set @varLogMsg = 'EmployeeTobaccoUse Rule# 1095'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     

/* Jay commented out 6/22/2020																	 
			  Set @varRuleNumber = '1095'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.EmployeeTobaccoUse
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     And (ISNULL(D.EmployeeTobaccoUse,'') IN ('', 'N', 'Y'))
			end of commented out section */
			
			--- Jay added 6/22/2020
			Update Demo
				Set Demo.EmployeeTobaccoUse = 'Y'
			From DataIOTCSValidationDemo_252 Demo
			Where Demo.mapJobID = @intJobsID
                    And Demo.mapErrorCode is NULL
                    And Demo.EmployeeTobaccoUse = 'S'
			--- End Jay added code
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
 
             /*****************************************************************************
              Validate EE Spouse DOB
              ******************************************************************************/
              Set @varLogMsg = 'Spouse DOB# 1112'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1112'
              Select @varFieldName = Field2,
                @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog_252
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
                     D.EmployeeID,
                     'EmployeeID',
                     RTRIM(D.EmployeeID),
                     @varRuleNumber,
                     @varErrorMSG,
                     @intSeverity,
                     @varFieldName,
                     D.SpouseDateofBirth
              from DataIOTCSValidationDemo_252 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
		     And (ISNULL(D.SpouseDateofBirth,'') != ''
		     AND ((SUBString(D.SpouseDateofBirth,3,1) != '/' OR  
						     SUBSTRING(D.SpouseDateofBirth,6,1) != '/')  or
						     ISDATE(D.SpouseDateofBirth) = 0))
---                     And Exists (SELECT C.EmployeeID FROM DataIOTCSValidationCoverage_252 C 
						And Not Exists (Select C.EmployeeID FROM DataIOTCSValidationCoverage_252 C 
                     		WHERE C.mapJobID = @intJobsID
                     		AND C.EmployeeID = D.EmployeeID
---                     		AND C.Product NOT IN ('822','824','825')
							AND C.Product IN ('0822','0824','0825')
                     		And C.mapErrorCode is NULL)

		Update D
		       Set D.SpouseDateofBirth = NULL
		from DataIOTCSValidationDemo_252 D
		Where D.mapJobID = @intJobsID
		       And D.mapErrorCode is NULL
		       And (ISNULL(D.SpouseDateofBirth,'') != ''
		       AND ((SUBString(D.SpouseDateofBirth,3,1) != '/' OR  
		       SUBSTRING(D.SpouseDateofBirth,6,1) != '/')  or
		       ISDATE(D.SpouseDateofBirth) = 0))
		       And Not Exists (Select C.EmployeeID FROM DataIOTCSValidationCoverage_252 C 
							 WHERE C.mapJobID = @intJobsID
						  AND C.EmployeeID = D.EmployeeID
						  AND C.Product IN ('0822','0824','0825')
						  And C.mapErrorCode is NULL)
                     		
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
 
             /*****************************************************************************
               Validate EE Tobacco Use CI
               ******************************************************************************/
               Set @varLogMsg = 'EmployeeTobaccoUse Rule# 1113'
               Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                      
               Set @varRuleNumber = '1113'
               Select @varFieldName = Field2,
                      @varErrorMSG = Field3,
                      @intSeverity = Cast(Field4 AS INT)
               from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber
 
               Insert INTO mapTCSErrorLog_252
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
                      D.EmployeeID,
                      'EmployeeID',
                      RTRIM(D.EmployeeID),
                      @varRuleNumber,
                      @varErrorMSG,
                      @intSeverity,
                      @varFieldName,
                      D.EmployeeTobaccoUse
               from DataIOTCSValidationDemo_252 D
               Where D.mapJobID = @intJobsID
                      And D.mapErrorCode is NULL
                      And (D.EmployeeTobaccoUse NOT IN (' ', 'N', 'Y'))
                      AND 
				NOT Exists (SELECT C.EmployeeID FROM DataIOTCSValidationCoverage_252 C 
---			   Exists (SELECT C.EmployeeID FROM DataIOTCSValidationCoverage_252 C 
					WHERE C.mapJobID = @intJobsID
					AND C.EmployeeID = D.EmployeeID
					AND C.Product IN ('0822')
---					AND C.Product NOT IN ('822')
					And C.mapErrorCode is NULL)
               
				Update D2
					Set D2.EmployeeTobaccoUse = ''
				from DataIOTCSValidationDemo_252 D2	
				Where D2.mapJobID = @intJobsID
                      And D2.mapErrorCode is NULL
                      And (D2.EmployeeTobaccoUse NOT IN (' ', 'N', 'Y'))
                      AND 
						NOT Exists (SELECT C.EmployeeID FROM DataIOTCSValidationCoverage_252 C 
										WHERE C.mapJobID = @intJobsID
										AND C.EmployeeID = D2.EmployeeID
										AND C.Product IN ('0822')
										And C.mapErrorCode is NULL)

               Set @varLogMsg = @varLogMsg + ' - Complete'
               Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              /*****************************************************************************
               Validate EE Employee First Name
               ******************************************************************************/
               Set @varLogMsg = 'Valid Employee First Name Rule# 1126'
               Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                      
               Set @varRuleNumber = '1126'
               Select @varFieldName = Field2,
                      @varErrorMSG = Field3,
                      @intSeverity = Cast(Field4 AS INT)
               from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber
 
               Insert INTO mapTCSErrorLog_252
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
                      D.EmployeeID,
                      'EmployeeID',
                      RTRIM(D.EmployeeID),
                      @varRuleNumber,
                      @varErrorMSG,
                      @intSeverity,
                      @varFieldName,
                      D.EmployeeFirstName
               from DataIOTCSValidationDemo_252 D
               Where D.mapJobID = @intJobsID
                      And D.mapErrorCode is NULL
                      And LEN(ISNULL(D.EmployeeFirstName,'')) < 1
               
               Set @varLogMsg = @varLogMsg + ' - Complete'
               Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

            /*****************************************************************************
                Validate EE Employee Last Name
                ******************************************************************************/
                Set @varLogMsg = 'Valid Employee Last Name Rule# 1127'
                Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                       
                Set @varRuleNumber = '1127'
                Select @varFieldName = Field2,
                       @varErrorMSG = Field3,
                       @intSeverity = Cast(Field4 AS INT)
                from mapJobDataConfig
 			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber
  
                Insert INTO mapTCSErrorLog_252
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
                       D.EmployeeID,
                       'EmployeeID',
                       RTRIM(D.EmployeeID),
                       @varRuleNumber,
                       @varErrorMSG,
                       @intSeverity,
                       @varFieldName,
                       D.EmployeeLastName
                from DataIOTCSValidationDemo_252 D
                Where D.mapJobID = @intJobsID
                       And D.mapErrorCode is NULL
                       And LEN(ISNULL(D.EmployeeLastName,'')) < 1
                
                Set @varLogMsg = @varLogMsg + ' - Complete'
                Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
 
 		/*****************************************************************************
		Check the Filler on the Demo record for blanks
		******************************************************************************/
		Set @varLogMsg = 'Check Demo Filler'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1142'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

		Insert INTO mapTCSErrorLog_252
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
			Demo.EmployeeID,
			'EmployeeID/Product',
			RTRIM(Demo.EmployeeID),
			@varRuleNumber,
			Replace(@varErrorMSG,'#XX', @varRecordType),
			@intSeverity,
			@varFieldName,
			Demo.Filler29
		from DataIOTCSValidationDemo_252 Demo
		Where Demo.mapJobID = @intJobsID
			And Demo.mapErrorCode is NULL
			And Demo.Filler29 != ''
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

 	      /*****************************************************************************
              Validation End
              ******************************************************************************/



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