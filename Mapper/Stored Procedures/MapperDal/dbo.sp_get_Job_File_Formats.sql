CREATE PROCEDURE stage.sp_get_Job_File_Formats
(
	@intJobID int
)
AS

/******************************************************************
Purpose : This Proc will get file format information for a job

Inputs	:

Returns	:

Authors	: Jeremy Gannaway  06/24/2012

History	:

Notes	:

*******************************************************************/

SELECT distinct
	mjff.mapFileFormatsID, 
	mf.FieldOrder,
	FormatDesc,
	CASE 
		WHEN ISNULL(RTRIM(mf.HeaderName),'') = '' THEN mf.FieldName
		ELSE mf.HeaderName
	END as FieldName,
	mf.Length,
	mf.PositionStart, mt.tableName,
	CASE 
		WHEN mrt.Description LIKE '%generic%' THEN NULL
		WHEN mjff.mapFileFormatsID = 807 THEN '01'
		WHEN mjff.mapFileFormatsID = 808 THEN '02'
		WHEN mjff.mapFileFormatsID = 809 THEN '03'
		WHEN mjff.mapFileFormatsID = 810 THEN '04'
		WHEN mjff.mapFileFormatsID = 811 THEN '05'
		WHEN mjff.mapFileFormatsID = 812 THEN '06'
		WHEN mjff.mapFileFormatsID = 813 THEN '99'
		ELSE mrt.RecordType
	END as RecordID	
FROM mapJobsFileFormats mjff
	INNER JOIN mapFileFormats mff
		ON mjff.mapFileFormatsID = mff.mapFileFormatsID
	INNER JOIN mapFieldFormats mf
		ON mjff.mapFileFormatsID = mf.mapFileFormatsID
	INNER JOIN mapTables mt
		ON mf.mapTablesID = mt.mapTablesID
	LEFT JOIN mapRecordTypes mrt
		ON mt.mapRecordTypesID = mrt.mapRecordTypesID
WHERE mjff.mapJobsID = @intJobID 
	AND	mjff.Active = 1 
	AND	mf.FileActive = 1 
	AND	mf.TableActive = 1 
ORDER BY mjff.mapFileFormatsID, mf.FieldOrder

RETURN

GO

EXEC DBA.StageToDbo

GO