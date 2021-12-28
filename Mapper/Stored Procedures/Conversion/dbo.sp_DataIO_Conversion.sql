create procedure stage.sp_DataIO_Conversion(	@intClientID	int, 
				      								@intJobID 		int,  
													@intJobRunLogID	int,
				  									@varTableName 	varchar(255))
				  	
/******************************************************************
Purpose :   This will process the following conversions on the Data
			1.  Insert Constants
			2.  Convert one value to another
			3.  Convert one value to another based on other criteria
		
Inputs  :   ClientID
			JobID
			JobRunLogID
			The table to execute the changes on
		
Returns :   None

Author	:	Bobby Viall			03/10/2011	

History	:	
*******************************************************************/

AS

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varStoredProc		varchar(200)
DECLARE @varLogMsg			varchar(200)

DECLARE @ColumnName 		varchar(255)
DECLARE	@CodeValue 			varchar(255)
DECLARE	@DecodeValue 		varchar(255)
DECLARE	@AdditionalClause 	varchar(500)
DECLARE @SQLStr				varchar(8000)
DECLARE @CurColumn			varchar(255)
DECLARE @intFlag			int

SET @varStoredProc = 'sp_DataIO_Conversion'


SET @varLogMsg = 'Declare cursors for updates'

DECLARE business_rule_cursor1 CURSOR FAST_FORWARD FOR 	--Constants update
	SELECT 	ltrim(rtrim(ColumnName)),
			ltrim(rtrim(CodeValue)),
			ltrim(rtrim(DecodeValue))
	FROM 	Conversion
	WHERE	TableName	= @varTableName
		AND	MethodType	= 0		
		AND MapJobsID	= @intJobId 

DECLARE business_rule_cursor2 CURSOR FAST_FORWARD FOR 	--Code value update
	SELECT 	ltrim(rtrim(ColumnName)),
			ltrim(rtrim(CodeValue)),
			ltrim(rtrim(DecodeValue))
	FROM 	Conversion
	WHERE 	TableName	= @varTableName
		AND	MethodType	= 1
		AND MapJobsID	= @intJobId 
	ORDER BY ColumnName

DECLARE business_rule_cursor3 CURSOR FAST_FORWARD FOR 	--Additional Clause update
	SELECT 	ltrim(rtrim(ColumnName)),
			ltrim(rtrim(CodeValue)),
			ltrim(rtrim(DecodeValue)),
			ltrim(rtrim(AdditionalClause))
	FROM 	Conversion
	WHERE 	TableName	= @varTableName
		AND	MethodType	= 2		
		AND MapJobsID	= @intJobId 

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

SET NOCOUNT ON


SET @varLogMsg = 'OPEN business_rule_cursor1'

OPEN business_rule_cursor1
	FETCH NEXT FROM business_rule_cursor1 into  @ColumnName, @CodeValue, @DecodeValue

	SELECT @SQLStr = 'UPDATE ' + @varTableName + ' SET ' 
	
	SET @intFlag = 0
	
	WHILE @@FETCH_STATUS = 0
		BEGIN 
			SET @intFlag = 1

			SELECT @SQLStr = @SQLStr + '[' + @ColumnName + '] = '''  + ISNULL(@DecodeValue,'') + ''''

			FETCH NEXT FROM business_rule_cursor1 into  @ColumnName, @CodeValue, @DecodeValue

			IF @@FETCH_STATUS = 0 
				BEGIN
					SELECT @SQLStr = @SQLStr + ' , '
				END
		END
	
	IF @intFlag = 1
		BEGIN
			SET @SQLStr = @SQLStr + ' WHERE mapJobID = ' + CAST(@intJobID as varchar)
			--print (@SQLStr)
			exec(@SQLStr)
		END

CLOSE  business_rule_cursor1
DEALLOCATE business_rule_cursor1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


SET @varLogMsg = 'OPEN business_rule_cursor2'

OPEN business_rule_cursor2
	FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

	SELECT 	@SQLStr = 'UPDATE ' + @varTableName + ' SET ' 
	
	SET @intFlag = 0
	
	WHILE @@FETCH_STATUS = 0
		BEGIN 
			SET @intFlag = 1

			SELECT 	@CurColumn = 	@ColumnName

			SELECT 	@SQLStr = @SQLStr + '[' + @ColumnName + '] = CASE [' + @ColumnName + ']' +
				' WHEN ''' + @CodeValue + ''' THEN ''' + ISNULL(@DecodeValue,'') + ''''

			FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue

			WHILE @CurColumn = @ColumnName AND @@FETCH_STATUS = 0
				BEGIN

					SELECT 	@SQLStr = @SQLStr +  ' WHEN ''' + @CodeValue + ''' THEN ''' + ISNULL(@DecodeValue,'') + '''' 
									--' WHEN ' + @CodeValue + ' THEN ' + @DecodeValue

					FETCH NEXT FROM business_rule_cursor2 into  @ColumnName, @CodeValue, @DecodeValue
				END

			IF @@FETCH_STATUS = 0 
				BEGIN
					SELECT @SQLStr = @SQLStr + ' ELSE [' + @CurColumn + '] END , '
				END
		END

	SELECT @SQLStr = @SQLStr + ' ELSE [' + @CurColumn + '] END'
	
	IF @intFlag = 1
		BEGIN
			SET @SQLStr = @SQLStr + ' WHERE mapJobID = ' + CAST(@intJobID as varchar)
			--Print (@SQLStr)
			exec(@SQLStr)
		END

CLOSE  business_rule_cursor2
DEALLOCATE business_rule_cursor2

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


SET @varLogMsg = 'OPEN business_rule_cursor3'

OPEN business_rule_cursor3
	FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue, @AdditionalClause

	WHILE @@FETCH_STATUS = 0
		BEGIN 
			SELECT @SQLStr = 'UPDATE ' + @varTableName +
					 ' SET [' + @ColumnName + '] = ''' + ISNULL(@DecodeValue,'') + '''  '  + 
					 'WHERE [' + @ColumnName + '] = ''' + @CodeValue  + '''  '  + ISNULL(@AdditionalClause,'') 
			SET @SQLStr = @SQLStr + ' AND mapJobID = ' + CAST(@intJobID as varchar)	
			--print (@SQLStr)
			exec (@SQLStr)
			
			FETCH NEXT FROM business_rule_cursor3 into  @ColumnName, @CodeValue, @DecodeValue,@AdditionalClause
		END

CLOSE  business_rule_cursor3
DEALLOCATE business_rule_cursor3

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at: ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
