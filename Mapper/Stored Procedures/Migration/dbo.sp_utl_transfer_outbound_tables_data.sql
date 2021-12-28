CREATE PROCEDURE stage.sp_utl_transfer_outbound_tables_data
								(
								@vcSourceLinkServer	varchar(255)
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

exec 	sp_utl_transfer_outbound_tables_data @vcSourceLinkServer
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@vcSQL			varchar(8000)
DECLARE	@vcFields		varchar(5000)

/*
DECLARE	@vcSourceLinkServer	varchar(255)

SET		@vcSourceLinkServer	= '[Mapper_45_20030414_bak].[dbo].'
*/

IF LEN(ISNULL(@vcSourceLinkServer, '')) = 0
	RETURN


DECLARE Csr_TableName CURSOR FAST_FORWARD FOR

SELECT	[name]
FROM   	sys.objects
WHERE   [name] LIKE 'ArchiveDATAOut%'
AND		OBJECTPROPERTY(object_id, N'IsTable') = 1
ORDER BY
		[name]

DECLARE
    @vcTableName	varchar(255)

SET NOCOUNT ON

OPEN Csr_TableName

FETCH NEXT FROM Csr_TableName INTO @vcTableName

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
		SET @vcSQL = 'TRUNCATE TABLE ' + '[' + @vcTableName + ']'
		
		PRINT @vcSQL
		-- EXEC(@vcSQL)
		
		-- Build Fields statement
		DECLARE Csr_FieldName CURSOR FAST_FORWARD FOR

		SELECT	[name]
		FROM   	sys.columns     
		WHERE 	object_id = object_id(@vcTableName) 
		AND		OBJECTPROPERTY(object_id, N'IsTable') = 1
		
		DECLARE
		    @vcFieldName varchar(255)
		
		OPEN Csr_FieldName
		
		FETCH NEXT FROM Csr_FieldName INTO @vcFieldName
		
		SET @vcFields = ''

		WHILE (@@fetch_status <> -1)

		BEGIN
		    IF (@@FETCH_STATUS <> -2)
		
		    BEGIN
				--select @vcFields , @vcFieldName 
				SET @vcFields = @vcFields + '[' + @vcFieldName + '], ' + char(10)
		    END

		    FETCH NEXT FROM Csr_FieldName INTO @vcFieldName
		END

		CLOSE Csr_FieldName
		DEALLOCATE Csr_FieldName
		
		SET @vcFields = LEFT(@vcFields, LEN(@vcFields) - (LEN(char(10)) + 2))
		
		SET @vcSQL = 
			'
			INSERT 	INTO ' + '[' + @vcTableName + ']' + ' (' + @vcFields + ')' + char(10) + '
			SELECT 	' + @vcFields + '
			FROM	' + @vcSourceLinkServer + @vcTableName + char(10)
						
		PRINT @vcSQL
		-- EXEC(@vcSQL)
    END

    FETCH NEXT FROM Csr_TableName INTO @vcTableName
END

CLOSE Csr_TableName
DEALLOCATE Csr_TableName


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
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
