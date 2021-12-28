SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Conversion    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Conversion_For_Job]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Conversion_For_Job]
GO


CREATE procedure [dbo].[sp_Conversion_For_Job]
						(
						@intJobsID 		int,
				  		@varTableName 	varchar(255)
				  		)
				  	
/******************************************************************
Purpose :   This will process the following conversions on the Data
			1.  Insert Constants
			2.  Convert 1 value to another
			3.  Convert 1 value to another based on other criteria
		
Inputs  : 	JobID
			The table to execute the changes on
		
Returns :   None

Authors:	Thuy Bui			06/21/2004	Modified
											Added FAST_FORWARD to cursor creation
*******************************************************************/

AS

DECLARE @ColumnName 		varchar(255)
DECLARE	@CodeValue 			varchar(255)
DECLARE	@DecodeValue 		varchar(255)
DECLARE	@AdditionalClause 	varchar(500)
DECLARE @SQLStr				varchar(8000)
DECLARE @CurColumn			varchar(255)
DECLARE @intFlag			int

DECLARE business_rule_cursor1 CURSOR FAST_FORWARD FOR 	--Constants update
SELECT 	ltrim(rtrim(ColumnName)),
		ltrim(rtrim(CodeValue)),
		ltrim(rtrim(DecodeValue))
FROM 	Conversion
WHERE	TableName	=	@varTableName
AND 	MethodType	=	0		
AND 	mapJobsID	=	@intJobsID

DECLARE business_rule_cursor2 CURSOR FAST_FORWARD FOR 	--Code value update
SELECT 	ltrim(rtrim(ColumnName)),
		ltrim(rtrim(CodeValue)),
		ltrim(rtrim(DecodeValue))
FROM 	Conversion
WHERE 	TableName	=	@varTableName
AND		MethodType	=	1
AND 	mapJobsID	=	@intJobsID 
ORDER BY 	ColumnName

DECLARE business_rule_cursor3 CURSOR FAST_FORWARD FOR 	--Additional Clause update
SELECT 	ltrim(rtrim(ColumnName)),
		ltrim(rtrim(CodeValue)),
		ltrim(rtrim(DecodeValue)),
		ltrim(rtrim(AdditionalClause))
FROM 	Conversion
WHERE 	TableName	=	@varTableName
AND		MethodType	=	2		
AND 	mapJobsID	=	@intJobsID 

SET NOCOUNT ON

OPEN business_rule_cursor1
	FETCH NEXT FROM business_rule_cursor1 into  @ColumnName, @CodeValue, @DecodeValue

	SELECT @SQLStr = 'UPDATE ' + @varTableName + ' SET ' 
	SET @intFlag = 0

	WHILE @@FETCH_STATUS = 0
	BEGIN 
		SET @intFlag = 1

		SELECT @SQLStr = @SQLStr + @ColumnName + ' = '''  + ISNULL(@DecodeValue,'') + ''''

		FETCH NEXT FROM business_rule_cursor1 into  @ColumnName, @CodeValue, @DecodeValue

		IF @@FETCH_STATUS = 0 
			BEGIN
				SELECT @SQLStr = @SQLStr + " , "
			END
	END
	
	IF @intFlag = 1
		BEGIN
			SET @SQLStr = @SQLStr + ' WHERE mapJobsID = ' + CAST(@intJobsID as varchar)
			--print (@SQLStr)
			exec(@SQLStr)
		END

CLOSE  business_rule_cursor1
DEALLOCATE business_rule_cursor1


OPEN business_rule_cursor2
	FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

	SELECT 	@SQLStr = 'UPDATE ' + @varTableName + ' SET ' 
	SET @intFlag = 0

	WHILE @@FETCH_STATUS = 0
	BEGIN 
		SET @intFlag = 1
		SELECT 	@CurColumn = 	@ColumnName
		SELECT 	@SQLStr = @SQLStr + @ColumnName + ' = CASE ' + @ColumnName +
			' WHEN ''' + @CodeValue + ''' THEN ''' + ISNULL(@DecodeValue,'') + ''''

		FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

		WHILE @CurColumn = @ColumnName AND @@FETCH_STATUS = 0
		BEGIN
			SELECT 	@SQLStr = @SQLStr +  ' WHEN ''' + @CodeValue + ''' THEN ''' + ISNULL(@DecodeValue,'') + '''' 

			FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue
		END

		IF @@FETCH_STATUS = 0 
			BEGIN
				SELECT @SQLStr = @SQLStr + ' ELSE ' + @CurColumn + ' END , '
			END
	END

	SELECT @SQLStr = @SQLStr + ' ELSE ' + @CurColumn + ' END'
	
	IF @intFlag = 1
		BEGIN
			SET @SQLStr = @SQLStr + ' WHERE mapJobsID = ' + CAST(@intJobsID as varchar)
			--Print (@SQLStr)
			exec(@SQLStr)
		END

CLOSE  business_rule_cursor2
DEALLOCATE business_rule_cursor2

OPEN business_rule_cursor3
	FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue, @AdditionalClause

	WHILE @@FETCH_STATUS = 0
	BEGIN 
		SELECT @SQLStr = 'UPDATE ' + @varTableName +
				 ' SET ' + @ColumnName + ' = ''' + ISNULL(@DecodeValue,'') + '''  '  + 
				 'WHERE ' + @ColumnName + ' = ''' + @CodeValue  + '''  '  + ISNULL(@AdditionalClause,'') 
		SET @SQLStr = @SQLStr + ' AND mapJobsID = ' + CAST(@intJobsID as varchar)	

		--print (@SQLStr)
		exec (@SQLStr)

		FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue,@AdditionalClause
	END

CLOSE  business_rule_cursor3
DEALLOCATE business_rule_cursor3

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

