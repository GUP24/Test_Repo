CREATE PROCEDURE stage.sp_FC_get_FileNameInfo
								(
								@intJobsID 	as int
								)

AS


/******************************************************************
Purpose :	This Proc will get unique filenames that need to be archived

Inputs  :   JobID
		
Returns :   None

Authors	:	Christopher Richards		6/13/2002

History:	Richard W Collins			05/17/2005
			Modified to remove encryption and to include only active file creator steps
			TD #3948

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)



SELECT 	DISTINCT 
		FileDirectory, 
		ISNULL(FileNamePrefix,'') + ISNULL(FileName,'') + ISNULL(FileNameSuffix,'') as FileName
FROM 	mapFileCreator
WHERE 	mapJobsID = @intJobsID
AND 	ArchiveFile = 1
AND		ISNULL(ActiveFileCreatorStep,0) = 1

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
			WHEN 1 THEN 'Error There was a Problem getting the FileName'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
