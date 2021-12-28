CREATE PROCEDURE stage.sp_FC_get_FileCreator_FileFormat_Normal
								(
								@intJobsID 	as int
								)

AS


/******************************************************************
Purpose :	This Proc will get unique filenames that need to be archived

Inputs  :   JobID
		
Returns :   None

Authors	:	Christopher Richards		6/13/2002

History:	Richard W Collins			Modified	5/17/2005
			Per TD #3948, added code to filter out FileCreator steps 
			which are not Active.

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SET NOCOUNT ON


--Get the Normal Records
SELECT	DISTINCT 
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		MFC.mapFileCreatorID,
		MT.TableName,
		MFC.UseSQL,
		MFC.SQLStatement, 
		MFC.ProcessOrder,
		0 as UseStandard
INTO	#tmpFC
FROM 	mapFileCreator MFC
		INNER JOIN mapFieldFormats MFF on MFC.mapFileFormatsID = MFF.mapFileFormatsID 
		INNER JOIN mapTables MT on MFF.mapTablesID = MT.mapTablesID
WHERE	mapJobsID = @intJobsID
AND		MFC.mapFileCreatorStandardID IS NULL
AND		ISNULL(MFC.[ActiveFileCreatorStep],0) = 1

-- Get the Records that will be using a Standard
INSERT INTO #tmpFC
SELECT	DISTINCT 
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + ISNULL(MFC.FileNameSuffix,'') as FileName,
		FCSD.ParentFileFormatsID,
		FCSD.mapFileFormatsID,
		FCSD.mapFileCreatorStandardDetailID AS  mapFileCreatorID,
		MT.TableName,
		FCSD.UseSQL,
		FCSD.SQLStatement, 
		FCSD.ProcessOrder,
		1 as UseStandard
FROM 	mapFileCreator MFC
		INNER JOIN mapFileCreatorStandard FCS ON MFC.mapFileCreatorStandardID = FCS.mapFileCreatorStandardID
		INNER JOIN mapFileCreatorStandardDetail FCSD ON FCS.mapFileCreatorStandardID = FCSD.mapFileCreatorStandardID
		INNER JOIN mapFieldFormats MFF on FCSD.mapFileFormatsID = MFF.mapFileFormatsID 
		INNER JOIN mapTables MT on MFF.mapTablesID = MT.mapTablesID
WHERE	mapJobsID = @intJobsID
AND		MFC.mapFileCreatorStandardID IS NOT NULL
AND		mapFileCreatorCustomID IS NULL
AND		ISNULL(MFC.[ActiveFileCreatorStep],0) = 1


SELECT	*
FROM	#tmpFC
ORDER	BY ProcessOrder


DROP TABLE #tmpFC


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
			WHEN 1 THEN 'Error There was a Problem getting the mapFileCreator Values'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
