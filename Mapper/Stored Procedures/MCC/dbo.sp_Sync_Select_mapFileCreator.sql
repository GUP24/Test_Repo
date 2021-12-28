CREATE PROCEDURE stage.sp_Sync_Select_mapFileCreator
(
	@intEmployersID as int,
	@intJobsID  as int
)

AS

/******************************************************************
Purpose	:	This Proc will

Inputs	:	EmployersID
			JobID

Returns	:	None

Authors	:	Christopher Richards  $Date

History	:

	Richard W Collins		05/18/2006
		Modified to sync ActiveFileCreatorStep field

	Gaye Finn				05/09/2011
		Modified to include new 'SortFile' Field (QC# 120737)

	Gaye Finn				09/26/2012
		Modified to include new 'ExcelSheetName' Field (QC# 164098)
	
	Jeremy Gannaway			11/18/2012
		Modified to include new 'SourceServerID' Field (QC# 167655)
		
Notes	:

*******************************************************************/

DECLARE @intError  int
DECLARE @varMessage  varchar(255)
DECLARE @varSPName  varchar(50)

SELECT
	[mapFileCreatorID],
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
	[EOLDelimTypesID],
	[ActiveFileCreatorStep],
	[SortFile],
	[ExcelSheetName],
	[SourceServerID],
	[BurstSP]
FROM  [mapFileCreator]
WHERE mapJobsID = @intJobsID
ORDER BY ProcessOrder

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
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
 RAISERROR(@varMessage, 16, 1)

 RETURN

go
dba.stagetodbo
go
