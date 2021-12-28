SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_ChangeDateFormat    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_ChangeDateFormat_For_Job]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_ChangeDateFormat_For_Job]
GO



CREATE procedure [dbo].[sp_br_ChangeDateFormat_For_Job]
							(
							@intJobsId 		int,
					     	@varTableName 	varchar(255),
					     	@varFieldName 	varchar(255),
					     	@intCONVERTCode	int
					     	)
						
/******************************************************************
Purpose :   Modify the Date Format of a Field in a Column

Inputs  :   	EmployersID
		JobID
		The Table to be affected
		The Field that will be Changed
		
		intCONVERTCode	--Use standard Date Convert Codes or one of the following
			999	mmddyyyy
				
Returns :   	None
*******************************************************************/

AS


DECLARE @varSQL		varchar(2000)

SET NOCOUNT ON

SELECT @varSQL = CASE @intCONVERTCode
		WHEN	999 THEN	-- mmddccyy
					'UPDATE [' + @varTableName + ']' +
					' SET [' + @varFieldName + '] = 
						SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 1, 2) + 
						SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 4, 2) + 
						SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 7, 4)' +
					' WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +
						' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +
						' AND ISDATE([' + @varFieldName + ']) = 1'
		WHEN	1000 THEN	-- mm/dd/ccyy hh:mm:ss (24h)
								'UPDATE	[' + @varTableName + ']
								SET 	[' + @varFieldName + '] = 
										CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101) + '' '' + 
										CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),108)
								WHERE mapJobsID = ' + CAST(@intJobsID as varchar) + '
								AND [' + @varFieldName + '] IS NOT NULL
								AND ISDATE([' + @varFieldName + ']) = 1'
		ELSE 
					'UPDATE [' + @varTableName + ']' +
					' SET [' + @varFieldName + '] = 
						CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),' + CAST(@intCONVERTCode as varchar) + ')' +
					' WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +
						' AND [' + @varFieldName + '] IS NOT NULL' +
						' AND ISDATE([' + @varFieldName + ']) = 1'
		END


--print @varSQL		
EXEC(@varSQL)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

