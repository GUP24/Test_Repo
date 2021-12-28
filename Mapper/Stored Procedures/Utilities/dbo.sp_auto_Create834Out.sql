CREATE PROCEDURE stage.sp_auto_Create834Out
								(
								@intEmployersID as int
								)


AS


/******************************************************************
Purpose :	This Proc will create a template for an 834

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varEmp				varchar(255)
DECLARE	@intJobsID			int
DECLARE	@intCurrentServer	int
DECLARE	@varTemp			varchar(50)
DECLARE	@intFTPID			int

SELECT	TOP 1 @intCurrentServer = mapServerAddressesID
FROM	mapServerAddresses
WHERE	CurrentDatabase = 1

SELECT	@varEmp = EmployerName
FROM	mapEmployers
WHERE	mapEmployersID = @intEmployersID

SELECT 	@intJobsID = MAX(mapJobsID) + 1
FROM	mapJobs

/************************
--Create the Job
************************/
INSERT INTO mapJobs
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
	@varEmp + ' ANSI 834',
	'OUT',
	99,
	@intCurrentServer,
	1,
	1)
		

/******************		
--Job Prefs
******************/
INSERT INTO mapJobsPrefs
	(mapJobsID,
	mapConfigID,
	TestMode,
	NextYearMode,
	OutboundChangesOnly,
	AuditMode)
VALUES
	(@intJobsID,
	4,
	0,
	0,
	0,
	0)


/*************************
--Jobs File Formats
*************************/
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 400)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 401)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 402)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 403)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 404)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 405)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 406)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 407)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 408)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 409)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 410)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 411)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 412)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 413)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 414)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 415)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 416)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 417)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 418)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 419)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 420)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 421)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 422)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 423)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 424)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 425)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 426)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 427)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 428)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 429)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 430)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 431)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 432)
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 433)


/***************************
File Creator
***************************/
SET	@intFTPID = NULL

INSERT INTO mapFileCreator
	(mapEmployersID,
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
	EOLDelimTypesID)
VALUES
	(@intEmployersID,
	@intJobsID,
	'D:\Interface\Out\' + @varEmp + '\ANSI_834\Data\',
	@varEmp + '_ANSI_834_',
	'.txt',
	4,
	1,
	1,
	1,
	@intFTPID,
	6,
	12,
	8)
	
/**************************
Error Report
**************************/
INSERT INTO mapErrorReport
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
	'D:\Interface\Out\' + @varEmp + '\ANSI_834\Error\', --FileDirectory,
	@varEmp + '_ANSI_834_',		--FileNamePrefix,
	NULL,				--FileName,
	'_err.html',		--FileNameSuffix,
	1, 					--EncryptFile,
	NULL				--mapJobsFTPID
	)	


--Create the BRule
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
	@varEmp + ' ANSI 834',
	2,
	'EXEC sp_Interface_834_Standard_50 @intEmployersID, @intJobsID',
	0,
	1)
	
--Process Order
INSERT INTO mapProcessOrder
	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
	VALUES
	(@intEmployersID, @intJobsID, 1, 2, 1, CAST(@varTemp as int), 'Extract the Data', 1, 1)

INSERT INTO mapProcessOrder
	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
	VALUES
	(@intEmployersID, @intJobsID, 2, 4, 0, NULL, 'Create the file', 1, 1)

/*	
IF @intLou = 1
	BEGIN
	INSERT INTO mapProcessOrder
		(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
		VALUES
		(@intEmployersID, @intJobsID, 3, 17, 0, NULL, 'FTP The File', 1, 1)
	END
*/

/** Job Registry **/
INSERT INTO mapJobsRegistry
	(mapEmployersID, mapJobsID, KeyValue, [Value])
	VALUES
	(@intEmployersID, @intJobsID, 'ConsolidatePlusMonth', 0)
INSERT INTO mapJobsRegistry
	(mapEmployersID, mapJobsID, KeyValue, [Value])
	VALUES
	(@intEmployersID, @intJobsID, 'StaticFileName', 112)
