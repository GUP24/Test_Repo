
CREATE procedure [stage].[sp_br_DataIO_RoundToWholeNumber]
							(
							@intClientID int,
					     	@intJobID int,
					     	@varTableName varchar(255),
					     	@varFieldName varchar(255)
					     	)
						
/******************************************************************
Purpose :   Round the Field to a whole number w/o decimal

Inputs  :   ClientID
			JobID
			The Table to be affected
			The Field that will be changed
				
Returns :   None

Authors	:	Bobby Viall			03/10/2011	

History	:	

*******************************************************************/

AS


DECLARE @varSQL		varchar(2000)

SET NOCOUNT ON

SET @varSQL = 
	'
	UPDATE 	[' + @varTableName + ']
	SET 	[' + @varFieldName + '] = 
			CAST (CAST(CAST([' + @varFieldName + '] AS decimal(18, 2)) AS int) AS varchar) 
	WHERE 	mapClientID = ' + CAST(@intClientID as varchar) + ' 
		AND	mapJobID = ' + CAST(@intJobID as varchar) + ' 
		AND	[' + @varFieldName + '] IS NOT NULL
	'			

--print @varSQL		
EXEC(@varSQL)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


EXEC	dba.StageToDBO

GO

