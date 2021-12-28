if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_auto_AddReset]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_auto_AddReset]
GO


CREATE PROCEDURE [dbo].[sp_auto_AddReset]
								(
								@intJobsID 			as int,
								@intActive			as int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will add a Process Order Step to call the Business rule for Setting the ActiveProcess = WebActive

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		04/03/2006

History:	Richard W Collins		04/03/2006		TD #1208 (BAEDI)
			
			
Notes:		

Sample:

	DECLARE @intJobsID		int
	DECLARE @intActive		int
	
	SET 	@intJobsID 		= xxx
	SET 	@intActive 		= 1
	
	EXEC sp_auto_AddReset		@intJobsID, @varSQLAND
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)

DECLARE @varLSPrefix			varchar(500)
DECLARE	@varStaticFileName		varchar(255)
DECLARE	@varStaticErrorFileName	varchar(255)
DECLARE	@varSPName				varchar(255)


/*

	DECLARE @intJobsID				int
	DECLARE @intActive 				int	

	SET 	@intJobsID 				= xx
	SET 	@intActive 				= ''

	
*/

SET NOCOUNT ON
			
										
/*************************************************************************
	Add new PO Step for Reset
*************************************************************************/

Insert Into mapProcessOrder (mapEmployersID, mapJobsID, ProcessOrder, mapFunctionsID, UsesMapFileLoadLogID, 
TableName, TableFieldName, Value, ProcessDescription, ActiveProcess, WebActive)

select top 1 mapEmployersID, mapJobsID, 99 as processorder, 2 as mapFuctionsID, 0 as UsesMapFileLoadLogID, 
null as TableName, null as TableFieldName, 99 as [value], 'Reset Job' as ProcessDescription, @intActive as ActiveProcess, 1 as webactive
from mapProcessOrder
where mapJobsid = @intJobsID

	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

	
	
	

RETURN 


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating the PO Steps'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

