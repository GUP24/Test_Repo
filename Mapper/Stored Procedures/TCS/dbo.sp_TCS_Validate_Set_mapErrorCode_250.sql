Create Procedure stage.sp_TCS_Validate_Set_mapErrorCode_250 (
	@intEmployersID as int,
	@intJobsID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose : This Proc will perfrom the Setting of mapErrorCode on all record
			types for EmployeeIDs with a Severity of 2 (bypass)

Inputs : EmployersID
		JobID
		LoadLogID
		TestMode

Returns : None

Authors : Jay Buckley June 2, 2020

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

EXEC dbo.sp_TCS_Validation @intEmployersID,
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
		Declare @varRuleNumber varchar(10)
		Declare @intSeverity int
		Declare @varFieldName varchar(100)
		Declare @varErrorMSG varchar(500)
		Declare @intRecCnt int
		Declare @intTCSAuditLogID int
		Declare @intHeaderRead int
		Declare @intDemoRead int
		Declare @intCoverageRead int
		Declare @intDeductionRead int
		Declare @intFMLA1Read int
		Declare @intFMLA2Read int
		Declare @intTrailerRead int
		Declare @intHeaderWritten int
		Declare @intDemoWritten int
		Declare @intCoverageWritten int
		Declare @intDeductionWritten int
		Declare @intFMLA1Written int
		Declare @intFMLA2Written int
		Declare @intTrailerWritten int
		Declare @intPreEditResult int
		Declare @intJobDataConfigDetailID int

		Set @intTCSAuditLogID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'TCSAuditLogID')
		Set	@intJobDataConfigDetailID = (Select Value FROM mapJobsRegistry 
									Where  mapJobsID = @intJobSID  
									AND KeyValue = 'mapJobDataConfigDetailID')

		/*****************************************************************************
		Get all EmployeeIDs from mapErrorTable an insert into a TMP table
		******************************************************************************/
		Set @varLogMsg = 'Load distinct EmployeeIDs with Severity 3 into #tmp_Employeeid'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Select Distinct EmployeeID
			Into #TMP_EmployeeID
		From mapTCSErrorLog_250
		Where Severity = 2
		Group by EmployeeID

		Set @varLogMsg = @VARlOGmSG + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		/*****************************************************************************
		Error records out of Demo table
		******************************************************************************/
		Set @varLogMsg = 'Update mapErrorCode in DataIOTCSValidationDemo_250'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Update Demo
			Set Demo.mapErrorCode = 99
		From DataIOTCSValidationDemo_250 Demo
			Inner Join #TMP_EmployeeID TMP
				on Demo.EmployeeID = TMP.EmployeeID
		WHERE mapJobID = @intJobsID
			And Demo.EmployeeID = TMP.EmployeeID
			
		Set @varLogMsg = @VARlOGmSG + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Error records out of Coverage table
		******************************************************************************/
		Set @varLogMsg = 'Update mapErrorCode in DataIOTCSValidationCoverage_250'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Update COV
			Set COV.mapErrorCode = 99
		From DataIOTCSValidationCoverage_250 COV
			Inner Join #TMP_EmployeeID TMP
				on COV.EmployeeID = TMP.EmployeeID
		WHERE mapJobID = @intJobsID
			And COV.EmployeeID = TMP.EmployeeID
			
		Set @varLogMsg = @VARlOGmSG + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
		/*****************************************************************************
		Error records out of Deduction table
		******************************************************************************/
		Set @varLogMsg = 'Update mapErrorCode in DataIOTCSValidationDeduction_250'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Update Deduct
			Set Deduct.mapErrorCode = 99
		From DataIOTCSValidationDeduction_250 Deduct
			Inner Join #TMP_EmployeeID TMP
				on Deduct.EmployeeID = TMP.EmployeeID
		WHERE mapJobID = @intJobsID
			And Deduct.EmployeeID = TMP.EmployeeID
			
		Set @varLogMsg = @VARlOGmSG + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
		/*****************************************************************************
		Error records out of FMLA1 table
		******************************************************************************/
		Set @varLogMsg = 'Update mapErrorCode in DataIOTCSValidationFMLA1_250'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Update FML1
			Set FML1.mapErrorCode = 99
		From DataIOTCSValidationFMLA1_250 FML1
			Inner Join #TMP_EmployeeID TMP
				on FML1.EmployeeID = TMP.EmployeeID
		WHERE mapJobID = @intJobsID
			And FML1.EmployeeID = TMP.EmployeeID
			
		Set @varLogMsg = @VARlOGmSG + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
		/*****************************************************************************
		Error records out of FMLA2 table
		******************************************************************************/
		Set @varLogMsg = 'Update mapErrorCode in DataIOTCSValidationFMLA2_250'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Update FML2
			Set FML2.mapErrorCode = 99
		From DataIOTCSValidationFMLA2_250 FML2
			Inner Join #TMP_EmployeeID TMP
				on FML2.EmployeeID = TMP.EmployeeID
		WHERE mapJobID = @intJobsID
			And FML2.EmployeeID = TMP.EmployeeID
			
		Set @varLogMsg = @VARlOGmSG + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Check to see if there are any good Demo records
		******************************************************************************/
		Set @varLogMsg = 'Rule 1088 - Check for any good Demo records'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Set @intRecCnt = (Select Count(CustomerNumber)
							From DataIOTCSValidationDemo_250
							Where mapJobID = @intJobsID
								AND mapErrorCode is NULL)
								
		If @intRecCnt = 0
		BEGIN
			Set @varRuleNumber = '1088'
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
				NULL,
				NULL,
				NULL,
				NULL,
				@varRuleNumber,
				@varErrorMSG,
				@intSeverity,
				NULL,
				NULL
		END

		Set @varLogMsg = @VARlOGmSG + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Update Audit log with results
		******************************************************************************/
		Set @varLogMsg = 'Update Audit log with results'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
		Set @intPreEditResult =
			CASE 
				WHEN EXISTS (Select * from mapTCSErrorLog_250 ERG 
							Where ERG.mapJobID = @intJobsID 
							and ERG.Severity = 1) THEN 2
				ELSE 1
			END
		Update AUD
			Set AUD.PreEditComplete = 1,
				AUD.PreEditResult = @intPreEditResult,
				PreEditErrors = CASE
					WHEN EXISTS (Select * from mapTCSErrorLog_250 
								Where mapJobID = @intJobsID) THEN 1
				ELSE 0
				END
		From mapTCSAuditLog AUD
		Where AUD.mapAuditLogID = @intTCSAuditLogID
			AND AUD.mapJobID = @intJobsID

		Set @varLogMsg = @VARlOGmSG + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Count records for Audit and Summary Log
		******************************************************************************/
		Set @varLogMsg = 'Count records for Summary Log'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Set @intHeaderRead = (Select COUNT(RecordType)
								From DataIOTCSValidationHeader_250
								Where mapJobID = @intJobSID)
		Set @intHeaderWritten = (Select COUNT(RecordType)
								From DataIOTCSValidationHeader_250
								Where mapJobID = @intJobSID
									AND mapErrorCode is NULL)
		
		Set @intDemoRead = (Select COUNT(RecordType)
							From DataIOTCSValidationDemo_250
							Where mapJobID = @intJobSID)
		Set @intDemoWritten = (Select COUNT(RecordType)
								From DataIOTCSValidationDemo_250
								Where mapJobID = @intJobSID
									AND mapErrorCode is NULL)

		Set @intCoverageRead = (Select COUNT(RecordType)
								From DataIOTCSValidationCoverage_250
								Where mapJobID = @intJobSID)
		Set @intCoverageWritten = (Select COUNT(RecordType)
									From DataIOTCSValidationCoverage_250
									Where mapJobID = @intJobSID
									AND mapErrorCode is NULL)

		Set @intDeductionRead = (Select COUNT(RecordType)
								From DataIOTCSValidationDeduction_250
								Where mapJobID = @intJobSID)
		Set @intDeductionWritten = (Select COUNT(RecordType)
									From DataIOTCSValidationDeduction_250
									Where mapJobID = @intJobSID
									AND mapErrorCode is NULL)

		Set @intFMLA1Read = (Select COUNT(RecordType)
							From DataIOTCSValidationFMLA1_250
							Where mapJobID = @intJobSID)
		Set @intFMLA1Written = (Select COUNT(RecordType)
								From DataIOTCSValidationFMLA1_250
								Where mapJobID = @intJobSID
									AND mapErrorCode is NULL)

		Set @intFMLA2Read = (Select COUNT(RecordType)
							From DataIOTCSValidationFMLA2_250
							Where mapJobID = @intJobSID)
		Set @intFMLA2Written = (Select COUNT(RecordType)
								From DataIOTCSValidationFMLA2_250
								Where mapJobID = @intJobSID
									AND mapErrorCode is NULL)

		Set @intTrailerRead = (Select COUNT(RecordType)
							From DataIOTCSValidationTrailer_250
							Where mapJobID = @intJobSID)
		Set @intTrailerWritten = (Select COUNT(RecordType)
								From DataIOTCSValidationTrailer_250
								Where mapJobID = @intJobSID
									AND mapErrorCode is NULL)

		Set @varLogMsg = @VARlOGmSG + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Update Audit log with customner name and record counts
		******************************************************************************/
		Set @varLogMsg = 'Update Audit Log with customer name and record counts'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		Update AUD
			Set AUD.TCSCustomerName = HDR.CustomerName,
				AUD.TotalRecordCount = CAST(@intHeaderRead AS INT) + CAST(@intDemoRead AS INT) + 
										CAST(@intCoverageRead AS INT) + CAST(@intDeductionRead AS INT) + 
										CAST(@intFMLA1Read AS INT) + CAST(@intFMLA2Read AS INT) + 
										CAST(@intTrailerRead AS INT),
				AUD.TotalNumberEmployees = @intDemoRead,
				AUD.NumberEmployeesByPassed = CAST(@intDemoRead AS INT) - CAST(@intDemoWritten AS INT),
				TCSVersionNumber = HDR.FileVersion
		From mapTCSAuditLog AUD
			Inner Join DataIOTCSValidationHeader_250 HDR
				On HDR.mapJobID = @intJobsID
		Where AUD.mapAuditLogID = @intTCSAuditLogID
			AND AUD.mapJobID = @intJobsID

		Set @varLogMsg = @VARlOGmSG + ' - Complete'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

		/*****************************************************************************
		Insert Count records into Summary Log
		******************************************************************************/
