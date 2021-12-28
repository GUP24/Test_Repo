CREATE PROCEDURE [stage].[sp_FC_get_FileCreator_Paramaters]
(
	@intJobsID  as int
)

AS

/******************************************************************
Purpose	:	This Proc will Get the initial values from the File Creator Tables

Inputs	:	JobID

Returns	:	None

Authors	:	Christopher Richards  $Date

History	:

	Richard W Collins   Modified 5/17/2005
	   Per TD #3948, added code to filter out FileCreator steps
	   which are not Active.

	Gaye Finn			04/05/2011
		Added additional field (QC# 120737)

	Sean Dwyer			11/16/2012
		Added additional fields:MapFileTypesID;ExcelSheetName  (QC# 164098)
		
	Jeremy Gannaway		11/18/2012
		Added additional field - ConnectionString (QC# 167655)

Notes	:

*******************************************************************/

DECLARE @intError  int
DECLARE @varMessage  varchar(255)
DECLARE @varSPName  varchar(50)
Declare @HasBurst Bit = 0

SET NOCOUNT ON

SELECT DISTINCT
  MFC.FileDirectory,
  ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + ISNULL(MFC.FileNameSuffix,'') as FileName,
  MFC.ParentFileFormatsID,
  MFC.mapFileFormatsID,
  MFC.mapFileCreatorID,
  MT.TableName,
  MFC.UseSQL,
  MFC.SQLStatement,
  MFC.ProcessOrder,
  0 as UseStandard,
  MFC.SortFile,
  MFC.MapFileTypesID,
  MFC.ExcelSheetName,
  ISNULL(  (SELECT 'Server=' + ServerName + ';Database=' + DatabaseName + ';Trusted_Connection=yes;'
			FROM mapServerAddresses
			WHERE mapServerAddressesID = MFC.SourceServerID), '') as ConnectionString
INTO #tmpFC
FROM  mapFileCreator MFC
  INNER JOIN mapFieldFormats MFF on MFC.mapFileFormatsID = MFF.mapFileFormatsID
  INNER JOIN mapTables MT on MFF.mapTablesID = MT.mapTablesID
WHERE mapJobsID = @intJobsID
AND  MFC.mapFileCreatorStandardID IS NULL
AND  MFC.mapFileFormatsID IS NOT NULL
AND  ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
And MFC.BurstSP Is Null

INSERT INTO #tmpFC
SELECT DISTINCT
  MFC.FileDirectory,
  ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + ISNULL(MFC.FileNameSuffix,'') as FileName,
  FCSD.ParentFileFormatsID,
  FCSD.mapFileFormatsID,
  FCSD.mapFileCreatorStandardDetailID AS  mapFileCreatorID,
  MT.TableName,
  FCSD.UseSQL,
  FCSD.SQLStatement,
  FCSD.ProcessOrder,
  1 as UseStandard  ,
  MFC.SortFile,
  MFC.MapFileTypesID,
  MFC.ExcelSheetName,
  ISNULL(  (SELECT 'Server=' + ServerName + ';Database=' + DatabaseName + ';Trusted_Connection=yes;'
			FROM mapServerAddresses
			WHERE mapServerAddressesID = MFC.SourceServerID), '') as ConnectionString
FROM  mapFileCreator MFC
  INNER JOIN mapFileCreatorStandard FCS ON MFC.mapFileCreatorStandardID = FCS.mapFileCreatorStandardID
  INNER JOIN mapFileCreatorStandardDetail FCSD ON FCS.mapFileCreatorStandardID = FCSD.mapFileCreatorStandardID
  INNER JOIN mapFieldFormats MFF on FCSD.mapFileFormatsID = MFF.mapFileFormatsID
  INNER JOIN mapTables MT on MFF.mapTablesID = MT.mapTablesID
WHERE mapJobsID = @intJobsID
AND  MFC.mapFileCreatorStandardID IS NOT NULL
AND  mapFileCreatorCustomID IS NULL
AND  ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
And MFC.BurstSP Is Null

