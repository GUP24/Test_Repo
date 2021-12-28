DECLARE @vcDestLS	AS varchar(500) 
SET	@vcDestLS = '[Mapper_45].[dbo].'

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
		SET @vcSQL = 'TRUNCATE TABLE ' + @vcTableName
		
		PRINT @vcSQL
		--EXEC(@vcSQL)

		SET @vcSQL = 
			'
			INSERT	INTO ' + @vcTableName
		
		PRINT @vcSQL
		--EXEC(@vcSQL)
    END
    
    FETCH NEXT FROM Csr_CarrierTables INTO @vcTableName
    
END

CLOSE Csr_CarrierTables
DEALLOCATE Csr_CarrierTables
