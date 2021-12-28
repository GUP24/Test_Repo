CREATE PROCEDURE stage.sp_auto_Create_BAFF_In_50_Demographic
					(
						@intEmpID 	AS int
					)

AS

/******************************************************************
Purpose :	This Proc will create a BAFF Demographic Load

Inputs  :   EmployersID
		
Returns :   None

Authors	:	Thuy Bui			09/14/2004

History:	Thuy Bui			09/14/2004	Created

Notes:		

Sample:

exec 	sp_auto_Create_BAFF_In_50_Demographic	49
*******************************************************************/

DECLARE	@intError			int
DECLARE	@intJobsID			int
DECLARE	@intCurrentServer	int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE	@varEmp				varchar(255)
DECLARE	@varTemp			varchar(50)
DECLARE	@varTempDCR			varchar(50)		-- Data Change Report
DECLARE	@varTempMoveCYtoNY	varchar(50)		-- Move current year salary to next year salaries

DECLARE	@iFTPIDIn			int
DECLARE	@iFTPIDOut			int

DECLARE	@iErrorReportID		int
DECLARE	@iFileCreatorID		int
DECLARE	@iFileCompressionID	int

/*
	DECLARE	@intEmpID		int

	SET	@intEmpID			= xxx
*/

-- Census Load Job
SELECT	TOP 1 @intCurrentServer = mapServerAddressesID
FROM	mapServerAddresses
WHERE	CurrentDatabase = 1


SELECT	@varEmp = REPLACE(EmployerName, ' ', '_')
FROM	mapEmployers
WHERE	mapEmployersID = @intEmpID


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
		mapBAFFStandardID
		)
VALUES
		(
		@intJobsID,
		@intEmpID,
		LEFT(@varEmp + ' Demo. Load 5.0', 50),
		'IN',
		@intCurrentServer,
		98,
		1,
		1
		)
		
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapJobsPrefs
*******************************************************************/
INSERT 	INTO mapJobsPrefs
		(
		mapJobsID,
		mapConfigID,
		TestMode,
		NextYearMode,
		OutboundChangesOnly
		)
VALUES
		(
		@intJobsID,
		5,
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
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 29)	-- Header
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 40)	-- Employee
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 436)	-- Employee Additional Information
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 41)	-- Salary Illustration
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 439)	-- Next Year Salary
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 440)	-- Employee Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 441)	-- Employee Pending Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 437)	-- COB Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 438)	-- COB Coverage Assignment
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 442)	-- Dependent
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 443)	-- Dependent Additional Information
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 444)	-- Dependent Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 35)	-- Beneficiary Coverage Percents
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 36)	-- Org Fields
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 445)	-- Trailer	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/************************************************************
		mapJobsFTP
************************************************************/
-- In
SELECT 	@iFTPIDIn = MAX(mapJobsFTPID) + 1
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
		@iFTPIDIn,                                                 		-- [mapJobsFTPID]
		@intJobsID,                                                    	-- [mapJobsID]
		'ftp.unum.com',                                                 -- [URL]
		'Unum FTP Server',                                              -- [Description]
		'mapper',                                                     	-- [UserID]
		'mapp3r1',                                                   	-- [Password]
		'/mappertest/in',                                               -- [Path]
		'FileName.TXT.PGP',                                             -- [GetFileName]
		1                                                  				-- [DeleteFile]
		)


-- Out
SELECT 	@iFTPIDOut = MAX(mapJobsFTPID) + 1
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
		@iFTPIDOut,                                                 	-- [mapJobsFTPID]
		@intJobsID,                                                    	-- [mapJobsID]
		'ftp.unum.com',                                                 -- [URL]
		'Unum FTP Server',                                              -- [Description]
		'mapper',                                                     	-- [UserID]
		'mapp3r1',                                                   	-- [Password]
		'/mappertest/out',                                              -- [Path]
		NULL,                                                			-- [GetFileName]
		1                                                  				-- [DeleteFile]
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapBusinessRules
*******************************************************************/
SET	@varTemp = '999' + CAST(@intJobsID as varchar)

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
		@intEmpID,
		@intJobsID,
		@varEmp + ' Demo. Load',
		2,
		'EXEC sp_Interface_BAFF_Demo_Load @intEmployersID, @intJobsID',
		0,
		1
		)
	

