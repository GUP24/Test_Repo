SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_ReplaceField    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_ReplaceField_For_Job]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_ReplaceField_For_Job]
GO




CREATE procedure [dbo].[sp_br_ReplaceField_For_Job]
							(
					     	@intJobsId 		int,
					     	@varTableName 	varchar(255),
					     	@varFieldName 	varchar(255),
					     	@varFindStr 	varchar(255),
					     	@varReplaceStr 	varchar(255)
					     	)
						
/******************************************************************
Purpose :   UPDATE's the field to the length of data specified if it is longer than that length

Inputs  :   JobID
			The Table to be affected
			The Field that will be Changed
				
Returns :   None
*******************************************************************/

AS


DECLARE @varSQL		varchar(2000)

SET NOCOUNT ON

IF @varReplaceStr IS NULL
	SET @varReplaceStr = ''
	

SET @varSQL = 'UPDATE [' + @varTableName + ']' +
		' SET [' + @varFieldName + '] =	REPLACE([' + @varFieldName + '],''' + @varFindStr + ''',''' + @varReplaceStr + ''') ' + 
		' WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +
			' AND [' + @varFieldName + '] IS NOT NULL'
			

--print @varSQL		
EXEC(@varSQL)



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

