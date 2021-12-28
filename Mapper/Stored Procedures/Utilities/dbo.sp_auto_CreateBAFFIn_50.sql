CREATE PROCEDURE stage.sp_auto_CreateBAFFIn_50
								(
								@intEmployersID 	AS int,
								@intCensusLoadOnly	AS int = 0,
								@intNextYearSalary	AS int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will create a BAFF Census Load and a Demographic Load jobs

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			12/06/2002

History:	

Notes:		

Sample:

exec 	sp_auto_CreateBAFFIn_50	49, 0, 0
*******************************************************************/

DECLARE	@intError			int
DECLARE	@intJobsID			int
DECLARE	@intCurrentServer	int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE	@varEmp				varchar(255)
DECLARE	@varTemp			varchar(50)
DECLARE	@varTempLoadRpt		varchar(50)		-- Load Report
DECLARE	@varTempDCR			varchar(50)		-- Data Change Report
DECLARE	@varTempMoveCYtoNY	varchar(50)		-- Move current year salary to next year salaries

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intCensusLoadOnly	int

	SET	@intEmployersID			= 49
	SET @intCensusLoadOnly		= 0
*/

-- Census Load Job
SELECT	TOP 1 @intCurrentServer = mapServerAddressesID
FROM	mapServerAddresses
WHERE	CurrentDatabase = 1

SELECT	@varEmp = REPLACE(EmployerName, ' ', '_')
FROM	mapEmployers
WHERE	mapEmployersID = @intEmployersID

SELECT 	@intJobsID = MAX(mapJobsID) + 1
FROM	mapJobs

--Create the Job
-- Census Load Job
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
		@intEmployersID,
		LEFT(@varEmp + ' Census Load 5.0', 50),
		'IN',
		@intCurrentServer,
		98,
		1,
		1
		)
		
		
--Job Prefs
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


--Jobs File Formats
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 29)	-- Header
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 40)	-- Employee
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 436)	-- Employee Additional Information
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 41)	-- Salary Illustration

IF @intNextYearSalary = 1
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

--Load report
INSERT 	INTO mapFileCreator
		(
		mapEmployersID,
		mapJobsID,
		mapFileFormatsID,
		ProcessOrder,
		FileDirectory,
		FileNamePrefix,
		FileNameSuffix,
		mapFileTypesID,
		ArchiveFile,
		EncryptFile,
		mapJobsEncryptionTypeID,
		mapDelimTypesID,
		mapFileCreatorStandardID
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		38,
		1,
		'D:\Interface\In\' + @varEmp + '\Census\Data\',
		@varEmp + '_LoadReport',
		'.txt',
		4,
		1,
		1,
		1,
		2,
		Null
		)

--Create Error Report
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
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@varEmp,                                                   		-- [ClientName]
				@varEmp + ' Census Load',                                       -- [InterfaceName]
				'D:\Interface\In\' + @varEmp + '\Census\Error\',              	-- [FileDirectory]
				@varEmp + '_M01_',                                              -- [FileNamePrefix]
				'ccyymmdd',                                                     -- [FileName]
				'_err.html',                                               		-- [FileNameSuffix]
				1,                                                  			-- [EncryptFile]
				Null                                                  			-- [mapJobsFTPID]
		)

--Create the BusinessRule
SET	@varTemp = '999' + CAST(@intJobsID as varchar)
INSERT INTO mapBusinessRules
		(mapBusinessRulesID,
		mapEmployersID,
		mapJobsID,
		RuleName,
		mapSysProcessTypesID,
		SQLorSP,
		SystemRule,
		[Active])
VALUES
		(CAST(@varTemp as int),
		@intEmployersID,
		@intJobsID,
		@varEmp + ' Census Load',
		2,
		'EXEC sp_Interface_BAFF_Census_Load @intEmployersID, @intJobsID',
		0,
		1)
	
--Process Order
--Load data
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
		1, 
		20, 
		0, 
		Null, 
		'Load data from file into BAFFIn tables', 
		1, 
		1
		)

