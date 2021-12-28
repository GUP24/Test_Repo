CREATE PROCEDURE [stage].[sp_get_Email_Body_Text_File_Info]
(
	@iJobID	as int,
	@vcText	as varchar(2000)	OUTPUT
)

AS

/******************************************************************
Purpose :	This Proc will get Email Body Text

Inputs  :   iJobID	-	mapJobsID
		
Returns :   None

Authors	:	Thuy Bui			07/21/2006	

History:	Jeremy Gannaway		02/25/2013
			-Increased size of #tbl.Path and @vcPath to 255 characters

Notes:		
Salutation,
<CRLF><CRLF>
This is to inform you that your file has been processed successfully and is ready for retrieval.
<CRLF><CRLF><FILEINFO><CRLF><CRLF>
Please contact us at ediba@UnumProvident.com if you have any questions.
<CRLF><CRLF>Regards,<CRLF>Client Data Management<CRLF>Enrollment Services<CRLF>UnumProvident

Sample:

exec 	sp_get_Email_Body_Text_File_Info	xxxxx
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

-- TNB 20040902 CODECHANGE
DECLARE	@vcDirection		varchar(255)

DECLARE	@iJobType			int

/*
DECLARE	@iJobID	as int
DECLARE	@vcText	as varchar(2000)

SELECT	@iJobID	= xxx
SELECT	@vcText	= ''
*/

SELECT	@vcDirection 		= 	J.[Direction],
		@iJobType			=	J.[mapJobsTypeID]
FROM	mapJobs AS J
WHERE	J.[mapJobsID] = @iJobID


DECLARE @intRecordCount  	int  
DECLARE @intTotalRecords	int  
DECLARE @bEncrypt			bit
DECLARE @iEncryptionTypeID	int

DECLARE @vcURL				varchar(255)
DECLARE	@vcPath				varchar(255)
DECLARE	@vcFileNamePrefix	varchar(255)
DECLARE	@vcFileName			varchar(255)
DECLARE	@vcFileNameSuffix	varchar(255)
DECLARE	@vcFileExt			varchar(4)


CREATE TABLE #tbl  
	(  
		RecordID   				int  Identity(1, 1) NOT NULL,  
		EncryptFile 			bit,
		mapJobsEncryptionTypeID	int,
		URL						varchar(255),
		Path					varchar(255),
		FileNamePrefix			varchar(255),
		FileName				varchar(255),
		FileNameSuffix			varchar(255)
	)  


SET @vcText = ''

IF @vcDirection = 'IN'
	BEGIN
		/*
			Error Report & File Creator
		*/
		/*************************************************************************  
				Fill temp table with data
		*************************************************************************/   
		INSERT INTO #tbl (EncryptFile, mapJobsEncryptionTypeID, URL, Path, FileNamePrefix, FileName, FileNameSuffix)  

		SELECT	
				DISTINCT
				[EncryptFile]				=	E.[EncryptFile],
				[mapJobsEncryptionTypeID]	=	FC.[mapJobsEncryptionTypeID],
				[URL]						=	
					CASE
						WHEN E.[mapJobsFTPID] IS NOT NULL THEN F.[URL]
						ELSE E.[FileDirectory]
					END,
				[Path]						=	F.[Path],
				[FileNamePrefix]			=	E.[FileNamePrefix],
				[FileName]					=	E.[FileName],
				[FileNameSuffix]			=	E.[FileNameSuffix]
		FROM	mapErrorReport AS E
				LEFT JOIN mapJobsFTP AS F	ON	F.[mapJobsID]		=	E.[mapJobsID]
											AND	F.[mapJobsFTPID]	=	ISNULL(E.[mapJobsFTPID], 0)
				LEFT JOIN mapJobFileCompression AS FC	ON	FC.[mapJobsID]		=	F.[mapJobsID]
		WHERE	E.[mapJobsID] = @iJobID


		INSERT INTO #tbl (EncryptFile, mapJobsEncryptionTypeID, URL, Path, FileNamePrefix, FileName, FileNameSuffix)  

		SELECT	
				DISTINCT
				[EncryptFile]				=	C.[EncryptFile],
				[mapJobsEncryptionTypeID]	=	FC.[mapJobsEncryptionTypeID],
				[URL]						=	
					CASE
						WHEN C.[mapJobsFTPID] IS NOT NULL THEN F.[URL]
						ELSE C.[FileDirectory]
					END,
				[Path]						=	F.[Path],
				[FileNamePrefix]			=	C.[FileNamePrefix],
				[FileName]					=	C.[FileName],
				[FileNameSuffix]			=	C.[FileNameSuffix]
		FROM	mapFileCreator AS C
				LEFT JOIN mapJobsFTP AS F	ON	F.[mapJobsID]		=	C.[mapJobsID]
											AND	F.[mapJobsFTPID]	=	ISNULL(C.[mapJobsFTPID], 0)
				LEFT JOIN mapJobFileCompression AS FC	ON	FC.[mapJobsID]		=	F.[mapJobsID]
		WHERE	C.[mapJobsID] = @iJobID
		AND		C.[ActiveFileCreatorStep] = 1
	END