--Create the BusinessRule for Data Change Report 
SET	@varTempDCR = '888' + CAST(@intJobsID as varchar)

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
		CAST(@varTempDCR as int),
		@intEmpID,
		@intJobsID,
		@varEmp + ' DCR',
		2,
		'EXEC sp_Report_Demographic_Changes_Report @intEmployersID, @intJobsID',
		0,
		1
		)
		

--Create the BusinessRule for moving current year salaries to next year
SET	@varTempMoveCYtoNY = '777' + CAST(@intJobsID as varchar)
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
		CAST(@varTempMoveCYtoNY as int),
		@intEmpID,
		@intJobsID,
		@varEmp + ' Move Sal',
		2,
		'EXEC sp_br_Advanced_Move_CYSalary_to_NYSalary @intEmployersID, @intJobsID, 1, 1, 2, 3, 4, 5, 6, 7, 0, 0, 0, 0, 0, 0, 0',
		0,
		1
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapProcessOrder
*******************************************************************/
-- Download File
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
		@intEmpID, 
		@intJobsID, 
		1, 
		19, 
		0, 
		Null, 
		'Download File', 
		1, 
		0
		)

-- Load data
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
		@intEmpID, 
		@intJobsID, 
		2, 
		20, 
		0, 
		Null, 
		'Load data from file into BAFFIn tables', 
		1, 
		1
		)

-- Update OrgField info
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
		@intEmpID, 
		@intJobsID, 
		3, 
		21, 
		0, 
		Null, 
		'Update/Insert eeCampus OrgField information 4.5', 
		1, 
		1
		)

-- Edit checks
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
		@intEmpID, 
		@intJobsID, 
		4, 
		2, 
		1, 
		CAST(@varTemp AS int), 
		'Edit checks, conversion, and move data from BAFFIn tables to Mapper tables', 
		1, 
		1
		)

-- Synch data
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
		@intEmpID, 
		@intJobsID, 
		5, 
		26, 
		0, 
		Null, 
		'Synchronize data from Mapper tables to Campus via Update/Insert 5.0', 
		1, 
		1
		)

-- Error report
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
		@intEmpID, 
		@intJobsID, 
		6, 
		6, 
		0, 
		Null, 
		'Create External Error Report', 
		1, 
		1
		)


--Execute data change report stored procedure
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
		@intEmpID, 
		@intJobsID, 
		7, 
		2, 
		0, 
		CAST(@varTempDCR as int), 
		'Execute Data Change Report stored procedure', 
		1, 
		1
		)

--Create data change report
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
		@intEmpID, 
		@intJobsID, 
		8, 
		4, 
		0, 
		Null, 
		'Create Data Change Report', 
		1, 
		1
		)

--Move CY salaries to NY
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
		@intEmpID, 
		@intJobsID, 
		9, 
		2, 
		0, 
		CAST(@varTempMoveCYtoNY as int), 
		'Move CY salaries to NY', 
		1, 
		1
		)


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
		@intEmpID, 
		@intJobsID, 
		10, 
		17, 
		0, 
		Null, 
		'FTP File', 
		1, 
		0
		)

