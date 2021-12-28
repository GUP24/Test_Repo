CREATE PROCEDURE stage.sp_br_DataIO_ESO_VolumeToWholeNumber
		(
				@intClientID	as int,
				@intJobID 		as int,
				@varTableName 	as varchar(255) = 'DataIOESO',
				@varESODataType	as varchar(25)	= 'Alpha'
		)

AS

/******************************************************************
Purpose :   This Proc will set all Volume fields to Whole Numbers

Inputs  :   ClientID
			JobID
			Table Name
			Data Type
		
Returns :   None

Authors	:	Bobby Viall			03/10/2011	

History	:	

*******************************************************************/


DECLARE	@varSQL					varchar(8000)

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
		ON	MJ.mapBAFFStandardID		= MJT.mapESOMasterJobTypeID
	INNER JOIN mapTables MT
		ON	MT.mapTablesID				= MJT.mapTablesID
	INNER JOIN	mapJobsESOFieldConfig EFC
		ON	EFC.mapJobsID				= MJ.mapJobsID
	INNER JOIN mapESOMasterFields EMF
		ON	 EFC.mapESOMasterFieldID	= EMF.mapESOMasterFieldID
	WHERE 	MJ.mapJobsID				= @intJobID
		AND	MT.TableName				= @varTableName
		AND	EMF.ESODataType				= @varESODataType


SELECT @intTotalFields = COUNT(*)
FROM	#tESO3

SET @intCurField = 0

WHILE(@intCurField < @intTotalFields)
	BEGIN
		SET @intCurField = @intCurField + 1
			
		SELECT	@varFieldName	= FieldName
		FROM	#tESO3 t
		WHERE	t.RecordID		= @intCurField
		
		EXEC	sp_br_DataIO_RoundToWholeNumber 	@intClientID, @intJobID, @varTableName , @varFieldName
	END

DROP TABLE #tESO3


SET NOCOUNT OFF



RETURN

go
dba.stagetodbo
go
