SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_Chop_Field    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_Chop_Field]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_Chop_Field]
GO



CREATE procedure [dbo].[sp_br_Chop_Field](@intEmployersId int,
					     	@intJobsId int,
					     	@varTableName varchar(255),
					     	@varFieldName varchar(255),
					     	@intLength int)
						
/******************************************************************
Purpose :   UPDATE's the field to the length of data specified if it is longer than that length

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
		' SET [' + @varFieldName + '] =	SUBSTRING([' + @varFieldName + '],1,' + CAST(@intLength as varchar) + ') ' + 
		' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) + 
			' AND mapJobsID = ' + CAST(@intJobsID as varchar) +
			' AND [' + @varFieldName + '] IS NOT NULL AND LEN([' + @varFieldName + ']) > ' + CAST(@intLength as varchar)
			

--print @varSQL		
EXEC(@varSQL)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

