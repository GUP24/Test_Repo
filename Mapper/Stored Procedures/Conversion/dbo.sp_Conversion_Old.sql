SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Conversion_Old    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Conversion_Old]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Conversion_Old]
GO

CREATE procedure [dbo].[sp_Conversion_Old]
	@intEmployersId 	int, 
	@intJobId 		int,
	@varTableName 	varchar(255)
				  	
/******************************************************************
Purpose :   	This will process the following conversions on the Data
		1.  Insert Constants
		2.  Convert 1 value to another
		3.  Convert 1 value to another based on other criteria
		
Inputs  :   	EmployersID
		JobID
		The table to execute the changes on
		
Returns :   	None
*******************************************************************/

AS

DECLARE @ColumnName 	varchar(255)
DECLARE @CodeValue 		varchar(255)
DECLARE @DecodeValue 	varchar(255)
DECLARE @AdditionalClause 	varchar(500)
DECLARE @SQLStr		varchar(8000)
DECLARE @CurColumn		varchar(255)
DECLARE @vcSqlUpdate	varchar(255)
DECLARE @vcSqlSet		varchar(7645)
DECLARE @vcMsg		varchar(255)
DECLARE @vcSqlWhere	varchar(255)

DECLARE @iErrNo		int

SET @vcSqlWhere = 	' WHERE MapEmployersID = ' + CONVERT(varchar(10), @intEmployersId) + '
			AND MapJobsID = ' + CONVERT(varchar(10), @intJobId)

DECLARE business_rule_cursor1 CURSOR FOR 	--Constants update
	SELECT 	ltrim(rtrim(ColumnName)),
			ltrim(rtrim(CodeValue)),
			ltrim(rtrim(DecodeValue))
	FROM 		Conversion
	WHERE	TableName = @varTableName
	AND 		MethodType = 0		
	AND 		MapEmployersID = @intEmployersId
	AND 		MapJobsID = @intJobId 

DECLARE business_rule_cursor2 CURSOR FOR 	--Code value update
	SELECT 	ltrim(rtrim(ColumnName)),
			ltrim(rtrim(CodeValue)),
			ltrim(rtrim(DecodeValue))
	FROM 		Conversion
	WHERE 	TableName = @varTableName
	AND		MethodType = 1
	AND 		MapEmployersID = @intEmployersId
	AND 		MapJobsID = @intJobId 

	ORDER BY 	ColumnName

DECLARE business_rule_cursor3 CURSOR FOR 	--Additional Clause update
	SELECT 	ltrim(rtrim(ColumnName)),
			ltrim(rtrim(CodeValue)),
			ltrim(rtrim(DecodeValue)),
			ltrim(rtrim(AdditionalClause))
	FROM 		Conversion
	WHERE 	TableName = @varTableName
	AND		MethodType = 2		
	AND 		MapEmployersID = @intEmployersId
	AND 		MapJobsID = @intJobId 

SET NOCOUNT ON

SET @vcSqlUpdate = ''
SET @vcSqlSet = ''
SET @SQLStr = ''
SET @iErrNo = 0

OPEN business_rule_cursor1
	FETCH NEXT FROM business_rule_cursor1 into  @ColumnName, @CodeValue, @DecodeValue

	SET @vcSqlUpdate = 'UPDATE ' + @varTableName + ' SET ' 

	WHILE @@FETCH_STATUS = 0
	BEGIN 
		SET @vcSqlSet = @vcSqlSet + @ColumnName + ' = '''  + ISNULL(@DecodeValue, '') + ''''

		FETCH NEXT FROM business_rule_cursor1 into  @ColumnName, @CodeValue, @DecodeValue

		IF @@FETCH_STATUS = 0 
			SET @vcSqlSet = @vcSqlSet + ', '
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

OPEN business_rule_cursor2

	FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

	SET 	@vcSqlUpdate = 'UPDATE ' + @varTableName + ' SET ' 
-- print @vcSqlUpdate
	WHILE @@FETCH_STATUS = 0
	BEGIN 
		SET 	@CurColumn = 	@ColumnName
		SET 	@vcSqlSet = @vcSqlSet + @ColumnName + ' = CASE ' + @ColumnName +
			' WHEN ''' + @CodeValue + ''' THEN ''' + ISNULL(@DecodeValue,'') + ''''
-- print @vcSqlSet
		FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

		WHILE @CurColumn = @ColumnName AND @@FETCH_STATUS = 0
		BEGIN

			SET 	@vcSqlSet = @vcSqlSet +  ' WHEN ''' + @CodeValue + ''' THEN ''' + ISNULL(@DecodeValue, '') + ''''
							--' WHEN ' + @CodeValue + ' THEN ' + @DecodeValue
-- print @vcSqlSet
			FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue
		END

		IF @@FETCH_STATUS = 0 
		BEGIN
			SET @vcSqlSet = @vcSqlSet + ' ELSE ' + @CurColumn + ' END , '
			--PRINT '@@FETCH_STATUS = 0 ' + @vcSqlSet
		END
	END
--print @vcSqlSet

	IF LEN(@vcSqlSet) > 1
		BEGIN
			SET @vcSqlSet = @vcSqlSet + ' ELSE ' + @CurColumn + ' END'
			SET @SQLStr = @vcSqlUpdate + @vcSqlSet + @vcSqlWhere

			-- PRINT (@SQLStr)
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
		SELECT @SQLStr = 	'UPDATE ' + @varTableName + '
				 	SET ' + @ColumnName + ' = ''' + ISNULL(@DecodeValue,'') + '''  
				 	WHERE ' + @ColumnName + ' = ''' + @CodeValue  + '''  '  + ISNULL(@AdditionalClause, '') + @vcSqlWhere

		-- PRINT (@SQLStr)
		EXEC(@SQLStr)

		IF @@ERROR != 0
			BEGIN
				CLOSE  business_rule_cursor3
				DEALLOCATE business_rule_cursor3

				SET @iErrNo = 3

				GOTO ERRORHANDLER
			END

		FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue,@AdditionalClause
	END

CLOSE  business_rule_cursor3
DEALLOCATE business_rule_cursor3

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrnO
			WHEN 1 THEN 'sp_Conversion :: Cannot update values for business rule 1 using ' + char(13) + @SQLStr

			WHEN 2 THEN 'sp_Conversion :: Cannot update values for business rule 2 using ' + char(13) + @SQLStr

			WHEN 3 THEN 'sp_Conversion :: Cannot update values for business rule 3 using ' + char(13) + @SQLStr
			
			ELSE 'sp_Conversion :: Encounter unknown error.'
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN













GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

