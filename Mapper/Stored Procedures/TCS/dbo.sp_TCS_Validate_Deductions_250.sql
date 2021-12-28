Create Procedure stage.sp_TCS_Validate_Deductions_250 (
	@intEmployersID as int,
	@intJobsID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose: This will execute the rules for the Deductions record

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

EXEC dbo.sp_TCS_Validate_Deductions @intEmployersID,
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
		Set @varrecordType = '04'
		Declare @varRuleNumber varchar(10)
		Declare @varErrorMSG varchar(500)
		Declare @intSeverity int
		Declare @varFieldName varchar(100)
		Declare @varHdrCustomerNumber varchar(9)
		Declare @varTrlCustomerNumber varchar(9)
		Declare @intRecCnt int
		Declare @intDupCnt int
		Declare @intTCSAuditLogID int
		Declare @intDemoCnt int
		Declare @intCoverageCnt int
		Declare @intDeductionCnt int
		Declare @intFMLA1Cnt int
		Declare @intFMLA2Cnt int
		Declare @intDemoValue int
		Declare @intCoverageValue int
		Declare @intDeductionValue int
		Declare @intFMLA1Value int
		Declare @intFMLA2Value int
		Declare @intJobDataConfigDetailID int
		
		Set @intTCSAuditLogID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'TCSAuditLogID')
		Set	@intJobDataConfigDetailID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'mapJobDataConfigDetailID')
									
		/*****************************************************************************
		Get Customer Number from Header
		******************************************************************************/
		Set @varLogMsg = 'Get Customer Number from Header'
									
		Select @varHdrCustomerNumber = CustomerNumber
			From DataIOTCSValidationHeader_250
		Where mapJobID = @intJobSID
			AND mapErrorCode is NULL
		Set @varLogMsg = @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Store RecordType, CustomerNumber, EEID and record count of any full 
		matching duplicate Demo records
		******************************************************************************/
		Set @varLogMsg = 'Locate duplicates and load to #tmp_Demo'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Select recordType, CustomerNumber, EmployeeID, Count(RecordType) as RecCnt
			Into #tmp_Ded
		from DataIOTCSValidationDeduction_250
		Where mapJobID = @intJobsID
				And mapErrorCode is NULL
		Group by RecordType, CustomerNumber, EmployeeID,
		DeductionType1,DeductionAmount1,DeductionPeriod1,DeductionType2,DeductionAmount2,DeductionPeriod2,DeductionType3,
		DeductionAmount3,DeductionPeriod3,DeductionType4,DeductionAmount4,DeductionPeriod4,
		DeductionType5,DeductionAmount5,DeductionPeriod5,DeductionType6,DeductionAmount6,DeductionPeriod6,
		DeductionType7,DeductionAmount7,DeductionPeriod7,DeductionType8,DeductionAmount8,DeductionPeriod8
		Having Count(RecordType) > 1

		Select @intRecCnt = Count(CustomerNumber)
		From #tmp_Ded

		Set @varLogMsg = @varLogMsg + ' - Completed'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Error out the greater number Deduction records for the EEID from the Temp table
		******************************************************************************/		
		If @intRecCnt > 0
		BEGIN
			Set @varLogMsg = 'Remove any duplicate Deductions Identified'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

			Update Ded
				Set Ded.mapErrorCode = 99
			From DataIOTCSValidationDeduction_250 Ded
				Inner Join #tmp_Ded TMP
					on TMP.EmployeeID = Ded.EmployeeID
			Where Ded.mapJobID = @intJobsID
				AND Ded.mapErrorCode is NULL
				AND TMP.EmployeeID = Ded.EmployeeID
				AND Ded.mapRecordID > (select min(mapRecordID) from DataIOTCSValidationDeduction_250     
											WHERE mapJobID = @intJobsID
												AND EmployeeID = Ded.EmployeeID
												AND mapErrorCode is NULL)

			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		END

		/*****************************************************************************
		Insert the Error into mapTCSErrorLog, this gets done for each record that 
		was errored out above, it uses the record count in the temp table inserting
		an error until the record count is 1, 1 indicates the one record left
		******************************************************************************/		
		If @intRecCnt > 0
		BEGIN
			Set @varLogMsg = 'Insert Error Message to mapTCSErrorLog matching dup Deductions'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		/*	First get the Rule, message and severity from Job Data Config */
			Set @varRuleNumber = '1123b'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

		/* Insert a record into mapTCSErrorLog for each record in Temp having a RecordCount > 1 */
			InsertNxtDupMSG:
			Insert INTO mapTCSErrorLog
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
			From #tmp_Ded TMP
			Where RecCnt > 1
			
		/* Subtract 1 from RecordCount in Temp where the RecordCount > 1 */
			Update #tmp_Ded
				Set RecCnt = Cast(RecCnt as int) - 1
			Where RecCnt > 1
			
		/* Get the highest recordCount from Temp */
			Select @intRecCnt = max(RecCnt)
				from #tmp_Ded

		/* If the highest Record Count > 1 go back and insert more rows into mapTCSErrorLog */
			If @intRecCnt > 1
			Begin
				GoTo InsertNxtDupMSG
			END
		
			Drop Table #tmp_Ded
			
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		END

		/*****************************************************************************
		Store RecordType, CustomerNumber, EEID and record count of any remaining 
		duplicates, group by RecordType, CustomerNumber and EEID, this returns the 
		records were something doesn't match		
		******************************************************************************/
		Set @varLogMsg = 'Locate nonmatching duplicate Demo records and load to #tmp_DemoNonMatch'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Select recordType, CustomerNumber, EmployeeID, Count(RecordType) as RecCnt
			Into #tmp_DedNonMatch
		from DataIOTCSValidationDeduction_250
		Where mapJobID = @intJobsID
			And mapErrorCode is NULL
		Group by recordType, CustomerNumber, EmployeeID
			Having Count(RecordType) > 1

		select @intRecCnt = count(CustomerNumber)
        	From #tmp_DedNonMatch

		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR								

		/*****************************************************************************
		Insert the Error into mapTCSErrorLog, this gets done for each record that 
		was identified above, since the information doesn't match we need to run the
		rules on the rest of the fields so records are NOT errored out
		the same is done here as was done for matching dups an error is inserted until
		the record count is 1, 1 indicates the one record left
		******************************************************************************/		

		/*****************************************************************************
		Error out the greater number Deduction records for the EEID from the Temp table
		******************************************************************************/		
		If @intRecCnt > 0
		BEGIN
			Set @varLogMsg = 'Remove any duplicate Deductions Identified'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

			Update Ded
				Set Ded.mapErrorCode = 99
			From DataIOTCSValidationDeduction_250 Ded
				Inner Join #tmp_DedNonMatch TMP
					on TMP.EmployeeID = Ded.EmployeeID
			Where Ded.mapJobID = @intJobsID
				AND Ded.mapErrorCode is NULL
				AND TMP.EmployeeID = Ded.EmployeeID

			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		END

		If @intRecCnt > 0
		BEGIN
			Set @varLogMsg = 'Insert Error Message to mapTCSErrorLog for non-matching dup Deductions'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*	First get the Rule, message and severity from Job Data Config */
			Set @varRuleNumber = '1123a'
			Select @varFieldName = Field2,
				@varErrorMSG = Field3,
				@intSeverity = Cast(Field4 AS INT)
			from mapJobDataConfig
			Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
				AND Field1 = @varRuleNumber

		/* Insert a record into mapTCSErrorLog for each record in Temp having a RecordCount > 1 */			
			InsertNxtDupMSGNonDup:
			Insert INTO mapTCSErrorLog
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
			From #tmp_DedNonMatch TMP
			Where RecCnt > 1
			
		/* Subtract 1 from RecordCount in Temp where the RecordCount > 1 */
			Update #tmp_DedNonMatch
				Set RecCnt = Cast(RecCnt as int) - 1
			Where RecCnt > 1
			
		/* Get the highest recordCount from Temp */
			select @intRecCnt = max(RecCnt)
				from #tmp_DedNonMatch
				
		/* If the highest Record Count > 1 go back and insert more rows into mapTCSErrorLog */				
		If @intRecCnt > 1
			Begin
				GoTo InsertNxtDupMSGNonDup
			END

			Drop Table #tmp_DedNonMatch
			
			Set @varLogMsg = @varLogMsg + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		END

		/*****************************************************************************
		Check Demo records Customer Number against the one from the Header
		******************************************************************************/
		Set @varLogMsg = 'Check Deduction Customer Number'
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

			Insert INTO mapTCSErrorLog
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
				Ded.EmployeeID,
				'EmployeeID',
				RTRIM(Ded.EmployeeID),
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				'Deduction',			--- Overriding field name as this rule is used for all record types
				Ded.CustomerNumber
			from DataIOTCSValidationDeduction_250 Ded
			Where Ded.mapJobID = @intJobsID
				And Ded.mapErrorCode is NULL
				And Ded.CustomerNumber != @varHdrCustomerNumber
		END
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
/***********************************************************************************************
BEGIN DATA PREP FOR AMOUNTS
***********************************************************************************************/

              Set @varLogMsg = 'Prep Valid Deduction Amounts'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

    	      UPDATE D
    	      SET D.DeductionAmount2 = CASE WHEN 
    	      	((D.DeductionAmount2 = '000000000' AND D.DeductionPeriod2 = '' AND D.DeductionType2 = '') OR (ISNULL(D.DeductionAmount2,'') = '' AND D.DeductionPeriod2 = '' AND D.DeductionType2 = '')) THEN '' ELSE D.DeductionAmount2 END,

    	       D.DeductionAmount3 = CASE WHEN 
    	      	((D.DeductionAmount3 = '000000000' AND D.DeductionPeriod3 = '' AND D.DeductionType3 = '') OR (ISNULL(D.DeductionAmount3,'') = '' AND D.DeductionPeriod3 = '' AND D.DeductionType3 = '')) THEN '' ELSE D.DeductionAmount3 END,

    	       D.DeductionAmount4 = CASE WHEN 
    	      	((D.DeductionAmount4 = '000000000' AND D.DeductionPeriod4 = '' AND D.DeductionType4 = '') OR (ISNULL(D.DeductionAmount4,'') = '' AND D.DeductionPeriod4 = '' AND D.DeductionType4 = '')) THEN '' ELSE D.DeductionAmount4 END,

    	       D.DeductionAmount5 = CASE WHEN 
    	      	((D.DeductionAmount5 = '000000000' AND D.DeductionPeriod5 = '' AND D.DeductionType5 = '') OR (ISNULL(D.DeductionAmount5,'') = '' AND D.DeductionPeriod5 = '' AND D.DeductionType5 = '')) THEN '' ELSE D.DeductionAmount5 END,

    	       D.DeductionAmount6 = CASE WHEN 
    	      	((D.DeductionAmount6 = '000000000' AND D.DeductionPeriod6 = '' AND D.DeductionType6 = '') OR (ISNULL(D.DeductionAmount6,'') = '' AND D.DeductionPeriod6 = '' AND D.DeductionType6 = '')) THEN '' ELSE D.DeductionAmount6 END,

    	       D.DeductionAmount7 = CASE WHEN 
    	      	((D.DeductionAmount7 = '000000000' AND D.DeductionPeriod7 = '' AND D.DeductionType7 = '') OR (ISNULL(D.DeductionAmount7,'') = '' AND D.DeductionPeriod7 = '' AND D.DeductionType7 = '')) THEN '' ELSE D.DeductionAmount7 END,

    	       D.DeductionAmount8 = CASE WHEN 
    	      	((D.DeductionAmount8 = '000000000' AND D.DeductionPeriod8 = '' AND D.DeductionType8 = '') OR (ISNULL(D.DeductionAmount8,'') = '' AND D.DeductionPeriod8 = '' AND D.DeductionType8 = '')) THEN '' ELSE D.DeductionAmount8 END
  
    	      from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                    And D.mapErrorCode is NULL
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/***********************************************************************************************
BEGIN VALIDATION
***********************************************************************************************/
  	      /*****************************************************************************
              Validate Deduction Amount 
              ******************************************************************************/
              Set @varLogMsg = 'Valid Deduction Amount 1 Rule# 1053'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1053'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
              Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
                     AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 1',
                     D.DeductionAmount1
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                    And D.mapErrorCode is NULL
					AND (D.DeductionAmount1 NOT BETWEEN '000000001' and '999999999'
					 OR D.DeductionAmount1 LIKE '%[^0-9]%')
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Amount 2 Rule# 1053'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 2',
                     D.DeductionAmount2
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                    And D.mapErrorCode is NULL
--                  AND (D.DeductionAmount2 != ''
--                    			AND D.DeductionAmount2 NOT BETWEEN '000000001' and '999999999')
                    AND ((D.DeductionAmount2 != ''
					AND (D.DeductionAmount2 NOT BETWEEN '000000001' and '999999999' OR D.DeductionAmount2 LIKE '%[^0-9]%')) AND 
					((D.DeductionAmount2 = '000000000' AND D.DeductionPeriod2 != '' AND D.DeductionType2 = '') OR 
					(D.DeductionAmount2 = '000000000' AND D.DeductionPeriod2 = '' AND D.DeductionType2 != '')))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Amount 3 Rule# 1053'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
               Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 3',
                     D.DeductionAmount3
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                    And D.mapErrorCode is NULL
--                    AND (D.DeductionAmount3 != ''
--					AND D.DeductionAmount3 NOT BETWEEN '000000001' and '999999999')
                    AND ((D.DeductionAmount3 != ''
					AND (D.DeductionAmount3 NOT BETWEEN '000000001' and '999999999' OR D.DeductionAmount3 LIKE '%[^0-9]%')) AND 
					((D.DeductionAmount3 = '000000000' AND D.DeductionPeriod3 != '' AND D.DeductionType3 = '') OR 
					(D.DeductionAmount3 = '000000000' AND D.DeductionPeriod3 = '' AND D.DeductionType3 != '')))
 
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Amount 4 Rule# 1053'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
 
              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 4',
                     D.DeductionAmount4
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                    And D.mapErrorCode is NULL
--                    AND (D.DeductionAmount4 != ''
--					AND D.DeductionAmount4 NOT BETWEEN '000000001' and '999999999')
                    AND ((D.DeductionAmount4 != ''
					AND (D.DeductionAmount4 NOT BETWEEN '000000001' and '999999999' OR D.DeductionAmount4 LIKE '%[^0-9]%')) AND 
					((D.DeductionAmount4 = '000000000' AND D.DeductionPeriod4 != '' AND D.DeductionType4 = '') OR 
					(D.DeductionAmount4 = '000000000' AND D.DeductionPeriod4 = '' AND D.DeductionType4 != '')))
 
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Amount 5 Rule# 1053'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
                Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 5',
                     D.DeductionAmount5
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                    And D.mapErrorCode is NULL
--                    AND (D.DeductionAmount5 != ''
--					AND D.DeductionAmount5 NOT BETWEEN '000000001' and '999999999')
                    AND ((D.DeductionAmount5 != ''
					AND (D.DeductionAmount5 NOT BETWEEN '000000001' and '999999999' OR D.DeductionAmount5 LIKE '%[^0-9]%')) AND 
					((D.DeductionAmount5 = '000000000' AND D.DeductionPeriod5 != '' AND D.DeductionType5 = '') OR 
					(D.DeductionAmount5 = '000000000' AND D.DeductionPeriod5 = '' AND D.DeductionType5 != '')))
 
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Amount 6 Rule# 1053'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
               Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 6',
                     D.DeductionAmount6
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
--                    AND (D.DeductionAmount6 != ''
--					AND D.DeductionAmount6 NOT BETWEEN '000000001' and '999999999')
                    AND ((D.DeductionAmount6 != ''
					AND (D.DeductionAmount6 NOT BETWEEN '000000001' and '999999999' OR D.DeductionAmount6 LIKE '%[^0-9]%')) AND 
					((D.DeductionAmount6 = '000000000' AND D.DeductionPeriod6 != '' AND D.DeductionType6 = '') OR 
					(D.DeductionAmount6 = '000000000' AND D.DeductionPeriod6 = '' AND D.DeductionType6 != '')))
 
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Amount 7 Rule# 1053'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 7',
                     D.DeductionAmount7
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                    And D.mapErrorCode is NULL
--                    AND (D.DeductionAmount7 != ''
--					AND D.DeductionAmount7 NOT BETWEEN '000000001' and '999999999')
                    AND ((D.DeductionAmount7 != ''
					AND (D.DeductionAmount7 NOT BETWEEN '000000001' and '999999999' OR D.DeductionAmount7 LIKE '%[^0-9]%')) AND 
					((D.DeductionAmount7 = '000000000' AND D.DeductionPeriod7 != '' AND D.DeductionType7 = '') OR 
					(D.DeductionAmount7 = '000000000' AND D.DeductionPeriod7 = '' AND D.DeductionType7 != '')))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Amount 8 Rule# 1053'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 8',
                     D.DeductionAmount8
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                    And D.mapErrorCode is NULL
--                    AND (D.DeductionAmount8 != ''
--					AND D.DeductionAmount8 NOT BETWEEN '000000001' and '999999999')
                    AND ((D.DeductionAmount8 != ''
					AND (D.DeductionAmount8 NOT BETWEEN '000000001' and '999999999' OR D.DeductionAmount8 LIKE '%[^0-9]%')) AND 
					((D.DeductionAmount8 = '000000000' AND D.DeductionPeriod8 != '' AND D.DeductionType8 = '') OR 
					(D.DeductionAmount8 = '000000000' AND D.DeductionPeriod8 = '' AND D.DeductionType8 != '')))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


	      /*****************************************************************************
              Validate Deduction Period 
              ******************************************************************************/
              Set @varLogMsg = 'Valid Deduction Period 1 Rule# 1098'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1098'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
              Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
                     AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 1',
                     D.DeductionPeriod1
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (D.DeductionPeriod1 NOT IN ('WK','MO'))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Period 2 Rule# 1098'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 2',
                     D.DeductionPeriod2
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionPeriod2,'') NOT IN ('','WK','MO'))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Period 3 Rule# 1098'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 3',
                     D.DeductionPeriod3
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionPeriod3,'') NOT IN ('','WK','MO'))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

               Set @varLogMsg = 'Valid Deduction Period 4 Rule# 1098'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 4',
                     D.DeductionPeriod4
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionPeriod4,'') NOT IN ('','WK','MO'))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Period 5 Rule# 1098'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 5',
                     D.DeductionPeriod5
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionPeriod5,'') NOT IN ('','WK','MO'))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Period 6 Rule# 1098'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 6',
                     D.DeductionPeriod6
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionPeriod6,'') NOT IN ('','WK','MO'))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Period 7 Rule# 1098'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
             Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 7',
                     D.DeductionPeriod7
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionPeriod7,'') NOT IN ('','WK','MO'))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Period 8 Rule# 1098'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 8',
                     D.DeductionPeriod8
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionPeriod8,'') NOT IN ('','WK','MO'))
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

             /*****************************************************************************
              Validate Deduction Type 
              ******************************************************************************/
              Set @varLogMsg = 'Valid Deduction Code 1 Rule# 1129'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1129'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
              Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
                     AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 1',
                     D.DeductionType1
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND NOT Exists (SELECT J.DeductionCodeCategory FROM TCS_DeductionCode J 
                     				WHERE J.DeductionCodeName = D.DeductionType1)
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

 
              Set @varLogMsg = 'Valid Deduction Code 2 Rule# 1129'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 2',
                     D.DeductionType2
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionType2,'') != ''
                     AND NOT Exists (SELECT J.DeductionCodeCategory FROM TCS_DeductionCode J 
                     				WHERE J.DeductionCodeName = D.DeductionType2))
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

 
              Set @varLogMsg = 'Valid Deduction Code 3 Rule# 1129'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 3',
                     D.DeductionType3
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionType3,'') != ''
                     AND NOT Exists (SELECT J.DeductionCodeCategory FROM TCS_DeductionCode J 
                     				WHERE J.DeductionCodeName = D.DeductionType3))
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Code 4 Rule# 1129'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 4',
                     D.DeductionType4
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionType4,'') != ''
                     AND NOT Exists (SELECT J.DeductionCodeCategory FROM TCS_DeductionCode J 
                     				WHERE J.DeductionCodeName = D.DeductionType4))
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Code 5 Rule# 1129'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 5',
                     D.DeductionType5
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionType5,'') != ''
                     AND NOT Exists (SELECT J.DeductionCodeCategory FROM TCS_DeductionCode J 
                     				WHERE J.DeductionCodeName = D.DeductionType5))
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Code 6 Rule# 1129'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 6',
                     D.DeductionType6
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionType6,'') != ''
                     AND NOT Exists (SELECT J.DeductionCodeCategory FROM TCS_DeductionCode J 
                     				WHERE J.DeductionCodeName = D.DeductionType6))
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Code 7 Rule# 1129'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 7',
                     D.DeductionType7
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionType7,'') != ''
                     AND NOT Exists (SELECT J.DeductionCodeCategory FROM TCS_DeductionCode J 
                     				WHERE J.DeductionCodeName = D.DeductionType7))
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Set @varLogMsg = 'Valid Deduction Code 8 Rule# 1129'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

              Insert INTO mapTCSErrorLog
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
                     @varFieldName + ' 8',
                     D.DeductionType8
              from DataIOTCSValidationDeduction_250 D
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND (ISNULL(D.DeductionType8,'') != ''
                     AND NOT Exists (SELECT J.DeductionCodeCategory FROM TCS_DeductionCode J 
                     				WHERE J.DeductionCodeName = D.DeductionType8))
              
              Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
 
  	      /*****************************************************************************
              Validate Deduction Record Against Demo record 
              ******************************************************************************/
              Set @varLogMsg = 'Valid Deduction/Demo Rule# 1076'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1076'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
              Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
                     AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog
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
              from DataIOTCSValidationDeduction_250 D
              		LEFT JOIN DataIOTCSValidationDemo_250 Demo
              			ON  Demo.mapJobID = D.mapJobID
              			AND Demo.EmployeeID = D.EmployeeID
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND Demo.EmployeeID is NULL
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

  	      /*****************************************************************************
              Validate Deduction Record Against Coverage record 
              ******************************************************************************/
              Set @varLogMsg = 'Valid Deduction/Coverage Rule# 1099'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
                                                                     
              Set @varRuleNumber = '1099'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
              Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
                     AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog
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
              from DataIOTCSValidationDeduction_250 D
              		LEFT JOIN DataIOTCSValidationCoverage_250 Cov
              			ON  Cov.mapJobID = D.mapJobID
              			AND Cov.EmployeeID = D.EmployeeID
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
                     AND Cov.EmployeeID is NULL
 
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

  	      /*****************************************************************************
              Validate Deduction Record Against LTD/STD record 
              ******************************************************************************/
              Set @varLogMsg = 'Valid Deduction/LTD/STD Rule# 1106'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	      SELECT EmployeeID INTO #tmpLTDSTD
              from DataIOTCSValidationCoverage_250 Cov
               		INNER JOIN TCS_ProductCode pc
              			ON Cov.Product = Right('000' + cast(pc.ProductCode as varchar), 4)
              			AND pc.ProductType IN ('STD','LTD')
              Where Cov.mapJobID = @intJobsID
                                                                     
              Set @varRuleNumber = '1106'
              Select @varFieldName = Field2,
                     @varErrorMSG = Field3,
                     @intSeverity = Cast(Field4 AS INT)
              from mapJobDataConfig
              Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
                     AND Field1 = @varRuleNumber

              Insert INTO mapTCSErrorLog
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
              from DataIOTCSValidationDeduction_250 D
			  Left Outer Join mapTCSErrorLog ERR
					On ERR.mapJobID = @intJobsID
						And ERR.UniqueValue = RTRIM(D.EmployeeID)
						And ERR.RuleNumber IN ('1099')
              Where D.mapJobID = @intJobsID
                     And D.mapErrorCode is NULL
					 And ERR.RuleNumber is NULL
		     AND NOT Exists (SELECT t.EmployeeID FROM #tmpLTDSTD t
                     				WHERE t.EmployeeID = D.EmployeeID)
                     				
 	      Set @varLogMsg = @varLogMsg + ' - Complete'
              Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

 		/*****************************************************************************
		Check the Filler on the Deduction record for blanks
		******************************************************************************/
		/****** Code removed by Jay as it is causing an error ******/
		/****** This will be looked at later *******/
		/*
		Set @varLogMsg = 'Check Deduction Filler'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
										
		Set @varRuleNumber = '1142'
		Select @varFieldName = Field2,
			@varErrorMSG = Field3,
			@intSeverity = Cast(Field4 AS INT)
		from mapJobDataConfig
		Where mapJobDataConfigDetailID = @intJobDataConfigDetailID
			AND Field1 = @varRuleNumber

		Insert INTO mapTCSErrorLog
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
			DED.EmployeeID,
			'EmployeeID/Product',
			RTRIM(DED.EmployeeID),
			@varRuleNumber,
			Replace(@varErrorMSG,'#XX', @varRecordType),
			@intSeverity,
			@varFieldName,
			DED.Filler28
		from DataIOTCSValidationDeduction_250 DED
		Where DED.mapJobID = @intJobsID
			And DED.mapErrorCode is NULL
			And DED.Filler28 != ''
				
		Set @varLogMsg = @varLogMsg + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
*/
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