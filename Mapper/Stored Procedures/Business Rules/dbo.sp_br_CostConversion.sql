SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_CostConversion    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_CostConversion]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_CostConversion]
GO


CREATE procedure [dbo].[sp_br_CostConversion](@intEmployersId int,
					     	@intJobsId int,
					     	@varTableName varchar(255),
					     	@varFieldName varchar(255))
						
/******************************************************************
Purpose :   Convert the PayPeriodCost to If the Sign is Neg or Pos, we 
		will convert the right most char

Inputs  :   	EmployersID
		JobID
		The Table to be affected
		The Field that will be Changed
				
Returns :   	None
*******************************************************************/

AS


DECLARE @varSQL		varchar(2000)

SET NOCOUNT ON

SET @varSQL = 'UPDATE [' + @varTableName + ']' +
		' SET [' + @varFieldName + '] = 
			LEFT([' + @varFieldName + '],LEN([' + @varFieldName + '])-1) + 
				CASE RIGHT([' + @varFieldName + '],1)
					WHEN ''0'' THEN ''{''
					WHEN ''1'' THEN ''A''
					WHEN ''2'' THEN ''B''
					WHEN ''3'' THEN ''C''
					WHEN ''4'' THEN ''D''
					WHEN ''5'' THEN ''E''
					WHEN ''6'' THEN ''F''
					WHEN ''7'' THEN ''G''
					WHEN ''8'' THEN ''H''
					WHEN ''9'' THEN ''I''
					ELSE [' + @varFieldName + ']
					END	
		WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) + 
			' AND mapJobsID = ' + CAST(@intJobsID as varchar) +
			' AND [' + @varFieldName + '] IS NOT NULL ' +
			' AND CHARINDEX(''-'',[' + @varFieldName + '],1) = 0'
			

--print @varSQL		
EXEC(@varSQL)


SET @varSQL = 'UPDATE [' + @varTableName + ']' +
		' SET [' + @varFieldName + '] = 
			LEFT([' + @varFieldName + '],LEN([' + @varFieldName + '])-1) + 
				CASE RIGHT([' + @varFieldName + '],1)
					WHEN ''0'' THEN ''}''
					WHEN ''1'' THEN ''J''
					WHEN ''2'' THEN ''K''
					WHEN ''3'' THEN ''L''
					WHEN ''4'' THEN ''M''
					WHEN ''5'' THEN ''N''
					WHEN ''6'' THEN ''O''
					WHEN ''7'' THEN ''P''
					WHEN ''8'' THEN ''Q''
					WHEN ''9'' THEN ''R''
					ELSE [' + @varFieldName + ']
					END	
		WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) + 
			' AND mapJobsID = ' + CAST(@intJobsID as varchar) +
			' AND [' + @varFieldName + '] IS NOT NULL ' +
			' AND CHARINDEX(''-'',[' + @varFieldName + '],1) = 1'
			

--print @varSQL		
EXEC(@varSQL)




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