---		Took out as the counts are needed for the email. The record counts can be deleted in sp_TCS_ConfigureEmail
---		If @intPreEditResult != 2
---		Begin
			Set @varLogMsg = 'Insert records into Summary Log'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

			Insert into mapTCSSummaryLog
				(mapAuditLogID,	mapRecordType,PreEditTrailerRecordCount, PreEditReadRecords, PreEditWrittenRecords, 
					PreEditBypassedRecords, CreateDate)
			SELECT @intTCSAuditLogID, '01', NULL, @intHeaderRead, @intHeaderWritten, 0, GetDate() UNION ALL
			SELECT @intTCSAuditLogID, '02', NULL, @intDemoRead, @intDemoWritten, 0, GetDate() UNION ALL
			SELECT @intTCSAuditLogID, '03', NULL, @intCoverageRead, @intCoverageWritten, 0, GetDate() UNION ALL
			SELECT @intTCSAuditLogID, '04', NULL, @intDeductionRead, @intDeductionWritten, 0, GetDate() UNION ALL
			SELECT @intTCSAuditLogID, '05', NULL, @intFMLA1Read, @intFMLA1Written, 0, GetDate() UNION ALL
			SELECT @intTCSAuditLogID, '06', NULL, @intFMLA2Read, @intFMLA2Written, 0, GetDate() UNION ALL
			SELECT @intTCSAuditLogID, '99', NULL, @intTrailerRead, @intTrailerWritten, 0, GetDate()
		
			Set @varLogMsg = @VARlOGmSG + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
