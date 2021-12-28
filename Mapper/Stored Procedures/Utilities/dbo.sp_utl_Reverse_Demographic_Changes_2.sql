

DECLARE	@imapJobsID 	int
DECLARE	@iCurrTableID	int

DECLARE @vcSQL				varchar(8000)
DECLARE @vcSET				varchar(8000)

SET	@imapJobsID 	= xxx
SET @iCurrTableID	= 0
SET @vcSQL			= ''
SET @vcSET			= ''

DECLARE Csr CURSOR FOR
SELECT  
		[TableID],
		[TableName],
		[FieldName],
		[CurrentFieldValue],
		[NewFieldValue]
FROM  	mapLogChanges
WHERE  	[mapJobsID] = @imapJobsID  
AND		[FieldName] IN ('eeClassID', 'ClassDate')
ORDER BY
		[TableID]

DECLARE	@iTableID				int,
		@vcTableName			varchar(255),
		@vcFieldName			varchar(255),
		@vcCurrentFieldValue	varchar(255),
		@vcNewFieldValue		varchar(255)

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @iTableID, @vcTableName, @vcFieldName, @vcCurrentFieldValue, @vcNewFieldValue

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	IF @iCurrTableID = 0 SET @iCurrTableID = @iTableID

		IF @iCurrTableID != @iTableID
			BEGIN
				SET @vcSQL = 
					'
					UPDATE	tn' + '
					SET		' + @vcSET + '
							[DataChangeDate] = GETDATE(),
							[AuditLogonID] = -99
					FROM	' + @vcTableName + ' AS tn
					WHERE	[PersonsID] = ' + CAST(@iCurrTableID AS varchar)

				PRINT @vcSQL

				SET @vcSET = ''

				IF ( charindex( 'date', @vcFieldName ) > 0 )
					SET @vcSET = @vcSET + '[' + @vcFieldName + '] = ''' + @vcCurrentFieldValue + ''', '
				ELSE
					SET @vcSET = @vcSET + '[' + @vcFieldName + '] = ' + @vcCurrentFieldValue + ', '

				SET @iCurrTableID = @iTableID
			END
		ELSE
			BEGIN
				IF ( charindex( 'date', @vcFieldName ) > 0 )
					SET @vcSET = @vcSET + '[' + @vcFieldName + '] = ''' + @vcCurrentFieldValue + ''', '
				ELSE
					SET @vcSET = @vcSET + '[' + @vcFieldName + '] = ' + @vcCurrentFieldValue + ', '
			END
    END

	FETCH NEXT FROM Csr INTO @iTableID, @vcTableName, @vcFieldName, @vcCurrentFieldValue, @vcNewFieldValue
END


IF LEN(@vcSET) > 0
	BEGIN
		SET @vcSQL = 
			'
			UPDATE	tn' + '
			SET		' + @vcSET + '
					[DataChangeDate] = GETDATE(),
					[AuditLogonID] = -99
			FROM	' + @vcTableName + ' AS tn
			WHERE	[PersonsID] = ' + CAST(@iTableID AS varchar)

		PRINT @vcSQL
	END


CLOSE Csr
DEALLOCATE Csr