ELSE
	BEGIN
		/*
			File Creator
		*/
		/*************************************************************************  
				Fill temp table with data
		*************************************************************************/   
		INSERT INTO #tbl (EncryptFile, mapJobsEncryptionTypeID, URL, Path, FileNamePrefix, FileName, FileNameSuffix)  

		SELECT	
				DISTINCT
				[EncryptFile]				=	C.[EncryptFile],
				[mapJobsEncryptionTypeID]	=	FC.[mapJobsEncryptionTypeID],
				[URL]						=	
					CASE
						WHEN C.[mapJobsFTPID] IS NOT NULL THEN F.[URL]
						ELSE C.[FileDirectory]
					END,
				[Path]						=	F.[Path],
				[FileNamePrefix]			=	C.[FileNamePrefix],
				[FileName]					=	C.[FileName],
				[FileNameSuffix]			=	C.[FileNameSuffix]
		FROM	mapFileCreator AS C
				LEFT JOIN mapJobsFTP AS F	ON	F.[mapJobsID]		=	C.[mapJobsID]
											AND	F.[mapJobsFTPID]	=	ISNULL(C.[mapJobsFTPID], 0)
				LEFT JOIN mapJobFileCompression AS FC	ON	FC.[mapJobsID]		=	F.[mapJobsID]
		WHERE	C.[mapJobsID] = @iJobID
		AND		C.[ActiveFileCreatorStep] = 1
	END


-- Get record count of all the Tables we are tracking changes on  
SELECT 	@intTotalRecords = Count(*)   
FROM 	#tbl  


SET @intRecordCount = 0  


--	Loop Through all record
WHILE (@intRecordCount < @intTotalRecords)  
	BEGIN  
		SET @intRecordCount = @intRecordCount + 1  

		/*************************************************************************  
				Customize coding
		*************************************************************************/   
		SELECT	@bEncrypt 			= 	[EncryptFile],
				@iEncryptionTypeID	=	[mapJobsEncryptionTypeID],
				@vcURL				=	ISNULL([URL], ''),
				@vcPath				=	
					CASE
						WHEN ISNULL([URL], '') = 'PTLWEB48' THEN ''
						WHEN LEFT(ISNULL([URL], ''), 2) = '\\' THEN '\'
						ELSE ISNULL([Path], '')
					END,
				@vcFileNamePrefix	=	ISNULL([FileNamePrefix], ''),
				@vcFileName			=	ISNULL([FileName], ''),
				@vcFileNameSuffix	=	ISNULL([FileNameSuffix], '')
		FROM	#tbl
		WHERE	RecordID = @intRecordCount


		SET @vcFileExt = ''

		IF @bEncrypt = 1
			BEGIN
				IF @iEncryptionTypeID = 1 
					SET @vcFileExt = '.pgp'

				IF @iEncryptionTypeID = 2
					SET @vcFileExt = '.zip'
			END


		IF @vcURL = 'PTLWEB48'
			BEGIN
				SET	@vcFileName = 	'[' +
									@vcFileNamePrefix + 
									@vcFileName + 
									@vcFileNameSuffix + 
									@vcFileExt + ']<CRLF>'

				
				SET @vcText = @vcText + @vcFileName
			END
		ELSE IF LEFT(@vcURL, 2) = '\\'
			BEGIN
				SET	@vcFileName = 	'[' + @vcURL + 
									@vcPath + 
									@vcFileNamePrefix + 
									@vcFileName + 
									@vcFileNameSuffix + 
									@vcFileExt + ']<CRLF>'

				SET @vcText = @vcText + '<TAB>' + @vcFileName
			END
		ELSE
			BEGIN
				SET	@vcFileName = 	'[ ' + @vcURL + ' ].[ ' +
									@vcPath + ' ].[ ' +
									@vcFileNamePrefix + 
									@vcFileName + 
									@vcFileNameSuffix + 
									@vcFileExt + ' ]<CRLF>'

				SET @vcText = @vcText + '<TAB>' + @vcFileName
			END							
	END
	

DROP Table #tbl  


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
GO
EXEC DBA.StageToDBO
GO