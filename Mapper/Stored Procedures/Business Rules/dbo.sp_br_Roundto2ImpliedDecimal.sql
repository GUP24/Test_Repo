SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_Roundto2ImpliedDecimal    Script Date: 4/5/2002 10:25:31 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_Roundto2ImpliedDecimal]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_Roundto2ImpliedDecimal]
GO



CREATE procedure [dbo].[sp_br_Roundto2ImpliedDecimal](@intEmployersId int,
					     	@intJobsId int,
					     	@varTableName varchar(255),
					     	@varFieldName varchar(255))
						
/******************************************************************
Purpose :   Round the Field to 2 Decimal, Imply the Decimal by mult by 100 cast to int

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
			CAST (CAST(CAST([' + @varFieldName + '] as decimal(18,2)) * 100 as int) as varchar) ' + 
		' WHERE mapEmployersID = ' + CAST(@intEmployersID as varchar) + 
			' AND mapJobsID = ' + CAST(@intJobsID as varchar) +
			' AND [' + @varFieldName + '] IS NOT NULL'
			

--print @varSQL		
EXEC(@varSQL)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