---		END

		/*****************************************************************************
		Update Summary Log Variance
		******************************************************************************/
		If @intPreEditResult != 2
		Begin
			Set @varLogMsg = 'Update Summary Log Variance'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
			UPDATE SL
				SET [PreviousPreEditReadRecords]=SLPREV.PreEditReadRecords,
					[Variance%]=Convert(decimal(18,2),
					(ISNULL(SL.PreEditReadRecords ,0) - ISNULL(SLPREV.PreEditReadRecords,0)) / 
						CONVERT(NUMERIC(18,2),ISNULL(SLPREV.PreEditReadRecords,0)) * 100) 
			FROM mapTCSSummaryLog SL
				INNER JOIN mapTCSAuditLog AL 
					ON AL.mapAuditLogID =  SL.mapAuditLogID
				INNER JOIN mapTCSAuditLog ALPREV 
					ON ALPREV.[mapAuditLogID] = (SELECT TOP 1 mapAuditLogID          
												FROM [mapTCSAuditLog] AL2          
												WHERE ISNULL(AL.[TCSCustomerNumber],'') = 
														ISNULL(AL2.[TCSCustomerNumber],'') 
						AND AL2.mapAuditLogID<AL.mapAuditLogID 
				ORDER BY AL2.ExtractDate DESC, AL2.mapAuditLogID DESC)
				INNER JOIN mapTCSSummaryLog SLPREV 
					ON SLPREV.mapRecordType = SL.mapRecordType 
					AND ALPREV.mapAuditLogID = SLPREV.mapAuditLogID
			WHERE SL.mapAuditLogID=@intTCSAuditLogID
				AND ISNULL(SLPREV.PreEditReadRecords,0) <> 0
			
			Set @varLogMsg = @VARlOGmSG + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		End
			
		/*****************************************************************************
		Update Customer Name in mapTCSCustomerConfig
		******************************************************************************/
		If @intPreEditResult != 2
		Begin
			Set @varLogMsg = 'Update Customer Name in mapTCSCuastomerConfig'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
			Update CSTCFG
				Set CSTCFG.CustomerName = TAL.TCSCustomerName,
					CSTCFG.TCSActiveDate = CONVERT(VARCHAR(10), GETDATE(),120)
			From mapTCSCustomerConfig CSTCFG
				Inner Join mapTCSAuditLog TAL
					On TAL.mapAuditLogID = @intTCSAuditLogID
						AND TAL.mapJobID = @intJobsID
			Where CSTCFG.CustomerNumber = TAL.TCSCustomerNumber
				AND CSTCFG.CustomerName iS NULL
				AND CSTCFG.TCSActiveDate IS NULL
				AND TAL.PreEditResult != 2

			Set @varLogMsg = @VARlOGmSG + ' - Complete'
			Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		END
			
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

		--This wilAl Raise the Error with the SP Name :: Error Message Set Above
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