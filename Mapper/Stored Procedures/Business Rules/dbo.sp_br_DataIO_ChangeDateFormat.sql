--EXEC DBA.StageToDBO


CREATE procedure [STAGE].[sp_br_DataIO_ChangeDateFormat](
							@intClientID		int,
					     	@intJobID			int,
					     	@varTableName		varchar(255),
					     	@varFieldName		varchar(255),
					     	@intCONVERTCode		int,
					     	@intPrintSQLOnly	int = 0	)
						
/******************************************************************
Purpose :   Modify the Date Format of a Field in a Column

Inputs  :   ClientID
			JobID
			The Table to be affected
			The Field that will be Changed
		
			intCONVERTCode	-- Use standard Date Convert Codes or one of the following
				101 mm/dd/ccyy
				112 ccyymmdd
				993 mmdd
				994 ccyy-mm-dd
				995 ccyymmddhhmm
				996	mm/dd/yy
				997	mmddyy
				998	mmddyyhhnnss
				999	mmddccyy
				1000 mm/dd/ccyy hh:mm:ss (24h)
				
Returns :   None

Authors	:	Bobby Viall			03/10/2011	

History	:	

*******************************************************************/

AS


DECLARE @varSQL		varchar(2000)

SET NOCOUNT ON

SELECT @varSQL = CASE @intCONVERTCode
		WHEN	993 THEN
					'UPDATE [' + @varTableName + ']' +
					' SET [' + @varFieldName + '] = 
						REPLACE(LEFT(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101),5),''/'','''')
					 WHERE mapJobID = ' + CAST(@intJobID as varchar) +
						' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +
						' AND ISDATE([' + @varFieldName + ']) = 1'	
		WHEN	994 THEN
					'UPDATE [' + @varTableName + ']' +
					' SET [' + @varFieldName + '] = 
						LEFT(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),120),10)
					 WHERE mapJobID = ' + CAST(@intJobID as varchar) +
						' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +
						' AND ISDATE([' + @varFieldName + ']) = 1'		
		WHEN 	995 THEN	-- mmddyyhhnnss
					'UPDATE [' + @varTableName + ']' +
					' SET [' + @varFieldName + '] = 
						REPLACE(CONVERT(VARCHAR, [' + @varFieldName + '], 112), ''/'', '''')
						+ REPLACE(SUBSTRING(CONVERT(VARCHAR, [' + @varFieldName + '], 113),13,5), '':'', '''')' +
					' WHERE mapJobID = ' + CAST(@intJobID as varchar) +
						' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +
						' AND ISDATE([' + @varFieldName + ']) = 1'
		WHEN	996 THEN	-- mm/dd/yy
				     	'UPDATE [' + @varTableName + ']
					SET [' + @varFieldName + '] =   
				      	   	REPLACE(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),10), ''-'', ''/'') 
				 	WHERE mapJobID = ' + CAST(@intJobID as varchar) + '
				       		AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)
						AND ISDATE([' + @varFieldName + ']) = 1'  
		WHEN	997 THEN	-- mmddyy
				     	'UPDATE [' + @varTableName + ']
					SET [' + @varFieldName + '] =   
				      	   	REPLACE(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),10), ''-'', '''') 
				 	WHERE mapJobID = ' + CAST(@intJobID as varchar) + '
				       		AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)
						AND ISDATE([' + @varFieldName + ']) = 1'  
		WHEN 	998 THEN	-- mmddyyhhnnss
					'UPDATE [' + @varTableName + ']' +
					' SET [' + @varFieldName + '] = 
						REPLACE(CONVERT(VARCHAR, [' + @varFieldName + '], 1), ''/'', '''')
						+ REPLACE(SUBSTRING(CONVERT(VARCHAR, GETDATE(), 113),13,8), '':'', '''')' +
					' WHERE mapJobID = ' + CAST(@intJobID as varchar) +
						' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +
						' AND ISDATE([' + @varFieldName + ']) = 1'
		WHEN	999 THEN	-- mmddccyy
					'UPDATE [' + @varTableName + ']' +
					' SET [' + @varFieldName + '] = 
						SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 1, 2) + 
						SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 4, 2) + 
						SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 7, 4)' +
					' WHERE mapJobID = ' + CAST(@intJobID as varchar) +
						' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +
						' AND ISDATE([' + @varFieldName + ']) = 1'
		WHEN	1000 THEN	-- mm/dd/ccyy hh:mm:ss (24h)
								'UPDATE	[' + @varTableName + ']
								SET 	[' + @varFieldName + '] = 
										CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101) + '' '' + 
										CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),108)
								WHERE mapJobID = ' + CAST(@intJobID as varchar) + '
								AND [' + @varFieldName + '] IS NOT NULL
								AND ISDATE([' + @varFieldName + ']) = 1'
		ELSE 
					'UPDATE [' + @varTableName + ']' +
					' SET [' + @varFieldName + '] = 
						CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),' + CAST(@intCONVERTCode as varchar) + ')' +
					' WHERE mapJobID = ' + CAST(@intJobID as varchar) +
						' AND [' + @varFieldName + '] IS NOT NULL' +
						' AND ISDATE([' + @varFieldName + ']) = 1'
		END

IF (@intPrintSQLOnly = 1)
	BEGIN
		PRINT (@varSQL)
	END
ELSE
	BEGIN
		EXEC (@varSQL)
	END


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


EXEC DBA.StageToDBO

GO

