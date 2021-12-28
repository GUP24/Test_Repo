CREATE PROCEDURE stage.sp_mcc_GetFilesToAttach
								(	
									@intJobsID		int
								)

AS


/******************************************************************
Purpose :	This Proc will Send back the FileDir, and FileName of the files that need to be attached


Inputs  :   intJobsID
		
Returns :   0 		- Fail
			LoginID - Success
			-1 		- Password Change Required

Authors	:	Christopher Richards		9/18/2002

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

DECLARE @varDirection	varchar(3)

SET NOCOUNT ON

/*** Create the Table to hold the Path and Filename ***/
CREATE TABLE #tmpFileToAttach
	(
	FileDirectory	varchar(1000),
	FileName		varchar(255)
	)
	


--Get the Direction for the Job
SELECT	@varDirection = Direction
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

IF	(SELECT COUNT(mapProcessOrderID) FROM mapProcessOrder WHERE mapFunctionsID IN (4,13) AND WebActive = 1 and mapJobsID = @intJobsID) > 0
	BEGIN

	--Get the Info from the FileCreator Table
	INSERT INTO #tmpFileToAttach
	SELECT 	DISTINCT 
			FileDirectory, 
			ISNULL(FileNamePrefix,'') + ISNULL(FileName,'') + ISNULL(FileNameSuffix,'') as FileName
	FROM 	mapFileCreator
	WHERE 	mapJobsID = @intJobsID

	END

	
--Insert the File Info for the Error Report
IF	(SELECT COUNT(mapProcessOrderID) FROM mapProcessOrder WHERE mapFunctionsID IN (5,6) AND WebActive = 1 and mapJobsID = @intJobsID) > 0
	BEGIN

	INSERT INTO #tmpFileToAttach
	SELECT 	DISTINCT 
			FileDirectory, 
			ISNULL(FileNamePrefix,'') + ISNULL(FileName,'') + ISNULL(FileNameSuffix,'') as FileName
	FROM 	mapErrorReport
	WHERE 	mapJobsID = @intJobsID

	END

SET NOCOUNT OFF

SELECT	DISTINCT *
FROM	#tmpFileToAttach

SET NOCOUNT ON

DROP TABLE #tmpFileToAttach


IF @@ERROR != 0 
	BEGIN
	SET 	@intError = 1
	GOTO	ERRORHANDLER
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