--Update OrgField info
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
		2, 
		21, 
		0, 
		Null, 
		'Update/Insert eeCampus OrgField information 4.5', 
		1, 
		1
		)

--Edit checks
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
		3, 
		2, 
		1, 
		CAST(@varTemp AS int), 
		'Edit checks, conversion, and move data from BAFFIn tables to Mapper tables', 
		1, 
		1
		)

--Synch data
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
		4, 
		26, 
		0, 
		Null, 
		'Synchronize data from Mapper tables to Campus via Update/Insert 5.0', 
		1, 
		1
		)

--Error report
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
		5, 
		6, 
		0, 
		Null, 
		'Create External Error Report', 
		1, 
		1
		)

--Load report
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
		6, 
		13, 
		0, 
		Null, 
		'Create Load Report', 
		1, 
		1
		)


--FileLoadLocation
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
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				'D:\Interface\In\' + @varEmp + '\Census\Data',                  -- [FileDirectory]
				'D:\Interface\In\' + @varEmp + '\Census\Data\Archive',          -- [FileArchiveDirectory]
				@varEmp + '_M01_Data.txt',                                      -- [FileName]
				0,                                         						-- [ProcessAllFilesInDir]
				Null,                                             				-- [mapFileFormatsID]
				1,                                               				-- [mapFileTypesID]
				Null                                                 			-- [mapJobsFTPID]
		)


