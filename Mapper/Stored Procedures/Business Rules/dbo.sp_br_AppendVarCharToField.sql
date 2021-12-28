SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_AppendVarCharToField    Script Date: 4/5/2002 10:25:29 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_AppendVarCharToField]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_AppendVarCharToField]
GO



CREATE procedure [dbo].[sp_br_AppendVarCharToField](@intEmployersId int,
					     	@intJobsId int,
					     	@varTableName varchar(255),
					     	@varFieldName varchar(255),
						@varAppend varchar(2000))
						
/******************************************************************
Purpose :   This will append a Character(s) to an existing Field in a Table

Inputs  :   	EmployersID
		JobID
		The Table to be affected
		The Field that will be Changed
		The Character(s) that will be appendend to the Field
		
Returns :   	None
*******************************************************************/

AS


DECLARE @varSQL		varchar(2000)

SET NOCOUNT ON

SET @varSQL = 'UPDATE ' + @varTableName + 
		' SET ' + @varFieldName + ' = ' + @varFieldName + ' + ' + '''' + @varAppend + 
		''' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) + 
		' AND mapJobsID = ' + CAST(@intJobsID as varchar)

EXEC(@varSQL)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

