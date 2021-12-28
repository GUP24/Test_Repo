   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_auto_CreateBAFFOut_55]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_auto_CreateBAFFOut_55]
GO



CREATE PROCEDURE [dbo].[sp_auto_CreateBAFFOut_55]
	(
		@intEmployersID as int
	)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			04/08/2003

History:	Thuy Bui			09/20/2004		Clean up, standardize, and added code for mapFileCompression,
												mapFileCompressionFileCreator
												
			Thuy Bui			06/14/2005		5.5
			
			Richard W Collins	08/19/2005		Corrected FileCreator to use FileCreatorStandardID = 15 (BAFF 5.5, Seq.) instead of 11 (BAFF 5.0, seq)
			
			Richard W Collins	01/25/2007		DP.NET Conversion

Notes:		

Sample:

exec 	sp_auto_CreateBAFFOut_55	xx, 0
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@varEmp				varchar(255)
DECLARE	@intJobsID			int
DECLARE	@intCurrentServer	int
DECLARE	@varTemp			varchar(50)
DECLARE	@intLouFTPID		int
DECLARE	@intFTPID			int

DECLARE	@iErrorReportID		int
DECLARE	@iFileCreatorID		int
DECLARE	@iFileCompressionID	int


SELECT	TOP 1 
		@intCurrentServer = [mapServerAddressesID]
FROM	mapServerAddresses
WHERE	[CurrentDatabase] = 1


SELECT	@varEmp = REPLACE(EmployerName, ' ', '_')
FROM	mapEmployers
WHERE	[mapEmployersID] = @intEmployersID


SELECT 	@intJobsID = MAX([mapJobsID]) + 1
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
		mapJobsTypeID
		)
VALUES
		(
		@intJobsID,
		@intEmployersID,
		LEFT(@varEmp + ' BAFF 5.5.0', 50),
		'OUT',
		98,
		@intCurrentServer,
		1,
		1,
		155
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
		0,
		1,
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
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 330)	-- Header
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 351)	-- Employee
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 447)	-- Employee Additional Information
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 352)	-- Salary Illustration
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 448)	-- COB Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 450)	-- Next Year Salary
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 449)	-- COB Coverage Assignment
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 574)	-- Employee Coverage 5.5
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 575)	-- Employee Termination Coverage 5.5
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 576)	-- Employee Pending Coverage 5.5
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 454)	-- Dependents
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 455)	-- Dependent Additional Information
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 456)	-- Dependent Coverage 5.0
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 457)	-- Dependent Termination Coverage 5.0
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 529)	-- Beneficiary Coverage Percents
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 342)	-- Org Field
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 343)	-- Trailer


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/************************************************************
		mapJobsFTP
************************************************************/
SELECT 	@intFTPID = MAX([mapJobsFTPID]) + 1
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
		SELECT 
				@intFTPID,                                                 		-- [mapJobsFTPID]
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
/*
SET	@varTemp = '999' + CAST(@intJobsID as varchar)

INSERT 	INTO mapBusinessRules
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
		@varEmp + ' BAFF 5.5',
		2,
		'EXEC sp_Interface_BAFF_Standard_55 @intEmployersID, @intJobsID',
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
		mapProcessOrder
*******************************************************************/
-- DP.NET
INSERT INTO mapProcessOrder
	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
VALUES
	(@intEmployersID, @intJobsID, 1, 36, 1, CAST(@varTemp as int), 'DataProcessor.NET', 1, 1)


-- Create the file
INSERT INTO mapProcessOrder
	(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
VALUES
	(@intEmployersID, @intJobsID, 2, 4, 0, NULL, 'Create the file', 1, 1)
	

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
		3, 
		39, 
		0, 
		Null, 
		'BA FTP .NET - Upload', 
		0, 
		0
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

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
		mapFileTypesID,				-- 1=Position delim, 2=Comma delim, 3=Access, 4=Custom Delim, 5=CSV
		ArchiveFile,
		EncryptFile,
		mapJobsEncryptionTypeID,
		mapJobsFTPID,
		mapDelimTypesID,			-- 1=Comma, 2=Tab, 3=CRLF, 4=Pipe, 5=Null, 6=Asterisk, 7=Hat, 8=Tilde
		mapFileCreatorStandardID	-- 1=4.5 Hir, 2=4.5 Seq, 3=4.5.1 Hir, 4=4.5.1 Seq, 6=1.1 Hir, 7=1.1 Seq, 
									-- 8=4.0 Hir, 9=4.0 Seq, 10=5.0 Hir, 11=5.0 Seq
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		'D:\Interface\Out\' + @varEmp + '\BAFF\Data\',
		@varEmp + '_BAFF_55_',
		'.txt',
		4,
		1,
		1,
		1,
		@intFTPID,
		4,
		15
		)


SELECT	@iFileCreatorID = [mapFileCreatorID]
FROM	mapFileCreator
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/************************************************************
		mapJobFileCompression
************************************************************/
SELECT 	@iFileCompressionID = MAX([mapJobFileCompressionID]) + 1
FROM	mapJobFileCompression                              						-- [mapJobFileCompressionID]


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
			WHEN 6 THEN 'Error There was a Problem Inserting data to the mapProcessOrder Table!'
			WHEN 7 THEN 'Error There was a Problem Inserting data to the mapFileCreator Table!'
			WHEN 10 THEN 'Error There was a Problem Inserting data to the mapJobFileCompression Table!'
			WHEN 11 THEN 'Error There was a Problem Inserting data to the mapJobFileCompressionFileCreator Table!'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

