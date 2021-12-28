CREATE PROCEDURE stage.sp_br_DataIO_ESO_StripDelimiter
		(
				@intClientID	as int,
				@intJobID 		as int,
				@varTableName 	as varchar(255) = 'DataIOESO',
				@varDelim		as varchar(50)	= ','
		)

AS

/******************************************************************
Purpose :   This Proc will remove a given delimiter from all fields in the given table

Inputs  :   ClientID
			JobID
		
Returns :   None

Authors	:	Bobby Viall			03/10/2011	

History	:	

*******************************************************************/


DECLARE	@varSQL					varchar(8000)


SET NOCOUNT ON

DECLARE @intTotalFields as int
DECLARE @intCurField as int
DECLARE @varFieldName as varchar(255)



CREATE TABLE #tESO1
(
	RecordID int identity(1,1),
	FieldName varchar(255),
)

INSERT INTO #tESO1 (FieldName)
	SELECT EMF.FieldName
	FROM	mapJobs MJ
	INNER JOIN mapESOMasterJobTypes MJT
		ON	MJ.mapBAFFStandardID	= MJT.mapESOMasterJobTypeID
	INNER JOIN mapTables MT
		ON	MT.mapTablesID			= MJT.mapTablesID
	INNER JOIN	mapJobsESOFieldConfig EFC
		ON	EFC.mapJobsID			= MJ.mapJobsID
	INNER JOIN mapESOMasterFields EMF
		ON	EFC.mapESOMasterFieldID	= EMF.mapESOMasterFieldID
	WHERE MJ.mapJobsID				= @intJobID
		AND	MT.TableName			= @varTableName


SELECT	@intTotalFields = COUNT(*)
FROM	#tESO1

SET @intCurField = 0

WHILE(@intCurField < @intTotalFields)
	BEGIN
		SET @intCurField = @intCurField + 1
			
		SELECT	@varFieldName	= FieldName
		FROM	#tESO1 t
		WHERE	t.RecordID		= @intCurField
		
		EXEC	sp_br_DataIO_ReplaceField 	@intClientID, @intJobID, @varTableName , @varFieldName, @varDelim, ''
	END

DROP TABLE #tESO1


SET NOCOUNT OFF



RETURN

go
dba.stagetodbo
go
