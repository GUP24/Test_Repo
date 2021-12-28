IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_GetFastAppKeyforState]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_GetFastAppKeyforState]
GO

SET QUOTED_IDENTIFIER  ON
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_GetFastAppKeyforState
	@State char(2),
	@FastAppKey varchar(50) Output
	
AS


/**********************************************************************************************************************************************
	--ProcedureName	: stp_GetFastAppKeyforState
		-- Purpose	: { brief procedure description }
		-- Notes	: { special notes like Spec--ID \ Request ID\TD# for this procedure }
		-- Created By	: { developer name }
		-- Created On	: { Date this stored procedure was created }

		-- Modifications:
	
	Date			Name			Description
{ date modified}	{ developer name} { description of the modification, include TD#\spec ID if any}

**********************************************************************************************************************************************/

--Begin Test Code 
/**
	declare any input\output variables used to test this procedure
**/
-- End Test Code


--Begin Variable Declaration
--End Variable Declaration


-- Begin Variable Initialization
-- End Variable Initialization
BEGIN
	SET NOCOUNT ON

	Select @FastAppKey = FastAppKey from eeStates Where State = @State

END
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
