CREATE PROCEDURE stage.sp_br_DataIO_ChangeDateFormat_For_Job
							(
							@intJobID 		int,
					     	@varTableName 	varchar(255),
					     	@varFieldName 	varchar(255),
					     	@intCONVERTCode	int
					     	)
						
/******************************************************************
Purpose :   Modify the date format of a field

Inputs  :   JobID
			Table Name - of the table affected
			Field Name - of the field affected			
			intCONVERTCode	- use standard Date Convert codes or one of the following:
				999	= mmddyyyy
		
Returns :   None

Authors	:	Bobby Viall			10/19/2010

History	:	

Notes	:

*******************************************************************/

AS


DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @varSQL			varchar(2000)

DECLARE @varStoredProc	varchar(200)
DECLARE @varLogMsg		varchar(500)

SET NOCOUNT ON


SET @varLogMsg = 'Case: Update field with supplied date format'

SELECT @varSQL	= CASE @intCONVERTCode
					WHEN	999 THEN	-- mmddccyy
									'	UPDATE [' + @varTableName + ']' +
									'	SET	[' + @varFieldName + ']		=	SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 1, 2) + 
																			SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 4, 2) + 
																			SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 7, 4)' +
									'	WHERE	mapJobID = ' + CAST(@intJobID as varchar) +
									'		AND (	[' + @varFieldName + '] IS NOT NULL 
												OR	LTRIM(RTRIM(LEN([' + @varFieldName + ']))) > 0	)' +
									'		AND ISDATE([' + @varFieldName + ']) = 1'
					WHEN	1000 THEN	-- mm/dd/ccyy hh:mm:ss (24h)
									'	UPDATE	[' + @varTableName + ']' +
									'	SET 	[' + @varFieldName + '] = 
											CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101) + '' '' + 
											CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),108)' +
									'	WHERE	mapJobID = ' + CAST(@intJobID as varchar) +
									'		AND [' + @varFieldName + '] IS NOT NULL ' +
									'		AND ISDATE([' + @varFieldName + ']) = 1'
					ELSE 
									'	UPDATE	[' + @varTableName + ']' +
									'	SET		[' + @varFieldName + '] = 
												CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),' + CAST(@intCONVERTCode as varchar) + ')' +
									'	WHERE	mapJobID = ' + CAST(@intJobID as varchar) +
									'		AND [' + @varFieldName + '] IS NOT NULL' +
									'		AND ISDATE([' + @varFieldName + ']) = 1'
				END

--print @varSQL		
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
