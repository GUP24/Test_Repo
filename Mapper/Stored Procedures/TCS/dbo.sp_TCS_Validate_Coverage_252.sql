Create Procedure stage.sp_TCS_Validate_Coverage_252 (
	@intEmployersID as int,
	@intJobsID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose: This will execute the rules for the Coverage record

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

EXEC dbo.sp_TCS_Validate_Coverage @intEmployersID,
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
		Declare @varRuleNumber varchar(10)
		Declare @varErrorMSG varchar(500)
		Declare @intSeverity int
		Declare @varFieldName varchar(100)
		Declare @varHdrCustomerNumber varchar(9)
		Declare @intRecCnt int
		Declare @intDupCnt int
		Declare @intTCSAuditLogID int
		Declare @intJobDataConfigDetailID int
		
		Set @varrecordType = '03'
		Set @intTCSAuditLogID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'TCSAuditLogID')
		Set @intJobDataConfigDetailID = (Select Value FROM mapJobsRegistry 
											Where  mapJobsID = @intJobSID 
											AND KeyValue = 'mapJobDataConfigDetailID')
									
		/*****************************************************************************
		Get Cutomer Number from Header
		******************************************************************************/
		Set @varLogMsg = 'Get Customer Number from Header'
									
		Select @varHdrCustomerNumber = CustomerNumber
			From DataIOTCSValidationHeader_252
		Where mapJobID = @intJobSID
			AND mapErrorCode is NULL
		Set @varLogMsg = @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Store RecordType, CustomerNumber, EEID, product and record count of any full 
		matching duplicate Coverage records
		******************************************************************************/
		Set @varLogMsg = 'Locate duplicates and load to #tmp_Coverage'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Select recordType, CustomerNumber, EmployeeID, Product, Count(RecordType) as RecCnt
			Into #tmp_Coverage
		from DataIOTCSValidationCoverage_252
		Where mapJobID = @intJobsID
				And mapErrorCode is NULL
		Group by recordType, CustomerNumber, EmployeeID, Product, Policy, Division, PolicyEligibilityGroupClass,
			Choice, EffectiveDateofEmployeeCoverage, CoverageTerminationDate, Earnings, EarningsPeriod,
			EmployeePostTaxContribution, EmployeeBenefitAmount, SpouseIndicator, SpouseEffectiveDateofCoverage, 
			SpouseTerminationDate, ChildEffectiveDateofCoverage, ChildTerminationDate, 
			AlternateClaimsReportingDivision, Filler14
			Having Count(RecordType) > 1

		Set @intRecCnt = (Select Count(CustomerNumber)
							From #tmp_Coverage)
		
		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Error out the greater number coverage records for the EEID and PRODUCT
		from the Temp table
		******************************************************************************/		
		If @intRecCnt > 0
		BEGIN
			Set @varLogMsg = 'Remove any duplicates Identified'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

			Update COV
				Set COV.mapErrorCode = 99
			From DataIOTCSValidationCoverage_252 COV
				Inner Join #tmp_Coverage TMP
					on TMP.EmployeeID = COV.EmployeeID
						And TMP.Product = COV.PRODUCT
				Where COV.mapJobID = @intJobsID
					AND COV.mapErrorCode is NULL
					AND TMP.EmployeeID = COV.EmployeeID
					And TMP.Product = COV.PRODUCT
					AND COV.mapRecordID > (select min(mapRecordID) from DataIOTCSValidationCoverage_252     
											WHERE mapJobID = @intJobsID
												AND EmployeeID = COV.EmployeeID
												And Product = COV.PRODUCT
												AND mapErrorCode is NULL)
			
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		END

		/*****************************************************************************
		Insert the Error into mapTCSErrorLog_252, this gets done for each record that 
		was errored out above, it uses the record count in the temp table inserting
		an error until the record count is 1, 1 indicates the one record left
		******************************************************************************/		
		If @intRecCnt > 0
		BEGIN
			Set @varLogMsg = 'Insert Error Message to mapTCSErrorLog_252 matching dups'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		/*	First get the Rule, message and severity from Job Data Config */
			Set @varRuleNumber = '1122b'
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
				'EmployeeID/Product',
				RTRIM(TMP.EmployeeID) + '/' + TMP.Product,
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				NULL,
				NULL
			From #tmp_Coverage TMP
			Where RecCnt > 1
			
		/* Subtract 1 from RecordCount in Temp where the RecordCount > 1 */
			Update #tmp_Coverage
				Set RecCnt = Cast(RecCnt as int) - 1
			Where RecCnt > 1
			
		/* Get the highest recordCount from Temp */
			Set @intRecCnt = Cast((Select max(RecCnt)
				from #tmp_Coverage) as int)

		/* If the highest Record Count > 1 go back and insert more rows into mapTCSErrorLog_252 */
			If @intRecCnt > 1
			Begin
				GoTo InsertNxtDupMSG
			END
		
			Drop Table #tmp_Coverage
			
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	END
	
		/*****************************************************************************
		Store RecordType, CustomerNumber, EEID, product and record count of any
		remaining duplicates, group by RecordType, CustomerNumber, EEID and Product,
		this returns the records were something doesn't match		
		******************************************************************************/
		Set @varLogMsg = 'Locate nonmatching duplicate records and load to #tmp_CoverageNonMatch'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Select recordType, CustomerNumber, EmployeeID, Product, Count(RecordType) as RecCnt
			Into #tmp_CoverageNonMatch
		from DataIOTCSValidationCoverage_252
		Where mapJobID = @intJobsID
			And mapErrorCode is NULL
		Group by recordType, CustomerNumber, EmployeeID, Product
			Having Count(RecordType) > 1

		Set @intRecCnt = (Select Count(CustomerNumber)
							From #tmp_CoverageNonMatch)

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
			Set @varLogMsg = 'Insert Error Message to mapTCSErrorLog_252 for non-matching dups'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*	First get the Rule, message and severity from Job Data Config */
			Set @varRuleNumber = '1092'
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
				'EmployeeID/Product',
				RTRIM(TMP.EmployeeID) + '/' + TMP.Product,
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				NULL,
				NULL
			From #tmp_CoverageNonMatch TMP
			Where RecCnt > 1
			
		/* Subtract 1 from RecordCount in Temp where the RecordCount > 1 */
			Update #tmp_CoverageNonMatch
				Set RecCnt = Cast(RecCnt as int) - 1
			Where RecCnt > 1
			
		/* Get the highest recordCount from Temp */
			Set @intRecCnt = Cast((Select max(RecCnt)
				from #tmp_CoverageNonMatch) as int)
				
		/* If the highest Record Count > 1 go back and insert more rows into mapTCSErrorLog_252 */				
			If @intRecCnt > 1
				Begin
					GoTo InsertNxtDupMSGNonDup
				END

				Drop Table #tmp_CoverageNonMatch
			
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		END

		/*****************************************************************************
		Check for matching demo record
		******************************************************************************/
		Set @varLogMsg = 'Error for any Coverage record with no matching demo'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Set @varRuleNumber = '1075'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			NULL,
			NULL
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And NOT EXISTS (Select Demo.EmployeeID from DataIOTCSValidationDemo_252 Demo
								Where Demo.mapJobID = COV.mapJobID
									And Demo.mapErrorCode is NULL
									And Demo.EmployeeID = COV.EmployeeID)

		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Check Coverage records Cutomer Number against the one from the Header
		******************************************************************************/
		Set @varLogMsg = 'Check Coverage Customer Number'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		If @varHdrCustomerNumber != REPLICATE(' ',9 )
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
				COV.EmployeeID,
				'EmployeeID/Product',
				RTRIM(COV.EmployeeID) + '/' + COV.Product,
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				'Coverage',			--- Overriding field name as this rule is used for all record types
				COV.CustomerNumber
			from DataIOTCSValidationCoverage_252 COV
			Where COV.mapJobID = @intJobsID
				And COV.mapErrorCode is NULL
				And COV.CustomerNumber != @varHdrCustomerNumber
		END
		
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Check Employee ID for Blanks
		******************************************************************************/
		Set @varLogMsg = 'Check Employee ID for blanks'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.EmployeeID
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.EmployeeID = REPLICATE(' ',20)
		
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Validate product code against TCS_Product
		******************************************************************************/
		Set @varLogMsg = 'Check for valid product code'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1089'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.Product
		from DataIOTCSValidationCoverage_252 COV
			Left Outer Join TCS_ProductCode TCSP
				On RIGHT('0000'+ CAST(TCSP.ProductCode as varchar), 4) = COV.Product
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And TCSP.ProductCode IS NULL
		
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Validate Policy number is numerics
		******************************************************************************/
		Set @varLogMsg = 'Check Policy for Numerics'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1015'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.Policy
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (Cov.Policy LIKE '%[^0-9]%'
				or LEN(COV.Policy) != 8)
	/*
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And ((LEN(COV.Policy)) != 8 or 
				(Len(COV.Policy) = 8 and ISNUMERIC(COV.Policy) = 0) or
				(Len(COV.Policy) = 8 and ISNUMERIC(COV.Policy) = 1 and COV.Policy < REPLICATE('0',8)))
*/
		
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/*****************************************************************************
		Check Division for 0001-9999
		******************************************************************************/
		Set @varLogMsg = 'Check Divsion for numerics'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1091'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.Division
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (COV.Division LIKE '%[^0-9]%'
				or LEN(COV.Division) != 4)
/*
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And ((LEN(COV.Division) != 4) OR
				(COV.Division = '0000') OR 
				(Len(COV.Division) = 4 and ISNUMERIC(COV.Division) = 0) or
				(Len(COV.Division) = 4 and ISNUMERIC(COV.Division) = 1 and COV.Division < REPLICATE('0',4)))
*/
			
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check PEG for Spaces
		******************************************************************************/
		Set @varLogMsg = 'Check PEG for Spaces'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1019'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.PolicyEligibilityGroupClass
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (COV.PolicyEligibilityGroupClass LIKE '%[^0-9]%'
				or LEN(COV.PolicyEligibilityGroupClass) != 3)
/*
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (LEN(COV.PolicyEligibilityGroupClass) != 3 or 
				(Len(COV.PolicyEligibilityGroupClass) = 3 and ISNUMERIC(COV.PolicyEligibilityGroupClass) = 0) or
				(Len(COV.PolicyEligibilityGroupClass) = 3 and ISNUMERIC(COV.PolicyEligibilityGroupClass) = 1 
			and COV.PolicyEligibilityGroupClass < '001'))
*/
		
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/*****************************************************************************
		Check Choice for Numerics
		******************************************************************************/
		Set @varLogMsg = 'Check Choice for Numerics'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1022'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.Choice
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (COV.Choice LIKE '%[^0-9]%'
				or LEN(COV.Choice) != 2)
/*
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (LEN(COV.Choice) != 2 or 
				(Len(COV.Choice) = 2 and ISNUMERIC(COV.Choice) = 0) or
				(Len(COV.Choice) = 2 and ISNUMERIC(COV.Choice) = 1 and COV.Choice < '01'))
*/
								
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for valid Effective Date of Coverage
		******************************************************************************/
		Set @varLogMsg = 'Check Effective Date of Coverage is valid'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1006'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.EffectiveDateofEmployeeCoverage
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And ((LEN(COV.EffectiveDateofEmployeeCoverage) != 10 OR
			SUBString(COV.EffectiveDateofEmployeeCoverage,3,1) != '/' OR  
					SUBSTRING(COV.EffectiveDateofEmployeeCoverage,6,1) != '/')  OR
					ISDATE(COV.EffectiveDateofEmployeeCoverage) = 0)

		--- Removing invalid date to allow other ruls to work rahter than fail
		Update COV
			Set COV.EffectiveDateofEmployeeCoverage = NULL
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And ((LEN(COV.EffectiveDateofEmployeeCoverage) != 10 OR
			SUBString(COV.EffectiveDateofEmployeeCoverage,3,1) != '/' OR  
					SUBSTRING(COV.EffectiveDateofEmployeeCoverage,6,1) != '/')  OR
					ISDATE(COV.EffectiveDateofEmployeeCoverage) = 0)
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for Effective Date of Coverage less than DOB
		******************************************************************************/
		Set @varLogMsg = 'Check Effective Date of Coverage < DOB'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1008'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.EffectiveDateofEmployeeCoverage
		from DataIOTCSValidationCoverage_252 COV
			Inner Join DataIOTCSValidationDemo_252 Demo
				ON Demo.mapJobID = COV.mapJobID
					And Demo.mapErrorCode is NULL
					And Demo.EmployeeID = COV.EmployeeID
			Left Outer Join mapTCSErrorLog_252 ERR
				On ERR.mapJobID = @intJobsID
				And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
				And ERR.RuleNumber IN ('1006')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And ERR.RuleNumber is NULL
 			And COV.Product IN ('0822','0824','0825')
			And (SUBString(COV.EffectiveDateofEmployeeCoverage,7,4) + SUBString(COV.EffectiveDateofEmployeeCoverage,1,2) +
						SUBString(COV.EffectiveDateofEmployeeCoverage,4,2) <
					SUBSTRING(Demo.DateofBirth,7,4) + SUBSTRING(Demo.DateofBirth,1,2) +
						SUBSTRING(Demo.DateofBirth,4,2))
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for valid CoverageTerminationDate
		******************************************************************************/
		Set @varLogMsg = 'Check Coverage Termiantion is valid'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1025'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.CoverageTerminationDate
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (COV.CoverageTerminationDate != REPLICATE(' ',10)
				AND ((SUBString(COV.CoverageTerminationDate,3,1) != '/' OR  
						SUBSTRING(COV.CoverageTerminationDate,6,1) != '/')  or
						ISDATE(COV.CoverageTerminationDate) = 0))
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Employee CoverageTerminationDate less than CoverageEffectiveDate
		******************************************************************************/
		Set @varLogMsg = 'Check Employee Coverage Termiantion Date less than Coverage Effective Date'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1026'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.CoverageTerminationDate
		from DataIOTCSValidationCoverage_252 COV
			Left Outer Join mapTCSErrorLog_252 ERR
				On ERR.mapJobID = @intJobsID
					And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
					And ERR.RuleNumber IN ('1013', '1025', '1006')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And ERR.RuleNumber is NULL
			And COV.CoverageTerminationDate != REPLICATE(' ',10)
			And (SUBString(COV.CoverageTerminationDate,7,4) + SUBString(COV.CoverageTerminationDate,1,2) +
					SUBString(COV.CoverageTerminationDate,4,2)) <
				(SUBString(COV.EffectiveDateofEmployeeCoverage,7,4) + 
					SUBString(COV.EffectiveDateofEmployeeCoverage,1,2) +
					SUBString(COV.EffectiveDateofEmployeeCoverage,4,2))
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Fill in Coverage termiantion date for 822, 824 & 825 when it is blanks
		and there is an Employement Termination Date
		******************************************************************************/
		Set @varLogMsg = 'Create Temp table for EEIDs with blank COV Term but w/Employment Term'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		Select COV.mapRecordID, COV.EmployeeID, COV.Product, Demo.EmploymentTerminationDate
				Into #tmp_Rule1013
		from DataIOTCSValidationCoverage_252 COV
			Inner Join DataIOTCSValidationDemo_252 Demo
				ON Demo.mapJobID = COV.mapJobID
					And Demo.mapErrorCode is NULL
					And Demo.EmployeeID = COV.EmployeeID
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product IN ('0822', '0824', '0825')
			And COV.CoverageTerminationDate = REPLICATE(' ',10)
			And Demo.EmploymentTerminationDate != REPLICATE(' ',10)

		Select @intRecCnt = Count(EmployeeID)
			From #tmp_Rule1013
							
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		If @intRecCnt > 0
		BEGIN
			Set @varLogMsg = 'Update Coverage Term DT from Temp table'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
			Update COV
				Set COV.CoverageTerminationDate = 
				Case 
				When substring(TMP.EmploymentTerminationDate,7,4) + substring(TMP.EmploymentTerminationDate,1,2) +
						 substring(TMP.EmploymentTerminationDate,4,2)
					< substring(COV.EffectiveDateofEmployeeCoverage,7,4) +  substring(COV.EffectiveDateofEmployeeCoverage,1,2) +
						substring(COV.EffectiveDateofEmployeeCoverage,4,2)  
						Then COV.EffectiveDateofEmployeeCoverage
					Else TMP.EmploymentTerminationDate
				END
			From DataIOTCSValidationCoverage_252 COV
				Inner Join #tmp_Rule1013 TMP
					On COV.mapRecordID = TMP.mapRecordID
						And Cov.EmployeeID = TMP.EmployeeID
			Where COV.mapJobID = @intJobsID
				And COV.mapErrorCode is NULL
				And COV.mapRecordID = TMP.mapRecordID
				And Cov.EmployeeID = TMP.EmployeeID
				
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

			Set @varLogMsg = 'Insert Error Message for Missing Coverage Term DT'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

			Set @varRuleNumber = '1013'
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
				TMP.EmployeeID,
				'EmployeeID/Product',
				RTRIM(TMP.EmployeeID) + '/' + TMP.Product,
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				@varFieldName,
				TMP.EmploymentTerminationDate
			from #tmp_Rule1013 TMP
			
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		End
				
		/*****************************************************************************
		Check Earnings for '     MAX' display the message then update earnings to 0
		******************************************************************************/
		Set @varLogMsg = 'Check Earnings amount for MAX and change to 0'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1137'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.Earnings
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Earnings LIKE '%MAX%'
			
		UPDATE COV
			Set COV.Earnings = '00000000'
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Earnings LIKE '%MAX%'
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/*****************************************************************************
		Check Earnings for numerics
		******************************************************************************/
		Set @varLogMsg = 'Check Earnings amount for numerics'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1055'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.Earnings
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (COV.Earnings LIKE '%[^0-9]%'
				or LEN(COV.Earnings) != 8)
/*		
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (LEN(COV.Earnings) != 8 or 
				(Len(COV.Earnings) = 8 and ISNUMERIC(COV.Earnings) = 0) or
				(Len(COV.Earnings) = 8 and ISNUMERIC(COV.Earnings) = 1 and COV.Earnings < '00000000'))
*/
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Earnings Period for 'WK ' or 'MO '
		******************************************************************************/
		Set @varLogMsg = 'Check Earnings Period for MO or WK'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1056'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.EarningsPeriod
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.EarningsPeriod NOT IN ('WK ', 'MO ')
		
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
		
		/*****************************************************************************
		Check EE Post Tax Contrib for numerics
		******************************************************************************/
		Set @varLogMsg = 'Check EE Post Tax Contrib for numerics'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1062'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.EmployeePostTaxContribution
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (COV.EmployeePostTaxContribution LIKE '%[^0-9]%'
				or LEN(COV.EmployeePostTaxContribution) != 6)
/*		
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (LEN(COV.EmployeePostTaxContribution) != 6 or 
				(Len(COV.EmployeePostTaxContribution) = 6 and ISNUMERIC(COV.EmployeePostTaxContribution) = 0) or
				(Len(COV.EmployeePostTaxContribution) = 6 and ISNUMERIC(COV.EmployeePostTaxContribution) = 1 
						and COV.EmployeePostTaxContribution < '000000'))
*/
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Benefit Amount for Spaces or all numerics
		******************************************************************************/
		Set @varLogMsg = 'Check Benefit amount Spaces or all numerics'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1093'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.EmployeeBenefitAmount
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.EmployeeBenefitAmount != REPLICATE(' ',10)
			And (COV.EmployeeBenefitAmount LIKE '%[^0-9]%'
				or LEN(COV.EmployeeBenefitAmount) != 10)
/*		
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And (COV.EmployeeBenefitAmount != REPLICATE(' ',10)
			And (LEN(COV.EmployeeBenefitAmount) != 10 or 
				(Len(COV.EmployeeBenefitAmount) = 10 and ISNUMERIC(COV.EmployeeBenefitAmount) = 0) or
				(Len(COV.EmployeeBenefitAmount) = 10 and ISNUMERIC(COV.EmployeeBenefitAmount) = 1 
						and COV.EmployeeBenefitAmount < '0000000000')))
*/
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check Benefit Amount for all Products other than 822, 192 & 195
		******************************************************************************/
		Set @varLogMsg = 'Check Benefit amount for products other than 822, 192 & 195 as Blank'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1104'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.EmployeeBenefitAmount
		from DataIOTCSValidationCoverage_252 COV
			Left Outer Join mapTCSErrorLog_252 ERR
				On ERR.mapJobID = @intJobsID
					And ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
					And ERR.RuleNumber IN ('1089','1093')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product NOT IN ('0822', '0192', '0195')
			And ERR.RuleNumber is NULL
			And COV.EmployeeBenefitAmount != REPLICATE(' ',10)
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/*****************************************************************************
		Check valid Benefit Amount for Product 822
		******************************************************************************/
		Set @varLogMsg = 'Check valid Benefit amount for product 822'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1044'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.EmployeeBenefitAmount
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product IN ('0822')
			And (COV.EmployeeBenefitAmount = REPLICATE(' ',10)
					or COV.EmployeeBenefitAmount = '')
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		/*****************************************************************************
		Check for Spouse Effective Date of Coverage on Products not 822, 824 & 825
		******************************************************************************/
		Set @varLogMsg = 'Check Spouse Effective Date of Coverage on Products not 822, 824 & 825 and remove'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1114'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.SpouseEffectiveDateofCoverage
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
---			And COV.Product NOT IN ('0822','0824','0825')
			And NOT Exists (Select COV2.Product from DataIOTCSValidationCoverage_252 COV2
								Where COV2.mapJobID = @intJobsID
										And COV2.mapErrorCode is NULL
										And COV2.Product IN ('0822','0824','0825'))
			And COV.SpouseEffectiveDateofCoverage != REPLICATE(' ',10)
			
		Update Cov
			Set COV.SpouseEffectiveDateofCoverage = Replicate(' ',10)
		from DataIOTCSValidationCoverage_252 COV	
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
---			And COV.Product NOT IN ('0822','0824','0825')
			And NOT Exists (Select COV2.Product from DataIOTCSValidationCoverage_252 COV2
								Where COV2.mapJobID = @intJobsID
										And COV2.mapErrorCode is NULL
										And COV2.Product IN ('0822','0824','0825'))
			And COV.SpouseEffectiveDateofCoverage != REPLICATE(' ',10)
							
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for SP Term DT on Products other than 822, 824 & 825
		******************************************************************************/
		Set @varLogMsg = 'Check for SP Term DT on Products other than 822, 824 & 825'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1115'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.SpouseTerminationDate
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product NOT IN ('0822','0824','0825')
			And COV.SpouseTerminationDate != REPLICATE(' ',10)
							
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for valid Spouse Effective Date of Coverage on Products 822, 824 & 825
		******************************************************************************/
		Set @varLogMsg = 'Check Spouse Effective Date of Coverage is valid on 822, 824 & 825'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1032'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.SpouseEffectiveDateofCoverage
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product IN ('0822','0824','0825')
			And COV.SpouseEffectiveDateofCoverage != REPLICATE(' ',10)
			And ((SUBString(COV.SpouseEffectiveDateofCoverage,3,1) != '/' OR  
					SUBSTRING(COV.SpouseEffectiveDateofCoverage,6,1) != '/')  or
					ISDATE(COV.SpouseEffectiveDateofCoverage) = 0)
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for valid Spouse term Date of Coverage on Products 822, 824 & 825
		******************************************************************************/
		Set @varLogMsg = 'Check for valid SP Term DT on Products 822, 824 & 825'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1036'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.SpouseTerminationDate
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product IN ('0822','0824','0825')
			And COV.SpouseTerminationDate != REPLICATE(' ',10)
			And ((SUBString(COV.SpouseTerminationDate,3,1) != '/' OR  
					SUBSTRING(COV.SpouseTerminationDate,6,1) != '/')  or
					ISDATE(COV.SpouseTerminationDate) = 0)
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check SP Eff DT on Products 822, 824 & 825 being less the Employee Effective DT
		******************************************************************************/
		Set @varLogMsg = 'Check Products 822, 824 & 825 for SP Eff DT of Coverage less than EE Eff DT'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1033'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.SpouseEffectiveDateofCoverage
		from DataIOTCSValidationCoverage_252 COV
			Left Outer Join mapTCSErrorLog_252 ERR
				On ERR.UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
					And ERR.RuleNumber IN ('1032','1006')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product IN ('0822','0824','0825')
			And COV.SpouseEffectiveDateofCoverage != REPLICATE(' ',10)
			And ERR.RuleNumber is NULL
			And SUBString(COV.SpouseEffectiveDateofCoverage,7,4) +
					SUBSTRING(COV.SpouseEffectiveDateofCoverage,1,2) +
					SUBSTRING(COV.SpouseEffectiveDateofCoverage,4,2) < 
				SUBString(COV.EffectiveDateofEmployeeCoverage,7,4) +
					SUBSTRING(COV.EffectiveDateofEmployeeCoverage,1,2) +
					SUBSTRING(COV.EffectiveDateofEmployeeCoverage,4,2)				
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check SP Eff DT on Products 822, 824 & 825 being Greater than SP Term DT
		******************************************************************************/
		Set @varLogMsg = 'Check Products 822, 824 & 825 for SP Eff DT of Coverage less than SP Trm DT'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1034'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.SpouseTerminationDate
		from DataIOTCSValidationCoverage_252 COV
			Left Outer Join mapTCSErrorLog_252 ERR
				On 
				UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
					And RuleNumber IN ('1032','1033','1036')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product IN ('0822','0824','0825')
			And COV.SpouseEffectiveDateofCoverage != REPLICATE(' ',10)
			And RuleNumber is NULL
			And COV.SpouseTerminationDate != Replicate(' ',10)
			And SUBString(COV.SpouseEffectiveDateofCoverage,7,4) +
					SUBSTRING(COV.SpouseEffectiveDateofCoverage,1,2) +
					SUBSTRING(COV.SpouseEffectiveDateofCoverage,4,2) > 
				SUBString(COV.SpouseTerminationDate,7,4) +
					SUBSTRING(COV.SpouseTerminationDate,1,2) +
					SUBSTRING(COV.SpouseTerminationDate,4,2)				
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Update Spouse Indicator if blank and Spouse Coverage is present and Term is empty
		******************************************************************************/
		Set @varLogMsg = 'Rule 1038 - Update Spouse Indicator when blank'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Update COV
			Set COV.SpouseIndicator = 'Y'
		From DataIOTCSValidationCoverage_252 COV
		Where mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			AND COV.Product in ('0822','0824','0825')
			AND COV.SpouseIndicator = ' '
			AND COV.SpouseEffectiveDateofCoverage != REPLICATE(' ',10)
		
		--- No message is produced for this and I did not put the code in here to do so
		---	as this data translation may be handled somewhere else and this code would be removed
			
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			
		/*****************************************************************************
		Check for valid Child Effective Date of Coverage on Products 824 & 825
		******************************************************************************/
		Set @varLogMsg = 'Check for valid Child Eff DT on Products 824 & 825'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1038'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.ChildEffectiveDateofCoverage
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product IN ('0824','0825')
			And COV.ChildEffectiveDateofCoverage != REPLICATE(' ',10)
			And ((SUBString(COV.ChildEffectiveDateofCoverage,3,1) != '/' OR  
					SUBSTRING(COV.ChildEffectiveDateofCoverage,6,1) != '/')  or
					ISDATE(COV.ChildEffectiveDateofCoverage) = 0)
							
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for valid Child Term Date of Coverage on Products 824 & 825
		******************************************************************************/
		Set @varLogMsg = 'Check for valid Child Term DT on Products 824 & 825'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1042'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.ChildTerminationDate
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product IN ('0824','0825')
			And COV.ChildTerminationDate != REPLICATE(' ',10)
			And ((SUBString(COV.ChildTerminationDate,3,1) != '/' OR  
					SUBSTRING(COV.ChildTerminationDate,6,1) != '/')  or
					ISDATE(COV.ChildTerminationDate) = 0)
							
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for Child Effective Date of Coverage on Products other than 824 & 825
		******************************************************************************/
		/****** Commented out 11/17/2020 following call with Meghan Carrier no message should be given
		Set @varLogMsg = 'Check for Child Eff DT on Products other than 824 & 825'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1116'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.ChildEffectiveDateofCoverage
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product NOT IN ('0824','0825')
			And COV.ChildEffectiveDateofCoverage != REPLICATE(' ',10)
							
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		***********/

		/*****************************************************************************
		Space fill Child Effective Date of Coverage on Products other than 824 & 825
		******************************************************************************/
		Set @varLogMsg = 'Spaec fill Child Eff DT on Products other than 824 & 825'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Update COV
			Set COV.ChildEffectiveDateofCoverage = REPLICATE(' ',10)
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product NOT IN ('0824','0825')
			And COV.ChildEffectiveDateofCoverage != REPLICATE(' ',10)
							
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check for Child Term Date of Coverage on Products other than 824 & 825
		******************************************************************************/
		/****** Commented out 11/17/2020 following call with Meghan Carrier no message should be given
		Set @varLogMsg = 'Check for Child Term DT on Products other than 824 & 825'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1117'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.ChildTerminationDate
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product NOT IN ('0824','0825')
			And COV.ChildTerminationDate != REPLICATE(' ',10)
						
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		*****/

		/*****************************************************************************
		Space fill Child Termination Date of Coverage on Products other than 824 & 825
		******************************************************************************/
		Set @varLogMsg = 'Spaec fill Child Term DT on Products other than 824 & 825'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Update COV
			Set COV.ChildTerminationDate = REPLICATE(' ',10)
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product NOT IN ('0824','0825')
			And COV.ChildTerminationDate != REPLICATE(' ',10)
							
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check CH Eff DT on Products 824 & 825 being less the Employee Effective DT
		******************************************************************************/
		Set @varLogMsg = 'Check Products 824 & 825 for CH Eff DT of Coverage less than EE Eff DT'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1039'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.ChildEffectiveDateofCoverage
		from DataIOTCSValidationCoverage_252 COV
			Left Outer Join mapTCSErrorLog_252 ERR
				On 
				UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
					And RuleNumber IN ('1038','1006')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product IN ('0824','0825')
			And COV.ChildEffectiveDateofCoverage != REPLICATE(' ',10)
			And UniqueValue is NULL
			And RuleNumber is NULL
			And SUBString(COV.ChildEffectiveDateofCoverage,7,4) +
					SUBSTRING(COV.ChildEffectiveDateofCoverage,1,2) +
					SUBSTRING(COV.ChildEffectiveDateofCoverage,4,2) < 
				SUBString(COV.EffectiveDateofEmployeeCoverage,7,4) +
					SUBSTRING(COV.EffectiveDateofEmployeeCoverage,1,2) +
					SUBSTRING(COV.EffectiveDateofEmployeeCoverage,4,2)				
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check CH Eff DT on Products 822, 824 & 825 being Greater than CH Term DT
		******************************************************************************/
		Set @varLogMsg = 'Check Products 824 & 825 for CH Eff DT of Coverage Greater than CH Trm DT'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1040'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			REPLACE(REPLACE(@varErrorMSG,'[01]MM/DD/YYYY',COV.ChildEffectiveDateofCoverage),'[02]MM/DD/YYYY',COV.ChildTerminationDate),
			@intSeverity,
			@varFieldName,
			COV.ChildEffectiveDateofCoverage
		from DataIOTCSValidationCoverage_252 COV
			Left Outer Join mapTCSErrorLog_252 ERR
				On 
				UniqueValue = RTRIM(COV.EmployeeID) + '/' + COV.Product
					And RuleNumber IN ('1038','1039','1042')
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Product IN ('0824','0825')
			And COV.ChildEffectiveDateofCoverage != REPLICATE(' ',10)
			And UniqueValue is NULL
			And RuleNumber is NULL
			And COV.ChildTerminationDate != ''
			And SUBString(COV.ChildEffectiveDateofCoverage,7,4) +
					SUBSTRING(COV.ChildEffectiveDateofCoverage,1,2) +
					SUBSTRING(COV.ChildEffectiveDateofCoverage,4,2) > 
				SUBString(COV.ChildTerminationDate,7,4) +
					SUBSTRING(COV.ChildTerminationDate,1,2) +
					SUBSTRING(COV.ChildTerminationDate,4,2)				
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Reformat AlternateClaimsReportingDivision to drop leading and trailong spaces
		******************************************************************************/
		Set @varLogMsg = 'Reformat Alternate Claims Reporting Divsion dropping any spaces'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Update DataIOTCSValidationCoverage_252
			Set AlternateClaimsReportingDivision = LTRIM(RTRIM(AlternateClaimsReportingDivision))
		Where AlternateClaimsReportingDivision != Replicate(' ',4)
		
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Add leading 0's to AlternateClaimsReportingDivision when LEN is not 4
		******************************************************************************/
		Set @varLogMsg = 'Add leading 0''s to Alternate Claims Reporting Divsion when LEN is not 4'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
		Update DataIOTCSValidationCoverage_252
			Set AlternateClaimsReportingDivision = Right('000' + AlternateClaimsReportingDivision,4)
		Where AlternateClaimsReportingDivision != Replicate(' ',4)
			And LEN(AlternateClaimsReportingDivision) != 4

		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check AlternateClaimsReportingDivision for 0001-9999
		******************************************************************************/
		Set @varLogMsg = 'Check Alternate Claims Reporting Divsion for numerics > 0'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
		Set @varRuleNumber = '1054'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			@varErrorMSG,
			@intSeverity,
			@varFieldName,
			COV.AlternateClaimsReportingDivision
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.AlternateClaimsReportingDivision != Replicate(' ',4)
			And (COV.AlternateClaimsReportingDivision LIKE '%[^0-9]%'
				or LEN(COV.AlternateClaimsReportingDivision) != 4)
/*
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.AlternateClaimsReportingDivision != Replicate(' ',4)
			And (COV.AlternateClaimsReportingDivision NOT Between '0001' and '9999' 
					or ISNUMERIC(COV.AlternateClaimsReportingDivision) = 0)
*/
					
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

		/*****************************************************************************
		Check the Filler on the Coverage record for blanks
		******************************************************************************/
		/* Jay 11/2/2020 - removing this for investigation.
		Set @varLogMsg = 'Check Coverage Filler'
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
			COV.EmployeeID,
			'EmployeeID/Product',
			RTRIM(COV.EmployeeID) + '/' + COV.Product,
			@varRuleNumber,
			Replace(@varErrorMSG,'#XX', @varRecordType),
			@intSeverity,
			@varFieldName,
			COV.Filler14
		from DataIOTCSValidationCoverage_252 COV
		Where COV.mapJobID = @intJobsID
			And COV.mapErrorCode is NULL
			And COV.Filler14 != ''
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	*/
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