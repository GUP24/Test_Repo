SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_CharToUpper    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_CharToUpper]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_CharToUpper]
GO



CREATE procedure [dbo].[sp_br_CharToUpper](@intEmployersId int,
					     	@intJobsId int,
					     	@varTableName varchar(255),
					     	@varFieldName varchar(255))
						
/******************************************************************
Purpose :   Change the Case to Upper for the Field in Question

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
			UPPER([' + @varFieldName + ']) ' + 
		' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) + 
			' AND mapJobsID = ' + CAST(@intJobsID as varchar) -- +
			-- ' AND [' + @varFieldName + '] IS NOT NULL AND LEN([' + @varFieldName + ']) = 11'
			

--print @varSQL		
EXEC(@varSQL)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

