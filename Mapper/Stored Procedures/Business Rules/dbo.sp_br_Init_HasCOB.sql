SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_Init_HasCOB    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_Init_HasCOB]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_Init_HasCOB]
GO

CREATE procedure [dbo].[sp_br_Init_HasCOB]
	@intEmployersId 	int,
	@intJobsId 		int,
	@varTableName 	varchar(255),
	@varFieldName 		varchar(255),
	@cCONVERTCode 	char(1)
						
/******************************************************************
Purpose :   Modify the HasCOB Field value

Inputs  :   	EmployersID
		JobID
		The Table to be affected
		The Field that will be Changed
		Convert Code
				
Returns :   	None
*******************************************************************/

AS

DECLARE @varSQL	varchar(2000)

SET NOCOUNT ON

SET @varSQL = 'UPDATE 	[' + @varTableName + ']' + '
		SET 		[' + @varFieldName + '] = ''' + @cCONVERTCode + '''
		WHERE 	mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
		AND 		mapJobsID = ' + CAST(@intJobsID AS varchar) + '
		AND 		[' + @varFieldName + '] IS NULL'

-- PRINT @varSQL		
EXEC(@varSQL)

RETURN





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

