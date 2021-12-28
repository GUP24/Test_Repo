CREATE PROCEDURE stage.sp_br_ESO_VolumeToWholeNumber
		(
				@intEmployersID as int,
				@intJobsID 	as int,
				@varTableName 	as varchar(255) = 'DataOutESO',
				@varESODataType as varchar(25) = 'Alpha'
		)

AS

/******************************************************************
Purpose :   This Proc will set all Volume fields to Whole Numbers

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	05/27/2008	

History:	

	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @varTableName 		varchar(255)
	DECLARE @varESODataType		varchar(25)
	
	SET @intEmployersID 		= 10003
	SET @intJobsID 				= 1206
	SET @varTableName			= 'DataOutESO'
	SET @varESODataType				= 'Volume'

EXEC sp_br_ESO_VolumeToWholeNumber @intEmployersID, @intJobsID,  @varTableName, @intFormatCode
*******************************************************************/


DECLARE	@varSQL					varchar(8000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @varTableName 		varchar(255)
	DECLARE @varESODataType		varchar(25)
	
	SET @intEmployersID 		= 10003
	SET @intJobsID 				= 1206
	SET @varTableName			= 'DataOutESO'
	SET @varESODataType			= 'Volume'
*/

SET NOCOUNT ON

DECLARE @intTotalFields as int
DECLARE @intCurField as int
DECLARE @varFieldName as varchar(255)



CREATE TABLE #tESO3
(
	RecordID int identity(1,1),
	FieldName varchar(255),
)

INSERT INTO #tESO3 (FieldName)
SELECT EMF.FieldName
FROM	mapJobs MJ
		INNER JOIN mapESOMasterJobTypes MJT
			ON MJ.mapBAFFStandardID = MJT.mapESOMasterJobTypeID
		INNER JOIN mapTables MT
			ON MT.mapTablesID = MJT.mapTablesID
		INNER JOIN	mapJobsESOFieldConfig EFC
			ON EFC.mapJobsID = MJ.mapJobsID
		INNER JOIN mapESOMasterFields EMF
			ON EFC.mapESOMasterFieldID = EMF.mapESOMasterFieldID
WHERE 	MJ.mapJobsID = @intJobsID
AND		MT.TableName = @varTableName
AND		EMF.ESODataType = @varESODataType


SELECT @intTotalFields = COUNT(*)
FROM	#tESO3

SET @intCurField = 0

WHILE(@intCurField < @intTotalFields)
BEGIN

	SET @intCurField = @intCurField + 1
		
	SELECT @varFieldName = FieldName
	FROM	#tESO3 t
	WHERE t.RecordID = @intCurField
	
	EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, @varTableName , @varFieldName
	

END

DROP TABLE #tESO3


SET NOCOUNT OFF



RETURN

go
dba.stagetodbo
go