INSERT INTO mapJobsRegistry
	(mapEmployersID, mapJobsID, KeyValue, [Value])
	VALUES
	(@intEmployersID, @intJobsID, 'StaticErrorFileName', 112)
INSERT INTO mapJobsRegistry
	(mapEmployersID, mapJobsID, KeyValue, [Value])
	VALUES
	(@intEmployersID, @intJobsID, 'sp_DataOut', 'sp_DataOut_xxxxxxxxxxx')
INSERT INTO mapJobsRegistry
	(mapEmployersID, mapJobsID, KeyValue, [Value])
	VALUES
	(@intEmployersID, @intJobsID, 'RemoveDashesFromOF', '1')
INSERT INTO mapJobsRegistry
	(mapEmployersID, mapJobsID, KeyValue, [Value])
	VALUES
	(@intEmployersID, @intJobsID, 'RemoveDashesFromNM109', '1')
INSERT INTO mapJobsRegistry
	(mapEmployersID, mapJobsID, KeyValue, [Value])
	VALUES
	(@intEmployersID, @intJobsID, 'OE_Flag', '0')


--Add the Default Loops for the specified Job
EXEC	sp_834_AddJobLoops	@intEmployersID,
							@intJobsID,
							1

--Add the Default Segments for the specified Job							
EXEC	sp_834_AddJobSegments 	@intEmployersID,
								@intJobsID,
								1


/********************************
	Add the Job DM Table Info
*********************************/
INSERT INTO mapJobsDMTable
SELECT	@intJobsID, 
		mapDMTableID, 
		ProcessOrder, 
		ProcessGroupID
FROM	mapDMGroupTable
WHERE	mapDMGroupID = 1

/*
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 1  ,1  ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 2  ,2  ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 3  ,3  ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 4  ,4  ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 5  ,5  ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 6  ,6  ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 7  ,7  ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 8  ,8  ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 9  ,9  ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 10 ,10 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 11 ,11 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 12 ,12 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 13 ,13 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 14 ,14 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 15 ,15 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 16 ,16 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 17 ,17 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 18 ,18 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 19 ,19 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 20 ,20 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 21 ,21 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 22 ,22 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 23 ,23 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 24 ,24 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 25 ,25 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 26 ,26 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 27 ,27 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 28 ,28 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 29 ,29 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 30 ,30 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 35 ,35 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 36 ,36 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 37 ,37 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 38 ,38 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 39 ,39 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 40 ,40 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 41 ,41 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 42 ,42 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 43 ,43 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 44 ,44 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 45 ,45 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 46 ,46 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 47 ,47 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 48 ,48 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 50 ,50 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 52 ,52 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 54 ,54 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 56 ,56 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 57 ,57 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 58 ,58 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 59 ,59 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 60 ,60 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 61 ,61 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 62 ,62 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 63 ,63 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 64 ,64 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 65 ,65 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 66 ,66 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 67 ,67 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 68 ,68 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 69 ,69 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 70 ,70 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 71 ,71 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 72 ,72 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 73 ,73 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 74 ,74 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 75 ,75 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 76 ,76 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 77 ,77 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 78 ,78 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 79 ,79 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 80 ,80 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 81 ,81 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 82 ,82 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 83 ,83 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 84 ,84 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 85 ,85 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 86 ,86 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 87 ,87 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 88 ,88 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 89 ,89 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 90 ,90 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 91 ,91 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 92 ,92 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 93 ,93 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 94 ,94 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 95 ,95 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 96 ,96 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 97 ,97 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 98 ,98 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 99 ,99 ,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 100,100,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 105,105,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 106,106,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 107,107,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 108,108,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 109,109,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 110,110,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 111,111,1)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 112,112,1)

INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 31 ,31 ,99)
INSERT INTO mapJobsDMTable (mapJobsID,mapDMTableID,ProcessOrder,ProcessGroupID) VALUES (@intJobsID, 33 ,33 ,99)
*/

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
