Create Procedure stage.sp_TCS_JobLogic_MGB_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for MGB Conversion
		  This SP will split one input file into several output files corresponding to the entries in the 
		  Job Data Config table.
		  
		  File creator rows are created dynamically in this SP. mapFileCreatorID (17736 - 18742 reserved for this job)
		  
		  New SP has been created to updates Trailers for each customer number (sp_TCS_DataIO_Update_TrailerCounts_Customer_Number)

	Inputs : ClientID
	JobID:	7858
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			5/01/2021

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate datetime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22271
	SET @intJobID = 7501
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_MGB_T01'

	Begin Try
	
	/*****************************************************************************
	Get Customer Number from Employer Table
	******************************************************************************/
	Set @varLogMsg = 'Get Customer Number from mapEmployers'

	Declare @CustomerNumber int
	
	Set @CustomerNumber = 
	(Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID)
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	
	/*****************************************************************************
	Error out Headers and create a new one
	******************************************************************************/
/*
	Set @varLogMsg = 'Error out Headers and Create new'

		Update HDR	
			Set HDR.mapErrorCode = 99
		From DataIOTCSHeader HDR
		Where HDR.mapJobID = @intjobID
			and HDR.mapDirectionFlag = 0
			
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/

	Set @varLogMsg = 'Insert New Headers from Job Data Config Table'

	Declare @intRecCnt varchar(5)
	Declare @intRecTot varchar(5)
	Declare @intRecTotCount int
	Declare @strCustNum varchar(10)


	SELECT @intRecTot = count(*) + 1
	FROM mapJobDataConfig
	WHERE mapJobID = @intJobID
	AND mapJobDataConfigDetailID = 383

	SELECT DISTINCT Field1, Field2, Field6 into #tempField6
	FROM mapJobDataConfig
	WHERE mapJobID = @intJobID
	AND mapJobDataConfigDetailID = 383

	SELECT @intRecTotCount = count(*) + 1
	FROM #tempField6

	SET @intRecCnt = 1
	
	WHILE (cast(@intRecCnt as int) < @intRecTotCount  )
	 BEGIN    

		Insert Into DataIOTCSHeader (
			mapDataChangeDate,
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			RecordType,
			ProcessDateTime,
			CustomerNumber,
			CustomerName,
			EnrollmentType)
		SELECT 
			GetDate (),
			@intJobID,
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'01',
			REPLACE((CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'),' ', '-'),
			c.Field6,
			c.Field2,
			'1'
		FROM #tempField6 c 
		WHERE Field1 = @intRecCnt
--		FROM mapJobDataConfig c 
-- 		WHERE c.mapJobID = @intJobID
--		AND c.mapJobDataConfigDetailID = 383
--		AND c.Field1 = @intRecCnt
		
		Set @intRecCnt = Cast(@intRecCnt as int) + 1
	END

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	 
	/*****************************************************************************
	Update Customer Number with Job Data Config Table - Demo
	******************************************************************************/
	Set @varLogMsg = 'Update Customer Number with Job Data Config Table - Demo'

	UPDATE d 
	SET CustomerNumber = c.Field6
	FROM DataIOTCSDemo d 
			INNER JOIN mapJobDataConfig c ON d.mapJobID = c.mapJobID 
				AND SUBSTRING(d.employeeid, 1,3) = c.Field4 
				AND c.mapJobDataConfigDetailID = 383
	WHERE d.mapJobID = @intJobID
	AND d.mapDirectionFlag = 0
	
	
	-- Error out Demo if Customer Number is the same as original MGB. We do not want this loaded or sent to pre-edit
	UPDATE d 
	SET mapErrorCode = 99
	FROM DataIOTCSDemo d 
	WHERE d.mapJobID = @intJobID
	AND d.mapDirectionFlag = 0
	AND CustomerNumber = @CustomerNumber

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/*****************************************************************************
	Update Customer Number with Job Data Config Table - Cov
	******************************************************************************/
	Set @varLogMsg = 'Update Customer Number with Job Data Config Table - Cov'

	UPDATE d 
	SET CustomerNumber = c.Field6
	FROM DataIOTCSCoverage d 
			INNER JOIN mapJobDataConfig c ON d.mapJobID = c.mapJobID 
				AND SUBSTRING(d.employeeid, 1,3) = c.Field4 
				AND c.mapJobDataConfigDetailID = 383
	WHERE d.mapJobID = @intJobID
	AND d.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	/*****************************************************************************
	Update Customer Number with Job Data Config Table - FMLA1
	******************************************************************************/
	Set @varLogMsg = 'Update Customer Number with Job Data Config Table - FMLA1'

	UPDATE d 
	SET CustomerNumber = c.Field6
	FROM DataIOTCSFMLA1 d 
			INNER JOIN mapJobDataConfig c ON d.mapJobID = c.mapJobID 
				AND SUBSTRING(d.employeeid, 1,3) = c.Field4 
				AND c.mapJobDataConfigDetailID = 383
	WHERE d.mapJobID = @intJobID
	AND d.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	/*****************************************************************************
	Update Customer Number with Job Data Config Table - FMLA2
	******************************************************************************/
	Set @varLogMsg = 'Update Customer Number with Job Data Config Table - FMLA2'

	UPDATE d 
	SET CustomerNumber = c.Field6
	FROM DataIOTCSFMLA2 d 
			INNER JOIN mapJobDataConfig c ON d.mapJobID = c.mapJobID 
				AND SUBSTRING(d.employeeid, 1,3) = c.Field4 
				AND c.mapJobDataConfigDetailID = 383
	WHERE d.mapJobID = @intJobID
	AND d.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/*****************************************************************************
	Update Customer Number with Job Data Config Table - Deduction
	******************************************************************************/
	Set @varLogMsg = 'Update Customer Number with Job Data Config Table - Deduction'

	UPDATE d 
	SET CustomerNumber = c.Field6
	FROM DataIOTCSDeduction d 
			INNER JOIN mapJobDataConfig c ON d.mapJobID = c.mapJobID 
				AND SUBSTRING(d.employeeid, 1,3) = c.Field4 
				AND c.mapJobDataConfigDetailID = 383
	WHERE d.mapJobID = @intJobID
	AND d.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/*****************************************************************************
	Error out Trailers and create a new one
	******************************************************************************/
	Set @varLogMsg = 'Error out Trailers and Create new'
