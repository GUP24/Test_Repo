   
if exists (select * from sysobjects where id = object_id(N'[dbo].[RollOver_BulkMove_GetSetMaxDual]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_BulkMove_GetSetMaxDual]
GO


/******************************************************************
Purpose :	This Proc will get the current max value from dual
			and then increment the value in dual.

Inputs  :   None 
		
Returns :   @UpdateNumber

Authors	:	Bobby Viall			06/19/2007

*******************************************************************/


CREATE PROCEDURE dbo.RollOver_BulkMove_GetSetMaxDual (@UpdateNumber AS money OUTPUT)

AS 

    BEGIN TRANSACTION
		
		SELECT  @UpdateNumber = max(dual) + 0.0001 
		FROM dual

		UPDATE dual 
		SET dual = @UpdateNumber
	
	COMMIT TRANSACTION
	
RETURN (@UpdateNumber)
	
GO