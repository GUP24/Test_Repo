
CREATE procedure [stage].[sp_br_DataIO_CharToUpper](
							@intClientID int,
					     	@intJobID int,
					     	@varTableName varchar(255),
					     	@varFieldName varchar(255)	)
						
/******************************************************************
Purpose :   Change the Case to Upper for the Field in Question

Inputs  :  	ClientID
			JobID
			The Table to be affected
			The Field that will be Changed
				
Returns :  	None
*******************************************************************/

AS


DECLARE @varSQL		varchar(2000)

SET NOCOUNT ON

SET @varSQL =	'	UPDATE	[' + @varTableName + ']' +
				'	SET		[' + @varFieldName + '] = UPPER([' + @varFieldName + ']) ' + 
				'	WHERE	mapClientID = ' + CAST(@intClientID as varchar) + 
				'		AND mapJobID = ' + CAST(@intJobID as varchar)
			

--print @varSQL		
EXEC(@varSQL)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


EXEC	dba.StageToDBO

GO

