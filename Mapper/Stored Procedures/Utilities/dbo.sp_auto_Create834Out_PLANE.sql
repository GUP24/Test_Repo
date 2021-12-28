   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_auto_Create834Out_PLANE]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_auto_Create834Out_PLANE]
GO



CREATE PROCEDURE [STAGE].[sp_auto_Create834Out_PLANE]
								(
								@intEmployersID as int
								)


AS


/******************************************************************
Purpose :	This Proc will create a template for a new PLANE 834 job

Inputs  :   EmployersID
		
Returns :   None

Authors	:	Richard W. Collins			11/22/2005

						
History	:	Richard W. Collins			11/28/2005		Modified
			Added FileLoadLocation record for PLANE job
			
			Gopala						10/23/2008		Modified
			Modified SP for new Dataprocessor Plane.biz extract


Notes:		

Sample:

exec 	[dbo].[sp_auto_Create834Out_PLANE]	xxx
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varEmp				varchar(255)
DECLARE	@intJobsID			int
DECLARE	@intCurrentServer	int
DECLARE	@varTemp			varchar(50)
DECLARE	@varTemp2			varchar(50)
DECLARE	@intFTPID			int

DECLARE	@iErrorReportID		int
DECLARE	@iFileCreatorID		int

DECLARE	@iFileCompressionID	int

DECLARE	@iErrorReportID2	int
DECLARE	@iFileCreatorID2	int

/*
	DECLARE	@intEmployersID		int

	SET	@intEmployersID			= xxx
*/

SELECT	TOP 1 @intCurrentServer = mapServerAddressesID
FROM	mapServerAddresses
WHERE	CurrentDatabase = 1

SELECT	@varEmp = EmployerName
FROM	mapEmployers
WHERE	mapEmployersID = @intEmployersID

SELECT 	@intJobsID = MAX(mapJobsID) + 1
FROM	mapJobs

/******************************************************************
		mapJobs
*******************************************************************/
INSERT 	INTO mapJobs
		(
		mapJobsID,
		mapEmployersID,
		JobName,
		Direction,
		SourceServerAddressID,
		DestServerAddressID,
		ActiveJob,
		mapBAFFStandardID,
		mapJobsTypeID,
		SSISServerAddressID
		)
VALUES
		(
		@intJobsID,
		@intEmployersID,
		LEFT('PLANE ' + @varEmp + ' ANSI 834', 50),
		'OUT',
		78,
		@intCurrentServer,
		1,
		1,
		1150,
		2
		)
		

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapJobsPrefs
*******************************************************************/
INSERT INTO mapJobsPrefs
		(
		mapJobsID,
		mapConfigID,
		TestMode,
		NextYearMode,
		OutboundChangesOnly,
		AuditMode
		)
VALUES
		(
		@intJobsID,
		0,
		1,
		0,
		0,
		0
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapJobsFileFormats
*******************************************************************/
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 400)	--	834ST
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 401)	--	834BGN
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 402)	--	834REF
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 403)	--	834DTP
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 404)	--	834N1
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 405)	--	834ACT
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 406)	--	834INS
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 407)	--	834NM1
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 408)	--	834PER
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 409)	--	834N3
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 410)	--	834N4
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 411)	--	834DMG
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 412)	--	834ICM
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 413)	--	834AMT
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 414)	--	834HLH
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 415)	--	834LUI
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 416)	--	834DSB
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 417)	--	834HD
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 418)	--	834IDC
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 419)	--	834LX
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 420)	--	834PLA
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 421)	--	834COB
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 422)	--	834SE
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 423)	--	834ISA
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 424)	--	834IEA
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 425)	--	834GS
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 426)	--	834GE
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 427)	--	834TA1
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 428)	--	834AK1
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 429)	--	834AK2
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 430)	--	834AK3
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 431)	--	834AK4
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 432)	--	834AK5
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 433)	--	834AK9

-- PLANE
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 29)	--	Inbound BAFF 4.0 Header Data
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 35)	--	Inbound BAFF 4.0 Beneficiary Coverage Percents Data
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 36)	--	Inbound BAFF 4.0 Org Field Data
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 40)	--	DataIn BAFF 4.5 Employee
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 41)	--	DataIn BAFF 4.5 Salary Illustration

INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 436)	--	DataIn BAFF 5.0 Employee Additional Information
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 437)	--	DataIn BAFF 5.0 COB Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 438)	--	DataIn BAFF 5.0 COB Coverage Assignment
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 439)	--	DataIn BAFF 5.0 Next Year Salaries
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 440)	--	DataIn BAFF 5.0 Employee Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 441)	--	DataIn BAFF 5.0 Employee Pending Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 442)	--	DataIn BAFF 5.0 Dependent
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 443)	--	DataIn BAFF 5.0 Dependent Additional Information
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 444)	--	DataIn BAFF 5.0 Dependent Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 445)	--	DataIn BAFF 5.0 Trailer




IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/************************************************************
		mapJobsFTP - Get PLANE BAFF File
************************************************************/
SELECT 	@intFTPID = MAX(mapJobsFTPID) + 1
FROM	mapJobsFTP


INSERT	INTO mapJobsFTP(
		[mapJobsFTPID],
		[mapJobsID],
		[URL],
		[Description],
		[UserID],
		[Password],
		[Path],
		[GetFileName],
		[DeleteFile]
		)
		(
		SELECT DISTINCT
		@intFTPID,                                                 		-- [mapJobsFTPID]
		@intJobsID,                                                    	-- [mapJobsID]
		'\\Chadat08\p2k\0 Data Return and Data Verification\BAFF Testing\',                                                 -- [URL]
		'PLANE BAFF',                                              -- [Description]
		'',                                                     	-- [UserID]
		'',                                                   	-- [Password]
		'',                                               -- [Path]
		NULL,                                             -- [GetFileName]
		0                                                  				-- [DeleteFile]
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapBusinessRules - Data Extraction
*******************************************************************/
/*
SET	@varTemp = '999' + CAST(@intJobsID as varchar)

INSERT INTO mapBusinessRules
		(
		mapBusinessRulesID,
		mapEmployersID,
		mapJobsID,
		RuleName,
		mapSysProcessTypesID,
		SQLorSP,
		SystemRule,
		[Active]
		)
VALUES
		(
		CAST(@varTemp as int),
		@intEmployersID,
		@intJobsID,
		@varEmp + ' PLANE ANSI 834',
		2,
		'EXEC sp_Interface_834_Standard_65_Plane @intEmployersID, @intJobsID',
		0,
		1
		)
		
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END
*/
/******************************************************************
		mapBusinessRules - Delete Inbound Working Tables
*******************************************************************/
/*
SET	@varTemp2 = '888' + CAST(@intJobsID as varchar)

INSERT INTO mapBusinessRules
		(
		mapBusinessRulesID,
		mapEmployersID,
		mapJobsID,
		RuleName,
		mapSysProcessTypesID,
		SQLorSP,
		SystemRule,
		[Active]
		)
VALUES
		(
		CAST(@varTemp2 as int),
		@intEmployersID,
		@intJobsID,
		'Delete data from BAFF In Tables',
		2,
		'EXEC sp_br_DeleteTablesForJob @intEmployersID, @intJobsID',
		0,
		1
		)
		
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END
*/

	
/******************************************************************
		mapJobRegistry
*******************************************************************/
INSERT INTO mapJobsRegistry	(mapEmployersID, mapJobsID, KeyValue, [Value])
VALUES (@intEmployersID, @intJobsID, 'ConsolidatePlusMonth', 0)


INSERT INTO mapJobsRegistry	(mapEmployersID, mapJobsID, KeyValue, [Value])
VALUES (@intEmployersID, @intJobsID, 'StaticFileName', 112)


INSERT INTO mapJobsRegistry	(mapEmployersID, mapJobsID, KeyValue, [Value])
VALUES (@intEmployersID, @intJobsID, 'StaticErrorFileName', 112)


INSERT INTO mapJobsRegistry	(mapEmployersID, mapJobsID, KeyValue, [Value])
VALUES (@intEmployersID, @intJobsID, 'sp_JobLogic', 'sp_JobLogic_xxxxxxxxxxx')

INSERT INTO mapJobsRegistry	(mapEmployersID, mapJobsID, KeyValue, [Value])
VALUES (@intEmployersID, @intJobsID, 'pbBeforeElections', '0')

INSERT INTO mapJobsRegistry	(mapEmployersID, mapJobsID, KeyValue, [Value])
VALUES (@intEmployersID, @intJobsID, 'EmployerOverride', 'XXXXX')

INSERT INTO mapJobsRegistry	(mapEmployersID, mapJobsID, KeyValue, [Value])
VALUES (@intEmployersID, @intJobsID, 'RestoreArchiveFromLoadLogID', '-1')


INSERT INTO mapJobsRegistry	(mapEmployersID, mapJobsID, KeyValue, [Value])
VALUES (@intEmployersID, @intJobsID, 'RemoveDashesFromOF', '1')


INSERT INTO mapJobsRegistry	(mapEmployersID, mapJobsID, KeyValue, [Value])
VALUES (@intEmployersID, @intJobsID, 'RemoveDashesFromNM109', '1')


INSERT INTO mapJobsRegistry	(mapEmployersID, mapJobsID, KeyValue, [Value])
VALUES (@intEmployersID, @intJobsID, 'OE_Flag', '0')


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapProcessOrder
*******************************************************************/
/*
INSERT INTO mapProcessOrder	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
VALUES (@intEmployersID, @intJobsID, 1, 31, 0, NULL, 'Download BAFF File from Network', 1, 1)

INSERT INTO mapProcessOrder	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
VALUES (@intEmployersID, @intJobsID, 2, 2, 0, CAST(@varTemp2 as int), 'Delete data from tables', 1, 1)

INSERT INTO mapProcessOrder	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
VALUES (@intEmployersID, @intJobsID, 3, 35, 0, NULL, 'Load data from file into BAFFIn tables - .NET', 1, 1)
*/

INSERT INTO mapProcessOrder	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
VALUES (@intEmployersID, @intJobsID, 4, 36, 1, CAST(@varTemp as int), 'Data Processor .NET', 1, 1)


INSERT INTO mapProcessOrder	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
VALUES (@intEmployersID, @intJobsID, 5, 4, 0, NULL, 'Create the file', 1, 1)


INSERT INTO mapProcessOrder	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
VALUES (@intEmployersID, @intJobsID, 6, 34, 0, NULL, 'Hipaa Validation Report', 1, 1)


-- FTP file
INSERT 	INTO mapProcessOrder
		(
		mapEmployersID, 
		mapJobsID, 
		ProcessOrder, 
		mapFunctionsID, 
		UsesMapFileLoadLogID, 
		[Value], 
		ProcessDescription, 
		ActiveProcess, 
		WebActive
		)
VALUES
		(
		@intEmployersID, 
		@intJobsID, 
		7, 
		17, 
		0, 
		Null, 
		'FTP File', 
		0, 
		1
		)
/*
INSERT INTO mapProcessOrder	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
VALUES (@intEmployersID, @intJobsID, 8, 32, 0, NULL, 'BA Delete File(s) from SDES Site', 0, 1)
*/		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapErrorReport
*******************************************************************/
INSERT 	INTO mapErrorReport
		(
		mapEmployersID,
		mapJobsID,
		ClientName,
		InterfaceName,
		FileDirectory,
		FileNamePrefix,
		FileName,
		FileNameSuffix,
		EncryptFile,
		mapJobsFTPID
		)
VALUES
		(
		@intEmployersID, 	--mapEmployersID,
		@intJobsID,			--mapJobsID,
		@varEmp,			--ClientName,
		'ANSI 834',			--InterfaceName,
		'C:\Interface\Out\' + @varEmp + '\ANSI_834\Error\', --FileDirectory,
		@varEmp + '_ANSI_834_',		--FileNamePrefix,
		NULL,				--FileName,
		'_err.html',		--FileNameSuffix,
		1, 					--EncryptFile,
		NULL				--mapJobsFTPID
		)	


SELECT	@iErrorReportID = [mapErrorReportID]
FROM	mapErrorReport
WHERE	[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapErrorReport - PLANE File
*******************************************************************/
INSERT 	INTO mapErrorReport
		(
		mapEmployersID,
		mapJobsID,
		ClientName,
		InterfaceName,
		FileDirectory,
		FileNamePrefix,
		FileName,
		FileNameSuffix,
		EncryptFile,
		mapJobsFTPID
		)
VALUES
		(
		@intEmployersID, 	--mapEmployersID,
		@intJobsID,			--mapJobsID,
		@varEmp,			--ClientName,
		'ANSI 834',			--InterfaceName,
		'\\Chadat08\P2K\0 Data Return and Data Verification\' + @varEmp + '\ANSI_834\Error\', --FileDirectory,
		@varEmp + '_ANSI_834_',		--FileNamePrefix,
		NULL,				--FileName,
		'_err.html',		--FileNameSuffix,
		1, 					--EncryptFile,
		NULL				--mapJobsFTPID
		)	


SELECT	@iErrorReportID2 = [mapErrorReportID]
FROM	mapErrorReport
WHERE	[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapFileCreator
*******************************************************************/
INSERT 	INTO mapFileCreator
		(
		mapEmployersID,
		mapJobsID,
		FileDirectory,
		FileNamePrefix,
		FileNameSuffix,
		mapFileTypesID,
		ArchiveFile,
		EncryptFile,
		mapJobsEncryptionTypeID,
		mapJobsFTPID,
		mapDelimTypesID,
		mapFileCreatorStandardID,
		EOLDelimTypesID
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		'C:\Interface\Out\' + @varEmp + '\ANSI_834\Data\',
		@varEmp + '_ANSI_834_',
		'.txt',
		4,
		1,
		1,
		1,
		@intFTPID,
		6,
		12,
		8
		)
		
	
SELECT	@iFileCreatorID = [mapFileCreatorID]
FROM	mapFileCreator
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END

/******************************************************************
		mapFileCreator - PLANE
*******************************************************************/
/*
INSERT 	INTO mapFileCreator
		(
		mapEmployersID,
		mapJobsID,
		FileDirectory,
		FileNamePrefix,
		FileNameSuffix,
		mapFileTypesID,
		ArchiveFile,
		EncryptFile,
		mapJobsEncryptionTypeID,
		mapJobsFTPID,
		mapDelimTypesID,
		mapFileCreatorStandardID,
		EOLDelimTypesID
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		'\\Chadat08\P2K\0 Data Return and Data Verification\' + @varEmp + '\ANSI_834\Data\',
		@varEmp + '_ANSI_834_',
		'.txt',
		4,
		1,
		1,
		1,
		@intFTPID,
		6,
		12,
		8
		)
*/		
	
SELECT	@iFileCreatorID2 = [mapFileCreatorID]
FROM	mapFileCreator
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


	
/************************************************************
		mapJobFileCompression
************************************************************/
SELECT 	@iFileCompressionID = MAX(mapJobFileCompressionID) + 1
FROM	mapJobFileCompression                              	-- [mapJobFileCompressionID]


INSERT	INTO mapJobFileCompression
		(
		[mapJobFileCompressionID],
		[mapJobsID],
		[mapJobsEncryptionTypeID]
		)
		(
		SELECT 	
				@iFileCompressionID,											-- [mapJobFileCompressionID]
				@intJobsID,                                                    	-- [mapJobsID]
				1                                      							-- [mapJobsEncryptionTypeID]
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


/************************************************************
		mapJobFileCompressionFileCreator
************************************************************/
INSERT	INTO mapJobFileCompressionFileCreator
		(
		[mapFileCreatorID],
		[mapJobsID],
		[mapJobFileCompressionID]
		)
		(
		SELECT 
				@iFileCreatorID,                                             	-- [mapFileCreatorID]
				@intJobsID,                                                    	-- [mapJobsID]
				@iFileCompressionID                                      		-- [mapJobFileCompressionID]
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END
/*
INSERT	INTO mapJobFileCompressionFileCreator
		(
		[mapFileCreatorID],
		[mapJobsID],
		[mapJobFileCompressionID]
		)
		(
		SELECT 
				@iFileCreatorID2,                                             	-- [mapFileCreatorID]
				@intJobsID,                                                    	-- [mapJobsID]
				@iFileCompressionID                                      		-- [mapJobFileCompressionID]
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END
*/
/************************************************************
		mapJobFileCompressionErrorReport
************************************************************/
INSERT	INTO mapJobFileCompressionErrorReport
		(
		[mapErrorReportID],
		[mapJobsID],
		[mapJobFileCompressionID]
		)
		(
		SELECT 
				@iErrorReportID,                                             	-- [mapErrorReportID]
				@intJobsID,                                                    	-- [mapJobsID]
				@iFileCompressionID                                      		-- [mapJobFileCompressionID]
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END

INSERT	INTO mapJobFileCompressionErrorReport
		(
		[mapErrorReportID],
		[mapJobsID],
		[mapJobFileCompressionID]
		)
		(
		SELECT 
				@iErrorReportID2,                                             	-- [mapErrorReportID]
				@intJobsID,                                                    	-- [mapJobsID]
				@iFileCompressionID                                      		-- [mapJobFileCompressionID]
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END
	
/************************************************************
		mapFileLoadLocation
************************************************************/

INSERT INTO mapFileLoadLocations
SELECT @intEmployersID, @intJobsID, 'C:\Interface\Out\' + @varEmp + '\ANSI_834\Data\', --FileDirectory,
			'C:\Interface\Out\' + @varEmp + '\ANSI_834\Data\Archive\', --FileArchiveDirectory
			 'PLANEBAFF.TXT',
			 NULL, NULL, 7, @intFTPID 

			 

--Add the Default Loops for the specified Job
EXEC	sp_834_AddJobLoops	@intEmployersID,
							@intJobsID,
							1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 13

		GOTO ERRORHANDLER
	END


--Add the Default Segments for the specified Job							
EXEC	sp_834_AddJobSegments 	@intEmployersID,
								@intJobsID,
								1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 14

		GOTO ERRORHANDLER
	END


/********************************
		Add the Job DM Table Info
*********************************/
INSERT 	INTO mapJobsDMTable

SELECT	@intJobsID, 
		mapDMTableID, 
		ProcessOrder, 
		ProcessGroupID
FROM	mapDMGroupTable
WHERE	mapDMGroupID = 1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 15

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Inserting data to the mapJobs Table!'
			WHEN 2 THEN 'Error There was a Problem Inserting data to the mapJobsPrefs Table!'
			WHEN 3 THEN 'Error There was a Problem Inserting data to the mapJobsFileFormats Table!'
			WHEN 4 THEN 'Error There was a Problem Inserting data to the mapJobsFTP Table!'
			WHEN 5 THEN 'Error There was a Problem Inserting data to the mapBusinessRules Table!'
			WHEN 6 THEN 'Error There was a Problem Inserting data to the mapJobRegistry Table!'
			WHEN 7 THEN 'Error There was a Problem Inserting data to the mapProcessOrder Table!'
			WHEN 8 THEN 'Error There was a Problem Inserting data to the mapErrorReport Table!'
			WHEN 9 THEN 'Error There was a Problem Inserting data to the mapFileCreator Table!'
			WHEN 10 THEN 'Error There was a Problem Inserting data to the mapJobFileCompression Table!'
			WHEN 11 THEN 'Error There was a Problem Inserting data to the mapJobFileCompressionFileCreator Table!'
			WHEN 12 THEN 'Error There was a Problem Inserting data to the mapJobFileCompressionErrorReport Table!'
			WHEN 13 THEN 'Error There was a Problem with the sp_834_AddJobLoops sp!'
			WHEN 14 THEN 'Error There was a Problem with the sp_834_AddJobSegments sp!'
			WHEN 15 THEN 'Error There was a Problem Inserting data to the mapJobsDMTable Table!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

--EXEC DBA.StageToDBO
