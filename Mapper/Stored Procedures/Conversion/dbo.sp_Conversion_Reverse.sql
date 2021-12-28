SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Conversion_Reverse    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Conversion_Reverse]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Conversion_Reverse]
GO


CREATE procedure [dbo].[sp_Conversion_Reverse]
	@intEmployersId int, 
	@intJobId int,
	@varTableName varchar(255)
				  	
/******************************************************************
Purpose :   This will process the following conversions on the Data
			1.  Insert Constants
			2.  Convert 1 value to another
			3.  Convert 1 value to another based on other criteria
		
Inputs  :   EmployersID
			JobID
			The table to execute the changes on
		
Returns :   None

Authors:	Thuy Bui			06/21/2004	Modified
											Added FAST_FORWARD to cursor creation
*******************************************************************/

AS

DECLARE @ColumnName 	varchar(255)
DECLARE @CodeValue 		varchar(255)
DECLARE @DecodeValue 	varchar(255)
DECLARE @AdditionalClause 	varchar(500)
DECLARE @SQLStr		varchar(8000)
DECLARE @CurColumn		varchar(255)
DECLARE @vcSqlUpdate	varchar(255)
DECLARE @vcSqlSet		varchar(7745)
DECLARE @vcMsg		varchar(255)
DECLARE @vcSqlWhere	varchar(255)

DECLARE @iErrNo		int

SET NOCOUNT ON

DECLARE business_rule_cursor1 CURSOR FAST_FORWARD FOR 	--Constants update
	SELECT 	ltrim(rtrim(ColumnName)),
			ltrim(rtrim(CodeValue)),
			ltrim(rtrim(DecodeValue))
	FROM 		Conversion
	WHERE	TableName = @varTableName
	AND 		MethodType = 0		
	AND 		MapEmployersID = @intEmployersId
	AND 		MapJobsID = @intJobId 

DECLARE business_rule_cursor2 CURSOR FAST_FORWARD FOR 	--Code value update
	SELECT 	ltrim(rtrim(ColumnName)),
			ltrim(rtrim(CodeValue)),
			ltrim(rtrim(DecodeValue))
	FROM 		Conversion
	WHERE 	TableName = @varTableName
	AND		MethodType = 1
	AND 		MapEmployersID = @intEmployersId
	AND 		MapJobsID = @intJobId 

	ORDER BY 	ColumnName

DECLARE business_rule_cursor3 CURSOR FAST_FORWARD FOR 	--Additional Clause update
	SELECT 	ltrim(rtrim(ColumnName)),
			ltrim(rtrim(CodeValue)),
			ltrim(rtrim(DecodeValue)),
			ltrim(rtrim(AdditionalClause))
	FROM 		Conversion
	WHERE 	TableName = @varTableName
	AND		MethodType = 2		
	AND 		MapEmployersID = @intEmployersId
	AND 		MapJobsID = @intJobId 

SET @vcSqlUpdate = ''
SET @vcSqlSet = ''
SET @SQLStr = ''
SET @iErrNo = 0
SET @vcSqlWhere = 	' WHERE MapEmployersID = ' + CONVERT(varchar(10), @intEmployersId) + '
			AND MapJobsID = ' + CONVERT(varchar(10), @intJobId)

