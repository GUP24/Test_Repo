SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_Roundto2Decimal    Script Date: 4/5/2002 10:25:31 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_Roundto2Decimal]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_Roundto2Decimal]
GO


CREATE procedure [dbo].[sp_br_Roundto2Decimal]
							(
							@intEmployersId 	int,
					     	@intJobsId 			int,
					     	@varTableName 		varchar(255),
					     	@varFieldName 		varchar(255),
					     	@intMaxLength 		int = 15,
					     	@intDollarPrexix	int = 0
					     	)
						
/******************************************************************
Purpose :   Round the Field to 2 Decimal, Imply the Decimal by mult by 100 cast to int

Inputs  :   EmployersID
			JobID
			The Table to be affected
			The Field that will be Changed
				
Returns :   None
*******************************************************************/

AS


DECLARE @varSQL		varchar(2000)
DECLARE @cDollar	varchar(1)		--must be varchar, so setting to empty string works - otherwise will insert space


SET NOCOUNT ON


SET @cDollar = ''

IF @intDollarPrexix != 0
	SET @cDollar = '$'

SET @varSQL = 
	'
	UPDATE 	[' + @varTableName + ']' + ' 
	SET 	[' + @varFieldName + '] = ' + '''' + @cDollar + ''' + ' + 'LTRIM(RTRIM(STR([' + @varFieldName + '], ' + CAST(@intMaxLength as varchar) + ', 2))) ' + ' 
	WHERE 	mapEmployersID = ' + CAST(@intEmployersID as varchar) + ' 
	AND 	mapJobsID = ' + CAST(@intJobsID as varchar) + ' 
	AND 	ISNUMERIC([' + @varFieldName + ']) = 1
	'
			

--print @varSQL		
EXEC(@varSQL)



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