/*	
	Update TRL	
		Set TRL.mapErrorCode = 99
	From DataIOTCSTrailer TRL
	Where TRL.mapJobID = @intjobID
		and TRL.mapDirectionFlag = 0
*/		

	EXEC sp_TCS_DataIO_Update_TrailerCounts_Customer_Number @intClientID, @intJobID, @intJobRunLogID, @CustomerNumber                                                


	SET @intRecCnt = 1
	
	WHILE (cast(@intRecCnt as int) < @intRecTotCount  )
	BEGIN    

		SELECT 
			@strCustNum = c.Field6
 		FROM mapJobDataConfig c 
 		WHERE c.mapJobID = @intJobID
		AND c.mapJobDataConfigDetailID = 383
		AND c.Field1 = @intRecCnt

		Insert Into DataIOTCSTrailer (
			mapDataChangeDate,
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			RecordType,
			CustomerNumber		)
		SELECT 
			GetDate (),
			@intJobID,
			@intJobRunLogID,
			0,
				@intSystemID,
			@intClientID,
			'99',
			c.Field6
		FROM #tempField6 c
		WHERE Field1 = @intRecCnt
--		FROM mapJobDataConfig c 
--		WHERE c.mapJobID = @intJobID
--		AND c.mapJobDataConfigDetailID = 383
--		AND c.Field1 = @intRecCnt
			
		EXEC sp_TCS_DataIO_Update_TrailerCounts_Customer_Number @intClientID, @intJobID, @intJobRunLogID, @strCustNum                                                
	
		Set @intRecCnt = Cast(@intRecCnt as int) + 1
	END
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/*****************************************************************************
	Clear out file creator and add new  rows 
	******************************************************************************/
	Set @varLogMsg = 'Delete existing file creator steps'

	DELETE from mapFileCreator where mapJobsID = @intJobID and mapEmployersID = @intClientID and ProcessOrder < 100 AND ActiveFileCreatorStep = 1

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	Set @varLogMsg = 'Insert new file creator steps'

	Declare @intFileCreatorId int

	SET @intRecCnt = 1
    	SELECT @intFileCreatorId = 17735 --MAX(mapFileCreatorId) from mapFileCreator (17736 - 18742 reserved for this job)
	
	WHILE (cast(@intRecCnt as int) < @intRecTotCount  )
	 BEGIN    
	    SET @intFileCreatorId = @intFileCreatorId + 1

		Insert Into mapFileCreator (
		    mapFileCreatorId,
			mapEmployersID,
			mapJobsID,
			mapFileFormatsID,
			ProcessOrder,
			FileDirectory,
			FileNamePrefix,
			FileName,
			FileNameSuffix,
			SQLStatement,
			UseSQL,
			ParentFileFormatsID,
			ChapterNames,
			mapFileTypesID,
			ArchiveFile,
			EncryptFile,
			mapJobsEncryptionTypeID,
			mapJobsFTPID,
			mapDelimTypesID,
			PrintHeader,
			mapFileCreatorStandardID,
			EOLDelimTypesID,
			ActiveFileCreatorStep)

		SELECT
		    @intFileCreatorId,
			2265,
			@intJobID,
			1507,
			@intRecCnt,
			'D:\Interface\In\TCS\MGB\T01_TCS_Unum\Data\',
			NULL,
			c.Field6,
			'.txt',
			'SELECT * FROM DataIOTCSHeader WHERE [mapJobID] = @intJobsID 	AND		[mapErrorCode] IS NULL	AND		[mapDirectionFlag] = 0 	AND		[CustomerNumber] = ' + c.Field6,
			1,
			NULL,
			NULL,
			1,
			1,
			0,
			1,
			8375,
			1,
			0,
			NULL,
			NULL,
			1
		FROM #tempField6 c
		WHERE Field1 = @intRecCnt