--Get the Custom Records
INSERT INTO #tmpFC
SELECT DISTINCT
  MFC.FileDirectory,
  ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + ISNULL(MFC.FileNameSuffix,'') as FileName,
  0 AS ParentFileFormatsID,
  JFF.mapFileFormatsID,
  MFC.mapFileCreatorID,
  MT.TableName,
  0 AS UseSQL,
  '' AS SQLStatement,
  0 AS ProcessOrder,
  1 AS UseStandard  ,
  MFC.SortFile,
  MFC.MapFileTypesID,
  MFC.ExcelSheetName,
  ISNULL(  (SELECT 'Server=' + ServerName + ';Database=' + DatabaseName + ';Trusted_Connection=yes;'
			FROM mapServerAddresses
			WHERE mapServerAddressesID = MFC.SourceServerID), '') as ConnectionString
FROM  mapFileCreator MFC
  INNER JOIN mapFileCreatorStandard FCS ON MFC.mapFileCreatorStandardID = FCS.mapFileCreatorStandardID
  INNER JOIN mapFileCreatorCustom FCC ON FCS.mapFileCreatorCustomID = FCC.mapFileCreatorCustomID
  INNER JOIN mapJobsFileFormats JFF ON MFC.mapJobsID = JFF.mapJobsID
  INNER JOIN mapFieldFormats MFF on JFF.mapFileFormatsID = MFF.mapFileFormatsID
  INNER JOIN mapTables MT on MFF.mapTablesID = MT.mapTablesID
WHERE MFC.mapJobsID = @intJobsID
AND  MFC.mapFileCreatorStandardID IS NOT NULL
AND  ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
And MFC.BurstSP Is Null

--Get the Custom Records
INSERT INTO #tmpFC
SELECT DISTINCT
  MFC.FileDirectory,
  ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + ISNULL(MFC.FileNameSuffix,'') as FileName,
  0 AS ParentFileFormatsID,
  -1 as mapFileFormatsID,
  MFC.mapFileCreatorID,
  'TableName' as TableName,
  MFC.UseSQL,
  MFC.SQLStatement,
  MFC.ProcessOrder,
  -1 AS UseStandard,
  MFC.SortFile,
  MFC.MapFileTypesID,
  MFC.ExcelSheetName,
  ISNULL(  (SELECT 'Server=' + ServerName + ';Database=' + DatabaseName + ';Trusted_Connection=yes;'
			FROM mapServerAddresses
			WHERE mapServerAddressesID = MFC.SourceServerID), '') as ConnectionString
FROM  mapFileCreator MFC
WHERE MFC.mapJobsID = @intJobsID
AND  MFC.mapFileCreatorStandardID IS NULL
AND  mapFileFormatsID IS NULL
AND  ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
And MFC.BurstSP Is Null


/****************************************************************************************************************
Get Burst File Creator data
****************************************************************************************************************/

Declare @iTableCount int
Declare @iRecordPosition int = 1
Declare @BurstSP Varchar (max)

Declare @TmpSP Table (
		Id Int Identity (1,1),
		BurstSP VarChar (max))

		Insert Into @TmpSP (BurstSP)
		Select Distinct BurstSP 
		From mapFileCreator 
		Where	mapjobsid = @intJobsID 
			And BurstSP Is Not Null

		Set @iTableCount = @@RowCount
		Set @iRecordPosition =1

		While (@iRecordPosition <= @iTableCount)
		Begin
			Set @HasBurst = 1
			Select @BurstSP = BurstSP From @TmpSP Where ID = @iRecordPosition
			Set @iRecordPosition = @iRecordPosition+1
			Insert Into #tmpFC
			Exec @BurstSP @intJobsID, @BurstSP
		End


if @HasBurst = 1
	SELECT Distinct *
	FROM #tmpFC
	ORDER BY FileName,ProcessOrder
else
	SELECT *
	FROM #tmpFC
	ORDER BY ProcessOrder, FileName


DROP TABLE #tmpFC

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

RETURN

ERRORHANDLER:

 Select @varSPName = OBJECT_NAME(@@PROCID)

 -- Store the Error Message in the var
 SELECT @varMessage =
  CASE @intError
   WHEN 1 THEN 'Error There was a Problem getting the mapFileCreator Values'
   END

 --This will Raise the Error with the SP Name :: Error Message Set Above
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
 RAISERROR(@varMessage, 16, 1)

 RETURN

GO

EXEC DBA.StageToDBO

GO