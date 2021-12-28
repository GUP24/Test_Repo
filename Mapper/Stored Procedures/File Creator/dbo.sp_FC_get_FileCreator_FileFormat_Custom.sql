CREATE PROCEDURE stage.sp_FC_get_FileCreator_FileFormat_Custom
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



SELECT	DISTINCT 
		FCS.mapFileCreatorCustomID, 
		FC.[mapFileCreatorID], 
		FC.[mapEmployersID], 
		FC.[mapJobsID], 
		FC.[mapFileFormatsID], 
		FC.[ProcessOrder], 
		FC.[FileDirectory], 
		ISNULL(FC.FileNamePrefix,'') + ISNULL(FC.FileName,'') + ISNULL(FC.FileNameSuffix,'') as FileName,
		FC.[SQLStatement], 
		FC.[UseSQL], 
		FC.[ParentFileFormatsID], 
		FC.[ChapterNames], 
		FC.[mapFileTypesID], 
		FC.[ArchiveFile], 
		FC.[EncryptFile], 
		FC.[mapJobsEncryptionTypeID], 
		FC.[mapJobsFTPID], 
		FC.[mapDelimTypesID], 
		FC.[PrintHeader], 
		FC.[mapFileCreatorStandardID], 
		FC.[EOLDelimTypesID] 
FROM	mapFileCreator FC
		INNER JOIN mapFileCreatorStandard FCS ON FC.mapFileCreatorStandardID = FCS.mapFileCreatorStandardID
		INNER JOIN mapFileCreatorCustom   FCC ON FCS.mapFileCreatorCustomID = FCC.mapFileCreatorCustomID
WHERE	mapJobsID = @intJobsID
AND		ISNULL(FC.[ActiveFileCreatorStep],0) = 1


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