-- 		FROM mapJobDataConfig c 
-- 		WHERE c.mapJobID = @intJobID
--		AND c.mapJobDataConfigDetailID = 383
--		AND c.Field1 = @intRecCnt

	    SET @intFileCreatorId = @intFileCreatorId + 1

		Insert Into mapFileCreator (
		    mapFileCreatorId,
			mapEmployersID,
			mapJobsID,
			mapFileFormatsID,
			ProcessOrder,
			FileDirectory,
			FileNamePrefix,
			FileName,
			FileNameSuffix,
			SQLStatement,
			UseSQL,
			ParentFileFormatsID,
			ChapterNames,
			mapFileTypesID,
			ArchiveFile,
			EncryptFile,
			mapJobsEncryptionTypeID,
			mapJobsFTPID,
			mapDelimTypesID,
			PrintHeader,
			mapFileCreatorStandardID,
			EOLDelimTypesID,
			ActiveFileCreatorStep)

		SELECT
		    @intFileCreatorId,
			2265,
			@intJobID,
			1508,
			@intRecCnt,
			'D:\Interface\In\TCS\MGB\T01_TCS_Unum\Data\',
			NULL,
			c.Field6,
			'.txt',
			'SELECT * FROM DataIOTCSDemo WHERE [mapJobID] = @intJobsID 	AND		[mapErrorCode] IS NULL	AND		[mapDirectionFlag] = 0 	AND		[CustomerNumber] = ' + c.Field6 + ' ORDER BY [EmployeeID] ',
			1,
			NULL,
			NULL,
			1,
			1,
			0,
			1,
			8375,
			1,
			0,
			NULL,
			NULL,
			1
		FROM #tempField6 c
		WHERE Field1 = @intRecCnt