OPEN business_rule_cursor1
	FETCH NEXT FROM business_rule_cursor1 into  @ColumnName, @CodeValue, @DecodeValue

	SET @vcSqlUpdate = 'UPDATE ' + @varTableName + ' SET ' 

	WHILE @@FETCH_STATUS = 0
	BEGIN 
		SET @vcSqlSet = @vcSqlSet + @ColumnName + ' = '''  + ISNULL(@CodeValue, '') + ''''

		FETCH NEXT FROM business_rule_cursor1 into  @ColumnName, @CodeValue, @DecodeValue

		IF @@FETCH_STATUS = 0 
			SET @vcSqlSet = @vcSqlSet + ", "
	END

	IF LEN(@vcSqlSet) > 1
		BEGIN
			SET @SQLStr = @vcSqlUpdate + @vcSqlSet + @vcSqlWhere

			-- PRINT (@SQLStr)
			EXEC(@SQLStr)

			IF @@ERROR != 0
				BEGIN
					CLOSE  business_rule_cursor1
					DEALLOCATE business_rule_cursor1
					
					CLOSE  business_rule_cursor2
					DEALLOCATE business_rule_cursor2

					CLOSE  business_rule_cursor3
					DEALLOCATE business_rule_cursor3

					SET @iErrNo = 1

					GOTO ERRORHANDLER
				END
		END

CLOSE  business_rule_cursor1
DEALLOCATE business_rule_cursor1


SET @vcSqlUpdate = ''
SET @vcSqlSet = ''
SET @SQLStr = ''
SET @iErrNo = 0
SET @vcSqlWhere = 	' AND MapEmployersID = ' + CONVERT(varchar(10), @intEmployersId) + '
			AND MapJobsID = ' + CONVERT(varchar(10), @intJobId)

OPEN business_rule_cursor3
	FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue, @AdditionalClause

	WHILE @@FETCH_STATUS = 0
	BEGIN 
		SELECT @SQLStr = 	'UPDATE ' + @varTableName +  ' 
					SET ' + @ColumnName + ' = ''' + ISNULL(@CodeValue,'') + '''  '  + '
					WHERE ' + @ColumnName + ' = ''' + @DecodeValue  + '''  '  + ISNULL(@AdditionalClause,'') + @vcSqlWhere

		-- PRINT (@SQLStr)
		EXEC(@SQLStr)

		IF @@ERROR != 0
			BEGIN
				CLOSE  business_rule_cursor3
				DEALLOCATE business_rule_cursor3

				CLOSE  business_rule_cursor2
				DEALLOCATE business_rule_cursor2

				SET @iErrNo = 3

				GOTO ERRORHANDLER
			END

		FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue,@AdditionalClause
	END

CLOSE  business_rule_cursor3
DEALLOCATE business_rule_cursor3


SET @vcSqlUpdate = ''
SET @vcSqlSet = ''
SET @SQLStr = ''
SET @iErrNo = 0
SET @vcSqlWhere = 	' WHERE MapEmployersID = ' + CONVERT(varchar(10), @intEmployersId) + '
			AND MapJobsID = ' + CONVERT(varchar(10), @intJobId)

OPEN business_rule_cursor2
	FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

	SET @vcSqlUpdate = 'UPDATE ' + @varTableName + ' SET ' 

-- print @vcSqlUpdate
	WHILE @@FETCH_STATUS = 0

	BEGIN 
		SET 	@CurColumn = 	@ColumnName
		SET 	@vcSqlSet = @vcSqlSet + @ColumnName + ' = CASE ' + @ColumnName + ' WHEN ''' + @DecodeValue + ''' THEN ''' + ISNULL(@CodeValue,'') + ''''
-- print @vcSqlSet
		FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

		WHILE @CurColumn = @ColumnName AND @@FETCH_STATUS = 0
		BEGIN

			SET 	@vcSqlSet = @vcSqlSet +  ' WHEN ''' + @DecodeValue + ''' THEN ''' + ISNULL(@CodeValue, '') + ''''
-- print @vcSqlSet
			FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue
		END

		-- Next Column
		IF @CurColumn != @ColumnName
			BEGIN
				SET @vcSqlSet = @vcSqlSet + ' ELSE ' + @CurColumn + ' END'

				IF LEN(@vcSqlSet) > 1
					BEGIN
						SET @SQLStr = @vcSqlUpdate + @vcSqlSet + @vcSqlWhere
	
						-- PRINT (@SQLStr)
						EXEC(@SQLStr)

						-- Reinitialize parameters
						SET @vcSqlSet = ''
						SET @SQLStr = ''
						SET @iErrNo = 0
						
						IF @@ERROR != 0
							BEGIN
								CLOSE  business_rule_cursor2
								DEALLOCATE business_rule_cursor2

								SET @iErrNo = 2

								GOTO ERRORHANDLER
							END
					END
			END
	END

--print @vcSqlSet

	IF LEN(@vcSqlUpdate) > 1
		BEGIN
			SET @vcSqlSet = @vcSqlSet + ' ELSE ' + @CurColumn + ' END'
			SET @SQLStr = @vcSqlUpdate + @vcSqlSet + @vcSqlWhere
	
			-- PRINT @SQLStr
			EXEC(@SQLStr)

			IF @@ERROR != 0
				BEGIN
					CLOSE  business_rule_cursor2
					DEALLOCATE business_rule_cursor2

					CLOSE  business_rule_cursor3
					DEALLOCATE business_rule_cursor3

					SET @iErrNo = 2

					GOTO ERRORHANDLER
				END
		END

CLOSE  business_rule_cursor2
DEALLOCATE business_rule_cursor2

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrnO
			WHEN 1 THEN 'sp_Conversion_Reverse :: Cannot update values for business rule 1 using ' + char(13) + @SQLStr

			WHEN 2 THEN 'sp_Conversion_Reverse :: Cannot update values for business rule 2 using ' + char(13) + @SQLStr

			WHEN 3 THEN 'sp_Conversion_Reverse :: Cannot update values for business rule 3 using ' + char(13) + @SQLStr
			
			ELSE 'sp_Conversion_Reverse :: Encounter unknown error.'
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