IF @intCensusLoadOnly = 0
	BEGIN
		SELECT 	@intJobsID = MAX(mapJobsID) + 1
		FROM	mapJobs

		--Create the Job
		-- Demographic Changes Load Job
		INSERT 	INTO mapJobs
				(mapJobsID,
				mapEmployersID,
				JobName,
				Direction,
				SourceServerAddressID,
				DestServerAddressID,
				ActiveJob,
				mapBAFFStandardID)
		VALUES
				(@intJobsID,
				@intEmployersID,
				LEFT(@varEmp + ' Demo. Load 5.0', 50),
				'IN',
				@intCurrentServer,
				98,
				1,
				1)


		--Job Prefs
		INSERT 	INTO mapJobsPrefs
				(mapJobsID,
				mapConfigID,
				TestMode,
				NextYearMode,
				OutboundChangesOnly)
		VALUES
				(@intJobsID,
				5,
				0,
				0,
				0)


		--Jobs File Formats
		INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 29)	-- Header
		INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 40)	-- Employee
		INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 436)	-- Employee Additional Information
		INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 41)	-- Salary Illustration

		IF @intNextYearSalary = 1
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


		--Data change report
		INSERT 	INTO mapFileCreator
				(
				mapEmployersID,
				mapJobsID,
				mapFileFormatsID,
				ProcessOrder,
				FileDirectory,
				FileNamePrefix,
				FileNameSuffix,
				mapFileTypesID,
				ArchiveFile,
				EncryptFile,
				mapJobsEncryptionTypeID,
				mapDelimTypesID,
				PrintHeader,
				mapFileCreatorStandardID
				)
		VALUES
				(
				@intEmployersID,
				@intJobsID,
				38,
				1,
				'D:\Interface\In\' + @varEmp + '\Demo\Data\',
				@varEmp + '_DataChangeReport',
				'.xls',
				4,
				1,
				1,
				1,
				2,
				1,
				Null
				)

		--Create Error Report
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
						-- [mapErrorReportID],                                             -- [mapErrorReportID]
						@intEmployersID,                                               	-- [mapEmployersID]
						@intJobsID,                                                    	-- [mapJobsID]
						@varEmp,                                                   		-- [ClientName]
						@varEmp + ' Demo. Load',                                       	-- [InterfaceName]
						'D:\Interface\In\' + @varEmp + '\Demo\Error\',              	-- [FileDirectory]
						@varEmp + '_P01_',                                              -- [FileNamePrefix]
						'ccyymmdd',                                                     -- [FileName]
						'_err.html',                                               		-- [FileNameSuffix]
						1,                                                  			-- [EncryptFile]
						Null                                                  			-- [mapJobsFTPID]
				)

		--Create the BusinessRule
		SET	@varTemp = '999' + CAST(@intJobsID as varchar)
		INSERT INTO mapBusinessRules
				(mapBusinessRulesID,
				mapEmployersID,
				mapJobsID,
				RuleName,
				mapSysProcessTypesID,
				SQLorSP,
				SystemRule,
				[Active])
		VALUES
				(CAST(@varTemp as int),
				@intEmployersID,
				@intJobsID,
				@varEmp + ' Demo. Load',
				2,
				'EXEC sp_Interface_BAFF_Demo_Load @intEmployersID, @intJobsID',
				0,
				1)

		--Create the BusinessRule for Data Change Report 
		SET	@varTempDCR = '888' + CAST(@intJobsID as varchar)
		INSERT INTO mapBusinessRules
				(mapBusinessRulesID,
				mapEmployersID,
				mapJobsID,
				RuleName,
				mapSysProcessTypesID,
				SQLorSP,
				SystemRule,
				[Active])
		VALUES
				(CAST(@varTempDCR as int),
				@intEmployersID,
				@intJobsID,
				@varEmp + ' DCR',
				2,
				'EXEC sp_Report_Demographic_Changes_Report @intEmployersID, @intJobsID',
				0,
				1)

		--Create the BusinessRule for moving current year salaries to next year
		SET	@varTempMoveCYtoNY = '777' + CAST(@intJobsID as varchar)
		INSERT INTO mapBusinessRules
				(mapBusinessRulesID,
				mapEmployersID,
				mapJobsID,
				RuleName,
				mapSysProcessTypesID,
				SQLorSP,
				SystemRule,
				[Active])
		VALUES
				(CAST(@varTempMoveCYtoNY as int),
				@intEmployersID,
				@intJobsID,
				@varEmp + ' Move Sal',
				2,
				'EXEC sp_br_Advanced_Move_CYSalary_to_NYSalary @intEmployersID, @intJobsID, 1, 1, 2, 3, 4, 5, 6, 7, 0, 0, 0, 0, 0, 0, 0',
				0,
				1)

		--Process Order
		--Load data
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
				1, 
				20, 
				0, 
				Null, 
				'Load data from file into BAFFIn tables', 
				1, 
				1
				)

		--Update OrgField info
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
				2, 
				21, 
				0, 
				Null, 
				'Update/Insert eeCampus OrgField information 4.5', 
				1, 
				1
				)

		--Edit checks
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
				3, 
				2, 
				1, 
				CAST(@varTemp AS int), 
				'Edit checks, conversion, and move data from BAFFIn tables to Mapper tables', 
				1, 
				1
				)

		--Synch data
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
				4, 
				26, 
				0, 
				Null, 
				'Synchronize data from Mapper tables to Campus via Update/Insert 50', 
				1, 
				1
				)

		--Create error report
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
				5, 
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
				@intEmployersID, 
				@intJobsID, 
				6, 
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
				@intEmployersID, 
				@intJobsID, 
				7, 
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
				@intEmployersID, 
				@intJobsID, 
				8, 
				2, 
				0, 
				CAST(@varTempMoveCYtoNY as int), 
				'Move CY salaries to NY', 
				1, 
				1
				)


		--FileLoadLocation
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
						@intEmployersID,                                               	-- [mapEmployersID]
						@intJobsID,                                                    	-- [mapJobsID]
						'D:\Interface\In\' + @varEmp + '\Demo\Data',                     -- [FileDirectory]
						'D:\Interface\In\' + @varEmp + '\Demo\Data\Archive',             -- [FileArchiveDirectory]
						@varEmp + '_P01_Data.txt',                                      -- [FileName]
						0,                                         						-- [ProcessAllFilesInDir]
						Null,                                             				-- [mapFileFormatsID]
						1,                                               				-- [mapFileTypesID]
						Null                                                 			-- [mapJobsFTPID]
				)
	END
	
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