-- 		FROM mapJobDataConfig c 
-- 		WHERE c.mapJobID = @intJobID
--		AND c.mapJobDataConfigDetailID = 383
--		AND c.Field1 = @intRecCnt

	    SET @intFileCreatorId = @intFileCreatorId + 1

		Insert Into mapFileCreator (
		    mapFileCreatorId,
			mapEmployersID,
			mapJobsID,
			mapFileFormatsID,
			ProcessOrder,
			FileDirectory,
			FileNamePrefix,
			FileName,
			FileNameSuffix,
			SQLStatement,
			UseSQL,
			ParentFileFormatsID,
			ChapterNames,
			mapFileTypesID,
			ArchiveFile,
			EncryptFile,
			mapJobsEncryptionTypeID,
			mapJobsFTPID,
			mapDelimTypesID,
			PrintHeader,
			mapFileCreatorStandardID,
			EOLDelimTypesID,
			ActiveFileCreatorStep)

		SELECT
		    @intFileCreatorId,
			2265,
			@intJobID,
			3455,
			@intRecCnt,
			'D:\Interface\In\TCS\MGB\T01_TCS_Unum\Data\',
			NULL,
			c.Field6,
			'.txt',
			'SELECT * FROM DataIOTCSCoverage WHERE [mapJobID] = @intJobsID 	AND		[mapErrorCode] IS NULL	AND		[mapDirectionFlag] = 0 	AND		[CustomerNumber] = ' + c.Field6 + ' ORDER BY [EmployeeID], [Product], [Policy] ',
			1,
			NULL,
			NULL,
			1,
			1,
			0,
			1,
			8375,
			1,
			0,
			NULL,
			NULL,
			1
		FROM #tempField6 c
		WHERE Field1 = @intRecCnt
-- 		FROM mapJobDataConfig c 
-- 		WHERE c.mapJobID = @intJobID
--		AND c.mapJobDataConfigDetailID = 383
--		AND c.Field1 = @intRecCnt

	    SET @intFileCreatorId = @intFileCreatorId + 1

		Insert Into mapFileCreator (
		    mapFileCreatorId,
			mapEmployersID,
			mapJobsID,
			mapFileFormatsID,
			ProcessOrder,
			FileDirectory,
			FileNamePrefix,
			FileName,
			FileNameSuffix,
			SQLStatement,
			UseSQL,
			ParentFileFormatsID,
			ChapterNames,
			mapFileTypesID,
			ArchiveFile,
			EncryptFile,
			mapJobsEncryptionTypeID,
			mapJobsFTPID,
			mapDelimTypesID,
			PrintHeader,
			mapFileCreatorStandardID,
			EOLDelimTypesID,
			ActiveFileCreatorStep)

		SELECT
		    @intFileCreatorId,
			2265,
			@intJobID,
			1510,
			@intRecCnt,
			'D:\Interface\In\TCS\MGB\T01_TCS_Unum\Data\',
			NULL,
			c.Field6,
			'.txt',
			'SELECT * FROM DataIOTCSDeduction WHERE [mapJobID] = @intJobsID 	AND		[mapErrorCode] IS NULL	AND		[mapDirectionFlag] = 0 	AND		[CustomerNumber] = ' + c.Field6 + ' ORDER BY [EmployeeID] ',
			1,
			NULL,
			NULL,
			1,
			1,
			0,
			1,
			8375,
			1,
			0,
			NULL,
			NULL,
			1
		FROM #tempField6 c
		WHERE Field1 = @intRecCnt
-- 		FROM mapJobDataConfig c 
-- 		WHERE c.mapJobID = @intJobID
--		AND c.mapJobDataConfigDetailID = 383
--		AND c.Field1 = @intRecCnt

	    SET @intFileCreatorId = @intFileCreatorId + 1

		Insert Into mapFileCreator (
		    mapFileCreatorId,
			mapEmployersID,
			mapJobsID,
			mapFileFormatsID,
			ProcessOrder,
			FileDirectory,
			FileNamePrefix,
			FileName,
			FileNameSuffix,
			SQLStatement,
			UseSQL,
			ParentFileFormatsID,
			ChapterNames,
			mapFileTypesID,
			ArchiveFile,
			EncryptFile,
			mapJobsEncryptionTypeID,
			mapJobsFTPID,
			mapDelimTypesID,
			PrintHeader,
			mapFileCreatorStandardID,
			EOLDelimTypesID,
			ActiveFileCreatorStep)

		SELECT
		    @intFileCreatorId,
			2265,
			@intJobID,
			1511,
			@intRecCnt,
			'D:\Interface\In\TCS\MGB\T01_TCS_Unum\Data\',
			NULL,
			c.Field6,
			'.txt',
			'SELECT * FROM DataIOTCSFMLA1 WHERE [mapJobID] = @intJobsID 	AND		[mapErrorCode] IS NULL	AND		[mapDirectionFlag] = 0 	AND		[CustomerNumber] = ' + c.Field6 + ' ORDER BY [EmployeeID] ',
			1,
			NULL,
			NULL,
			1,
			1,
			0,
			1,
			8375,
			1,
			0,
			NULL,
			NULL,
			1
		FROM #tempField6 c
		WHERE Field1 = @intRecCnt
