CREATE PROCEDURE stage.sp_br_ESO_FormatDates
		(
				@intEmployersID as int,
				@intJobsID 		as int,
				@varTableName 	as varchar(255) = 'DataOutESO',
				@intFormatCode	as int = 101
		)

AS

/******************************************************************
Purpose :   This Proc will format all date fields in the ESO DataOut Table

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	05/21/2008	

History:	

	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @varTableName 		varchar(255)
	DECLARE @intFormatCode		int
	
	SET @intEmployersID 		= 10003
	SET @intJobsID 				= 1206
	SET @varTableName			= 'DataOutESO'
	SET @intFormatCode			= 101

EXEC sp_br_ESO_FormatDates @intEmployersID, @intJobsID,  @varTableName, @intFormatCode
*******************************************************************/


DECLARE	@varSQL					varchar(8000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @varTableName 		varchar(255)
	DECLARE @intFormatCode		int
	
	SET @intEmployersID 		= 10003
	SET @intJobsID 				= 1206
	SET @varTableName			= 'DataOutESO'
	SET @intFormatCode			= 101
*/

SET NOCOUNT ON

DECLARE @intTotalFields as int
DECLARE @intCurField as int
DECLARE @varFieldName as varchar(255)



CREATE TABLE #tESO
(
	RecordID int identity(1,1),
	FieldName varchar(255),
)

INSERT INTO #tESO (FieldName)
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
AND		EMF.ESODataType = 'Date'



SELECT @intTotalFields = COUNT(*)
FROM	#tESO

SET @intCurField = 0

WHILE(@intCurField < @intTotalFields)
BEGIN

	SET @intCurField = @intCurField + 1
		
	SELECT @varFieldName = FieldName
	FROM	#tESO t
	WHERE t.RecordID = @intCurField
	
	EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, @varFieldName, @intFormatCode
	

END

DROP TABLE #tESO


SET NOCOUNT OFF



RETURN

go
dba.stagetodbo
go
