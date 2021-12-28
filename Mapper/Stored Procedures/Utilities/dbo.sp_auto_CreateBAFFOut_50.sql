CREATE PROCEDURE stage.sp_auto_CreateBAFFOut_50
								(
								@intEmployersID as int,
								@intLou int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			04/08/2003

History:	

Notes:		

Sample:

exec 	sp_auto_CreateBAFFOut_50	24, 0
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

SELECT	@varEmp = REPLACE(EmployerName, ' ', '_')
FROM	mapEmployers
WHERE	mapEmployersID = @intEmployersID

SELECT 	@intJobsID = MAX(mapJobsID) + 1
FROM	mapJobs

-- Create the Job
INSERT INTO mapJobs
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
	LEFT(@varEmp + ' BAFF 5.0.0', 50),
	'OUT',
	99,
	@intCurrentServer,
	1,
	1
	)
		
		
-- Job Prefs
INSERT INTO mapJobsPrefs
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
	4,
	0,
	0,
	0
	)


-- Jobs File Formats
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 330)	-- Header
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 351)	-- Employee
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 447)	-- Employee Additional Information
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 352)	-- Salary Illustration
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 448)	-- COB Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 439)	-- Next Year Salary
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 449)	-- COB Coverage Assignment
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 451)	-- Employee Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 452)	-- Employee Termination Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 453)	-- Employee Pending Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 454)	-- Dependents
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 455)	-- Dependent Additional Information
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 456)	-- Dependent Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 457)	-- Dependent Termination Coverage
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 361)	-- Beneficiary Coverage Percents
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 342)	-- Org Field
INSERT INTO mapJobsFileFormats (mapJobsID, mapFileFormatsID) VALUES (@intJobsID, 343)	-- Trailer

SET	@intFTPID = NULL

IF @intLou = 1
	BEGIN
		SELECT 	@intFTPID = MAX(mapJobsFTPID) + 1
		FROM	mapJobsFTP

		INSERT INTO mapJobsFTP
			(mapJobsFTPID, mapJobsID, URL, Description, UserID, Password, Path, GetFileName, DeleteFile)
		VALUES
			(@intFTPID, @intJobsID, 'ftp.benefitamerica.com', 'BenefitAmerica', 'mapper', 'mapp3r!','/loubedor/out', NULL, NULL)


		INSERT INTO mapJobsEmailTo
			(mapJobsID, eeEmailTypesID, EmailAddress, Active)
		VALUES
			(@intJobsID, 1, 'loubedor@earthlink.net', 1)

		INSERT INTO mapJobsEncryption
			(mapJobsID, KeyName, KeyDescription, FileName, Active)
		VALUES
			(@intJobsID, 'loubedor@earthlink.net', 'Lou', NULL, 1)
	END


INSERT INTO mapFileCreator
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
	@varEmp + '_BAFF_',
	'.txt',
	4,
	1,
	1,
	1,
	@intFTPID,
	4,
	11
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
	@varEmp + ' BAFF',
	2,
	'EXEC sp_Interface_BAFF_Standard_50 @intEmployersID, @intJobsID',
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
	
IF @intLou = 1
	BEGIN
		INSERT INTO mapProcessOrder
			(mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, [Value], ProcessDescription, ActiveProcess, WebActive)
		VALUES
			(@intEmployersID, @intJobsID, 3, 17, 0, NULL, 'FTP The File', 1, 1)
	END

/** Lou - Job Registry **/
IF @intLou = 1
	BEGIN
		INSERT INTO mapJobsRegistry
			(mapEmployersID, mapJobsID, KeyValue, [Value])
		VALUES
			(@intEmployersID, @intJobsID, 'ConsolidatePlusMonth', 1)

		INSERT INTO mapJobsRegistry
			(mapEmployersID, mapJobsID, KeyValue, [Value])
		VALUES
			(@intEmployersID, @intJobsID, 'BAFFHeaderSender', 1)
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
