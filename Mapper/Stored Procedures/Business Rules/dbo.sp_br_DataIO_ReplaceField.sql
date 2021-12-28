CREATE procedure stage.sp_br_DataIO_ReplaceField 
						(
							@intClientID		int,  
							@intJobID			int,  
							@varTableName		varchar(255),  
							@varFieldName		varchar(255),  
							@varFindStr			varchar(255),  
							@varReplaceStr		varchar(255),
							@intPrintSQLOnly	int = 0
						)  
        
/****************************************************************** 
Purpose :   This procedure will replace a field's value with the given value

Inputs  :   ClientID
			JobID
			The table affected
			The field affected
			The value to be replaced
			The new value
		
Returns :   None

Authors	:	Bobby Viall			10/26/2010

History	:	

Notes	:

*******************************************************************/  
  
AS  
  
  
DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @varSQL				varchar(2000)

DECLARE @varStoredProc		varchar(200)
DECLARE @varLogMsg			varchar(500)


SET @varLogMsg = 'sp_br_DataIO_Seg_ReplaceField: SQL Replace()'
  
IF @varReplaceStr IS NULL  
	SET @varReplaceStr = ''  
   
  
SET @varSQL		= '	UPDATE	[' + @varTableName + ']' +  
				'	SET		[' + @varFieldName + ']	= REPLACE([' + @varFieldName + '],''' + @varFindStr + ''',''' + @varReplaceStr + ''') ' +   
				'	WHERE	mapClientID				= ' + CAST(@intClientID as varchar) +   
				'		AND	mapJobID				= ' + CAST(@intJobID as varchar) +  
				'		AND	[' + @varFieldName + ']	IS NOT NULL	'  
     

IF(@intPrintSQLOnly = 1)
	PRINT (@varSQL)
ELSE
	EXEC(@varSQL)
							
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
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
