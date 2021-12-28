/****** Object:  Stored Procedure dbo.sp_ec_MinFieldLength    Script Date: 5/12/2005 1:20:07 PM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[sp_ec_MinFieldLength]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_MinFieldLength]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_MinFieldLength    Script Date: 5/12/2005 1:20:07 PM ******/

/****** Object:  Stored Procedure dbo.sp_ec_sp_ec_MinFieldLength    Script Date: 2005-05-11  ******/
CREATE PROCEDURE [dbo].[sp_ec_MinFieldLength]
	@intMapJobsID 		int,
	@intPrintSQLOnly	int	= 0

AS

/******************************************************************
Purpose :   This will check for incorrect field lengths in ANSI 834
			DO tables

Inputs  :   Job ID				@intmapJobsID 
			
		
Returns :   None

Authors :	Jason Carden			Created		05/11/2005
*******************************************************************/

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 	int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int
DECLARE @intError				int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSPName				varchar(255)
DECLARE @varMessage				varchar(8000)
DECLARE @varSQL 				varchar(8000)
DECLARE @varMTTableName			varchar(255)
DECLARE @varFieldName			varchar(255)
DECLARE @intMinLength			int
DECLARE @intLength				int


/****** For testing only: *********/
--DECLARE 	@intmapJobsID 		as int
--DECLARE 	@intPrintSQLOnly 	as int
--SET 		@intmapJobsID 		= 519
--SET 		@intPrintSQLOnly	= 1


--Error Logging 
SELECT	@intmapErrorCodesID 	= 	mapErrorCodesID,
		@cErrorTypeDflt 		= 	ErrorTypeDefault,
		@iInternalReviewDflt 	= 	InternalReviewDefault,
		@iExternalReviewDflt 	= 	ExternalReviewDefault
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_MinFieldLength'


DECLARE csr CURSOR FAST_FORWARD FOR
	
SELECT 	mt.TableName, 
		mff.FieldName, 
		MinLength, 
		Length
FROM	mapFieldFormats mff
		JOIN mapTables mt 				on 	mff.mapTablesID 		= 	mt.mapTablesID
		JOIN mapJobsFileFormats mjff 	on 	mjff.mapFileFormatsID 	= 	mff.mapFileFormatsID
WHERE	mjff.mapJobsID = @intMapJobsID
AND		mff.FileActive = 1

OPEN csr

FETCH NEXT FROM csr INTO @varMTTableName, @varFieldName, @intMinLength, @intLength

WHILE @@FETCH_STATUS = 0
BEGIN
	SET @varSQL = 
		'
		UPDATE 	DO
		SET		DO.[ErrorFlag] 		= 	' + CAST(@intmapErrorCodesID AS varchar) + ',
				DO.[IncludeInFile] 	= 	37
		FROM	' + @varMTTableName + ' AS DO
		WHERE	[mapJobsID] = ' + cast(@intMapJobsID as varchar) + '
		AND		ISNULL([ErrorFlag], 0) = 0
		AND  	Len(['+ @varFieldName + ']) > ' + cast(@intLength as varchar) + '
		OR 		Len([' + @varFieldName + ']) < ' + cast(@intMinLength as varchar) + '


		INSERT INTO mapErrors
		SELECT 	DO.mapJobsID, ' +
				CAST(@intmapErrorCodesID AS varchar) + ',
				DO.[RecordID], 
				''' + @varFieldName + ''', 
				''' + @varMTTableName +''', 
				NULL, 
				''' + cast(@cErrorTypeDflt as varchar) + ''', ' + 
				cast(@iInternalReviewDflt as varchar) + ', ' + 
				cast(@iExternalReviewDflt as varchar) + '
		FROM	' + @varMTTableName + ' AS DO
		WHERE	[mapJobsID] = ' + cast(@intMapJobsID as varchar) + '
		AND  	Len(['+ @varFieldName + ']) > ' + cast(@intLength as varchar) + '
		OR 		Len(' + @varFieldName + ') < ' + cast(@intMinLength as varchar)
		

	if @intPrintSQLOnly = 1
		print @varSQL
	else
		exec (@varSQL)

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 1
			GOTO ERRORHANDLER
		END
	FETCH NEXT FROM csr INTO @varMTTableName, @varFieldName, @intMinLength, @intLength
END

CLOSE csr 
DEALLOCATE csr


RETURN


ERRORHANDLER:
	CLOSE csr
	DEALLOCATE csr

	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error executing Dynamic SQL for DO Tables.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN



GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

