SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_CostConversionReverse    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_CostConversionReverse]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_CostConversionReverse]
GO


CREATE procedure [dbo].[sp_br_CostConversionReverse](	@intEmployersId int,
														@intJobsId 		int,
														@varTableName 	varchar(255),
														@varFieldName 	varchar(255))
						
/******************************************************************
Purpose :   Convert the PayPeriodCost to If the Sign is Neg or Pos, we 
			will convert the right most char

Inputs  :   EmployersID
			JobID
			The Table to be affected
			The Field that will be Changed
				
Returns :   None
*******************************************************************/

AS


DECLARE @varSQL		varchar(2000)

SET NOCOUNT ON

SET @varSQL = 
	'
	UPDATE 	[' + @varTableName + ']
	SET 	[' + @varFieldName + '] = 
			LEFT([' + @varFieldName + '], LEN([' + @varFieldName + ']) - 1) + 
				CASE RIGHT([' + @varFieldName + '], 1)
					WHEN ''{'' THEN ''0''
					WHEN ''A'' THEN ''1''
					WHEN ''B'' THEN ''2''
					WHEN ''C'' THEN ''3''
					WHEN ''D'' THEN ''4''
					WHEN ''E'' THEN ''5''
					WHEN ''F'' THEN ''6''
					WHEN ''G'' THEN ''7''
					WHEN ''H'' THEN ''8''
					WHEN ''I'' THEN ''9''
					ELSE [' + @varFieldName + ']
				END	
	WHERE 	mapEmployersID = ' + CAST(@intEmployersID as varchar) + ' 
	AND 	mapJobsID = ' + CAST(@intJobsID as varchar) + ' 
	AND 	[' + @varFieldName + '] IS NOT NULL
	AND		RIGHT([' + @varFieldName + '], 1) IN (''{'',''A'',''B'',''C'',''D'',''E'',''F'',''G'',''H'',''I'')
	'
			

--print @varSQL		
EXEC(@varSQL)


SET @varSQL = 
	'
	UPDATE 	[' + @varTableName + ']
	SET 	[' + @varFieldName + '] = ''-'' +
			LEFT([' + @varFieldName + '], LEN([' + @varFieldName + ']) - 1) + 
				CASE RIGHT([' + @varFieldName + '], 1)
					WHEN ''}'' THEN ''0''
					WHEN ''J'' THEN ''1''
					WHEN ''K'' THEN ''2''
					WHEN ''L'' THEN ''3''
					WHEN ''M'' THEN ''4''
					WHEN ''N'' THEN ''5''
					WHEN ''O'' THEN ''6''
					WHEN ''P'' THEN ''7''
					WHEN ''Q'' THEN ''8''
					WHEN ''R'' THEN ''9''
					ELSE [' + @varFieldName + ']
				END	
	WHERE 	mapEmployersID = ' + CAST(@intEmployersID as varchar) + '
	AND 	mapJobsID = ' + CAST(@intJobsID as varchar) + ' 
	AND 	[' + @varFieldName + '] IS NOT NULL
	AND		RIGHT([' + @varFieldName + '], 1) IN (''}'',''J'',''K'',''L'',''M'',''N'',''O'',''P'',''Q'',''R'')
	'
			

--print @varSQL		
EXEC(@varSQL)




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

