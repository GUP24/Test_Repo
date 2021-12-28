SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_RoundToWholeNumber    Script Date: 4/5/2002 10:25:31 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_RoundToWholeNumber]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_RoundToWholeNumber]
GO



CREATE procedure [dbo].[sp_br_RoundToWholeNumber]
							(
							@intEmployersId int,
					     	@intJobsId int,
					     	@varTableName varchar(255),
					     	@varFieldName varchar(255)
					     	)
						
/******************************************************************
Purpose :   Round the Field to a whole number w/o decimal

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
			CAST (CAST(CAST([' + @varFieldName + '] AS decimal(18, 2)) AS int) AS varchar) 
	WHERE 	mapEmployersID = ' + CAST(@intEmployersID as varchar) + ' 
	AND 	mapJobsID = ' + CAST(@intJobsID as varchar) + ' 
	AND 	[' + @varFieldName + '] IS NOT NULL
	'
			

--print @varSQL		
EXEC(@varSQL)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

