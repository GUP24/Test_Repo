SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_SSN_To_AllNumeric    Script Date: 4/5/2002 10:25:31 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_SSN_To_AllNumeric]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_SSN_To_AllNumeric]
GO



CREATE procedure [dbo].[sp_br_SSN_To_AllNumeric](@intEmployersId int,
					     	@intJobsId int,
					     	@varTableName varchar(255),
					     	@varFieldName varchar(255))
						
/******************************************************************
Purpose :   Change the SSN with Dashes to one with None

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
			SUBSTRING([' + @varFieldName + '],1,3) + SUBSTRING([' + @varFieldName + '],5,2) + SUBSTRING([' + @varFieldName + '],8,4) ' + 
		' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) + 
			' AND mapJobsID = ' + CAST(@intJobsID as varchar) +
			' AND [' + @varFieldName + '] IS NOT NULL AND LEN([' + @varFieldName + ']) = 11'
			

--print @varSQL		
EXEC(@varSQL)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

