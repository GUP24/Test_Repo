SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_LogLoadSF    Script Date: 4/5/2002 10:25:44 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_LogLoadSF]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_LogLoadSF]
GO


CREATE procedure [dbo].[sp_LogLoadSF] (@MapFileLoadLogID int,
			       @SFFlag int)

/******************************************************************
Purpose :   	This will Log the Load upon Completion
		
Inputs  :   	The LoadID that is retured from the previous Proc
		Success / Fail Flag
			0 = Fail
			1 = Success
		
Returns :   	None
*******************************************************************/

AS

DECLARE @sql_stmt nvarchar(500)
DECLARE @dteCompleteDateTime	smalldatetime

SET NOCOUNT ON

SET @dteCompleteDateTime = GetDate()

SELECT @sql_stmt = 'UPDATE MapFileLoadLog SET LoadSuccess = ' + CAST(@SFFlag as VARCHAR) + 
			', CompletedDateTime = ''' + CAST(@dteCompleteDateTime as VARCHAR) +
		   ''' WHERE MapFileLoadLogID = ' + CAST(@MapFileLoadLogID as VARCHAR)
--print(@sql_stmt)
exec (@sql_stmt)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