-- Delete File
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
		@intEmpID, 
		@intJobsID, 
		11, 
		24, 
		0, 
		Null, 
		'Delete File', 
		1, 
		1
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapFileLoadLocations
*******************************************************************/
INSERT	INTO mapFileLoadLocations(
		-- [mapFileLoadLocationsID],
		[mapEmployersID],
		[mapJobsID],
		[FileDirectory],
		[FileArchiveDirectory],
		[FileName],
		[ProcessAllFilesInDir],
		[mapFileFormatsID],
		[mapFileTypesID],
		[mapJobsFTPID]
		)
		(
		SELECT
				-- [mapFileLoadLocationsID],                                       -- [mapFileLoadLocationsID]
				@intEmpID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				'D:\Interface\In\' + @varEmp + '\Demo\Data',                  -- [FileDirectory]
				'D:\Interface\In\' + @varEmp + '\Demo\Data\Archive',          -- [FileArchiveDirectory]
				@varEmp + '_M01_Data.txt',                                      -- [FileName]
				0,                                         						-- [ProcessAllFilesInDir]
				Null,                                             				-- [mapFileFormatsID]
				1,                                               				-- [mapFileTypesID]
				@iFTPIDIn                                                 			-- [mapJobsFTPID]
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/******************************************************************
		mapErrorReport
*******************************************************************/
INSERT	INTO mapErrorReport(
		--[mapErrorReportID],
		[mapEmployersID],
		[mapJobsID],
		[ClientName],
		[InterfaceName],
		[FileDirectory],
		[FileNamePrefix],
		[FileName],
		[FileNameSuffix],
		[EncryptFile],
		[mapJobsFTPID]
		)
		(
		SELECT
				-- [mapErrorReportID],                                          -- [mapErrorReportID]
				@intEmpID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@varEmp,                                                   		-- [ClientName]
				@varEmp + ' Demo Load',                                       -- [InterfaceName]
				'D:\Interface\In\' + @varEmp + '\Demo\Error\',              	-- [FileDirectory]
				@varEmp + '_M01_',                                              -- [FileNamePrefix]
				'ccyymmdd',                                                     -- [FileName]
				'_err.html',                                               		-- [FileNameSuffix]
				1,                                                  			-- [EncryptFile]
				@iFTPIDOut                                                  			-- [mapJobsFTPID]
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
		mapFileCreator
*******************************************************************/
INSERT 	INTO mapFileCreator
		(
		-- [mapFileCreatorID],
		[mapEmployersID],
		[mapJobsID],
		[mapFileFormatsID],
		[ProcessOrder],
		[FileDirectory],
		[FileNamePrefix],
		[FileName],
		[FileNameSuffix],
		[SQLStatement],
		[UseSQL],
		[ParentFileFormatsID],
		[ChapterNames],
		[mapFileTypesID],
		[ArchiveFile],
		[EncryptFile],
		[mapJobsEncryptionTypeID],
		[mapJobsFTPID],
		[mapDelimTypesID],
		[PrintHeader],
		[mapFileCreatorStandardID],
		[EOLDelimTypesID]
		)
VALUES
		(
		-- P.[mapFileCreatorID],                                             	-- [mapFileCreatorID]
		@intEmpID,                                               				-- [mapEmployersID]
		@intJobsID,                                                    			-- [mapJobsID]
		38,                                             						-- [mapFileFormatsID]
		1,                                                 						-- [ProcessOrder]
		'D:\Interface\In\' + @varEmp + '\Demo\Data\',                         -- [FileDirectory]
		@varEmp + '_DataChangeReport',                                               	-- [FileNamePrefix]
		NULL,                                                     				-- [FileName]
		'.xls',                                               					-- [FileNameSuffix]
		NULL,                                                 					-- [SQLStatement]
		0,                                                       				-- [UseSQL]
		NULL,                                          							-- [ParentFileFormatsID]
		NULL,                                                 					-- [ChapterNames]
		4,                                               						-- [mapFileTypesID]
		1,                                                  					-- [ArchiveFile]
		1,                                                  					-- [EncryptFile]
		1,                                      								-- [mapJobsEncryptionTypeID]
		@iFTPIDOut,                             			                    -- [mapJobsFTPID]
		2,                                      						        -- [mapDelimTypesID]
		1,                                   				               		-- [PrintHeader]
		NULL,                                   							  	-- [mapFileCreatorStandardID]
		NULL                                              						-- [EOLDelimTypesID]
		)


SELECT	@iFileCreatorID = [mapFileCreatorID]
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


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Inserting data to the mapJobs Table!'
			WHEN 2 THEN 'Error There was a Problem Inserting data to the mapJobsPrefs Table!'
			WHEN 3 THEN 'Error There was a Problem Inserting data to the mapJobsFileFormats Table!'
			WHEN 4 THEN 'Error There was a Problem Inserting data to the mapJobsFTP Table!'
			WHEN 5 THEN 'Error There was a Problem Inserting data to the mapBusinessRules Table!'
			WHEN 6 THEN 'Error There was a Problem Inserting data to the mapProcessOrder Table!'
			WHEN 7 THEN 'Error There was a Problem Inserting data to the mapFileLoadLocations Table!'
			WHEN 8 THEN 'Error There was a Problem Inserting data to the mapErrorReport Table!'
			WHEN 9 THEN 'Error There was a Problem Inserting data to the mapFileCreator Table!'
			WHEN 10 THEN 'Error There was a Problem Inserting data to the mapJobFileCompression Table!'
			WHEN 11 THEN 'Error There was a Problem Inserting data to the mapJobFileCompressionFileCreator Table!'
			WHEN 12 THEN 'Error There was a Problem Inserting data to the mapJobFileCompressionErrorReport Table!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
