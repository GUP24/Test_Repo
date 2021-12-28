IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[task_EOIImport]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[task_EOIImport]
GO

SET QUOTED_IDENTIFIER  ON
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.task_EOIImport

AS


/**********************************************************************************************************************************************
	--ProcedureName	: task_EOIImport
		-- Purpose	: This stored procedure returns a list of records that require EOI import processing
		-- Notes	:  Spec 66-06
		-- Created By	: yogesh padgaokar
		-- Created On	: 6/13/2005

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
	
	Select EOIImportID from
	CampusEOIImport Where ProcessFlag = 0
	Order by Case	WHEN Type ='EE' Then 1 
			WHEN Type ='SP' Then 2
			WHEN Type ='CH' Then 3
		End,
		EOIImportID


END
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