--		FROM mapJobDataConfig c 
--		WHERE c.mapJobID = @intJobID
--		AND c.mapJobDataConfigDetailID = 383
--		AND c.Field1 = @intRecCnt

	    SET @intFileCreatorId = @intFileCreatorId + 1

		Insert Into mapFileCreator (
		    mapFileCreatorId,
			mapEmployersID,
			mapJobsID,
			mapFileFormatsID,
			ProcessOrder,
			FileDirectory,
			FileNamePrefix,
			FileName,
			FileNameSuffix,
			SQLStatement,
			UseSQL,
			ParentFileFormatsID,
			ChapterNames,
			mapFileTypesID,
			ArchiveFile,
			EncryptFile,
			mapJobsEncryptionTypeID,
			mapJobsFTPID,
			mapDelimTypesID,
			PrintHeader,
			mapFileCreatorStandardID,
			EOLDelimTypesID,
			ActiveFileCreatorStep)

		SELECT
		    @intFileCreatorId,
			2265,
			@intJobID,
			1512,
			@intRecCnt,
			'D:\Interface\In\TCS\MGB\T01_TCS_Unum\Data\',
			NULL,
			c.Field6,
			'.txt',
			'SELECT * FROM DataIOTCSFMLA2 WHERE [mapJobID] = @intJobsID 	AND		[mapErrorCode] IS NULL	AND		[mapDirectionFlag] = 0 	AND		[CustomerNumber] = ' + c.Field6 + ' ORDER BY [EmployeeID] ',
			1,
			NULL,
			NULL,
			1,
			1,
			0,
			1,
			8375,
			1,
			0,
			NULL,
			NULL,
			1
		FROM #tempField6 c
		WHERE Field1 = @intRecCnt
-- 		FROM mapJobDataConfig c 
-- 		WHERE c.mapJobID = @intJobID
--		AND c.mapJobDataConfigDetailID = 383
--		AND c.Field1 = @intRecCnt

	    SET @intFileCreatorId = @intFileCreatorId + 1

		Insert Into mapFileCreator (
		    mapFileCreatorId,
			mapEmployersID,
			mapJobsID,
			mapFileFormatsID,
			ProcessOrder,
			FileDirectory,
			FileNamePrefix,
			FileName,
			FileNameSuffix,
			SQLStatement,
			UseSQL,
			ParentFileFormatsID,
			ChapterNames,
			mapFileTypesID,
			ArchiveFile,
			EncryptFile,
			mapJobsEncryptionTypeID,
			mapJobsFTPID,
			mapDelimTypesID,
			PrintHeader,
			mapFileCreatorStandardID,
			EOLDelimTypesID,
			ActiveFileCreatorStep)

		SELECT
		    @intFileCreatorId,
			2265,
			@intJobID,
			1513,
			@intRecCnt,
			'D:\Interface\In\TCS\MGB\T01_TCS_Unum\Data\',
			NULL,
			c.Field6,
			'.txt',
			'SELECT * FROM DataIOTCSTrailer WHERE [mapJobID] = @intJobsID 	AND		[mapErrorCode] IS NULL	AND		[mapDirectionFlag] = 0 	AND		[CustomerNumber] = ' + c.Field6,
			1,
			NULL,
			NULL,
			1,
			1,
			0,
			1,
			8375,
			1,
			0,
			NULL,
			NULL,
			1
		FROM #tempField6 c
		WHERE Field1 = @intRecCnt
-- 		FROM mapJobDataConfig c 
-- 		WHERE c.mapJobID = @intJobID
--		AND c.mapJobDataConfigDetailID = 383
--		AND c.Field1 = @intRecCnt


		Set @intRecCnt = Cast(@intRecCnt as int) + 1

	END
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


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
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	RaisError (@varMessage, 16, 1)

	End Catch
	
End

go
dba.stagetodbo
go
