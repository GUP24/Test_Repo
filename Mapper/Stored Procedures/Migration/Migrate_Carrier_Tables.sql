/*
	Run this from EDI1 Mapper 45 DB
*/


DECLARE @vcDestLS		AS varchar(500) 
DECLARE	@vcSQL			varchar(4000)
DECLARE	@vcTableName	varchar(255)

SET	@vcDestLS = '[Mapper_50].[dbo].'

DECLARE Csr_CarrierTables CURSOR FOR

SELECT	[name]
FROM   	sysobjects     
WHERE	OBJECTPROPERTY(id, N'IsTable') = 1
AND		[name] LIKE 'car%'

OPEN Csr_CarrierTables
FETCH NEXT FROM Csr_CarrierTables INTO @vcTableName
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
		SET @vcSQL = 'TRUNCATE TABLE ' + @vcDestLS + @vcTableName
		
		PRINT @vcSQL
		--EXEC(@vcSQL)

		SET @vcSQL = 
			'
			INSERT	INTO ' + @vcDestLS + @vcTableName + '
			SELECT	*
			FROM	' + @vcTableName
		
		PRINT @vcSQL
		--EXEC(@vcSQL)
    END
    
    FETCH NEXT FROM Csr_CarrierTables INTO @vcTableName
    
END

CLOSE Csr_CarrierTables
DEALLOCATE Csr_CarrierTables
