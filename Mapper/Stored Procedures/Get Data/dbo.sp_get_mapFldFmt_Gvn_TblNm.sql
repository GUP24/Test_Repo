CREATE PROCEDURE stage.[sp_get_mapFldFmt_Gvn_TblNm]
	@imapJobID		int,
	@vcTableName		varchar(255)

/******************************************************************
Purpose :   	This stored procedure will populate the mapFieldFormats table with information
		It will:
		1) Get the table id based on table name
		2) Populate mapFieldFormats with information from the sys.columns table and
		predefined values

Inputs  :		@iFileFormatsID		file format id
		@vcTableName 	table name

Returns :   	None

Authors :	Hung Bui		Created		08/09/2001
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iErrNo	int

DECLARE @vcMsg	varchar(255)

IF (@vcTableName IS NULL) OR (LEN(@vcTableName) = 0)
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END

-- Get mapFieldFormats info
SELECT	b.*

FROM		mapJobsFileFormats a
	inner join mapFieldFormats b
		on a.mapFileFormatsID = b.mapFileFormatsID
			AND		b.FileActive = 1
			AND		b.TableActive = 1
	inner join mapTables c
		on c.TableName = @vcTableName
			AND		b.mapTablesID = c.mapTablesID

WHERE	a.mapJobsID = @imapJobID
AND		a.Active = 1

ORDER BY	b.FieldOrder

RETURN

ERRORHANDLER:
	SELECT @vcMsg =
		CASE @iErrNo
			WHEN 1 THEN 'TableName cannot be null or blank.'
			
			ELSE 'Unknown error occured.'
		END

		RAISERROR(@vcMsg, 16, 1)

	RETURN




GO
dba.stagetodbo
go
