CREATE PROCEDURE [stage].[sp_Sync_InsertUpdate_mapFileCreator]
(
	@mapFileCreatorID int,
	@mapEmployersID int,
	@mapJobsID int,
	@mapFileFormatsID int,
	@ProcessOrder int,
	@FileDirectory varchar(2000),
	@FileNamePrefix varchar(255),
	@FileName varchar(255),
	@FileNameSuffix varchar(255),
	@SQLStatement varchar(max),
	@UseSQL bit,
	@ParentFileFormatsID int,
	@ChapterNames varchar(2000),
	@mapFileTypesID int,
	@ArchiveFile int,
	@EncryptFile bit,
	@mapJobsEncryptionTypeID smallint,
	@mapJobsFTPID int,
	@mapDelimTypesID int,
	@PrintHeader bit,
	@mapFileCreatorStandardID int,
	@EOLDelimTypesID int,
	@ActiveFileCreatorStep int,
	@SortFile bit ,
	@ExcelSheetName VARCHAR(100),
	@SourceServerID INT,
	@BurstSP varchar(max)
)

AS

/******************************************************************
Purpose	:	This proc will insert the parameters into the mapFileCreator Table

Inputs	:	mapFileCreator fields

Returns	:	None

Authors	:	Christopher Richards  $Date

History	:	

	Richard W Collins		05/18/2006
		Modified to sync ActiveFileCreatorStep field

	Gaye Finn				05/09/2011
		Modified to include new 'SortFile' Field (QC# 120737)

	Gaye Finn				05/09/2011
		Modified to include new 'ExcelSheetName' Field (QC# 164098)
	
	Jeremy Gannaway			11/18/2012
		Modified to include new 'SourceServerID' Field (QC# 167655)
			
Notes	:

*******************************************************************/

DECLARE @intError  int
DECLARE @varMessage  varchar(255)
DECLARE @varSPName  varchar(50)


INSERT INTO mapFileCreator
(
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
 )
VALUES
(
	@mapFileCreatorID,
	@mapEmployersID,
	@mapJobsID,
	@mapFileFormatsID,
	@ProcessOrder,
	@FileDirectory,
	@FileNamePrefix,
	@FileName,
	@FileNameSuffix,
	@SQLStatement,
	@UseSQL,
	@ParentFileFormatsID,
	@ChapterNames,
	@mapFileTypesID,
	@ArchiveFile,
	@EncryptFile,
	@mapJobsEncryptionTypeID,
	@mapJobsFTPID,
	@mapDelimTypesID,
	@PrintHeader,
	@mapFileCreatorStandardID,
	@EOLDelimTypesID,
	@ActiveFileCreatorStep,
	@SortFile,
	@ExcelSheetName,
	@SourceServerID,
	@BurstSP
 )

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

RETURN

ERRORHANDLER:
 --Get the SP Name
 SELECT @varSPName = object_name(@@PROCID)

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

GO

EXEC DBA.StageToDBO

GO


